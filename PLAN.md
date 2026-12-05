# Laravel PHP vs Laravel Go: "your code, not the framework" benchmark

## Decisions (2026-12-04)

- One public monorepo `KIKOmanasijev/laravel-perf-bench`.
- App instances 1 vCPU / 4 GB; MySQL 8.4; region us-east-1.
  **Superseded the same day:** the Cloud org is on the Starter plan, which only allows Flex sizes, and
  Growth would break the budget. Everything runs on Flex: apps `flex-2gb` (shared vCPU), MySQL
  `mysql-flex-2gb`, flex Valkey. Data is seeded at **SCALE=0.25** (25k users, 250k posts, 1.25M
  comments) so it fits the 2 GB database.
- The load test runs only two variants: `naive` and `cached`. `cached` is reported as **optimized**
  (all fixes plus caching). The `optimized` routes stay in both apps and in the parity check.
- Cloud budget cap **$15** in total: provision, seed, run and tear down in one day;
  check `cloud usage` between phases and stop to ask the user at $12.
- Laravel Rust is out of scope for now.
- **Changed after the first run (2026-12-04):** the `get()` on large datasets mistake is dropped.
  Naive PHP could not serve 10 req/s on Flex because each feed request hydrated every post of the
  category (~500 full models) to show 20. Naive E1 now pages in SQL; every other mistake stays.

## Thesis

Common application mistakes (N+1 queries, missing indexes, full hydration,
in-memory counting, synchronous side effects, no caching) cost more than the language does.
Proven if **optimised PHP beats naive Go** at realistic traffic, and if both naive apps
collapse at a similar point because the database, not the runtime, is the bottleneck.

## Repository layout (one monorepo, GitHub `KIKOmanasijev/laravel-perf-bench`)

```
shared/   schema.sql, seed.sql, parity check, SPEC (this file)   owner: main session
php/      Laravel 13 PHP app                                    owner: PHP session
go/       Laravel Go app                                        owner: Go session
k6/       load scripts + runner                                 owner: main session
results/  raw k6 JSON, metrics, charts, report                  owner: main session
```

Laravel Cloud deploys each app from its subdirectory (`--root-directory`).

## Data model (identical in both apps, defined once in `shared/`)

| table      | rows (cloud, SCALE=1) | rows (local, SCALE=0.05) | columns |
|------------|---------:|-------:|---------|
| categories | 500       | 500     | id, name, slug (`category-1` … `category-500`) |
| users      | 100,000   | 5,000   | id, name, email, bio (TEXT 500 B), created_at, updated_at |
| posts      | 1,000,000 | 50,000  | id, user_id, category_id, title, slug, excerpt (200 B), body (TEXT 1.5 KB), status (`published` 90% / `draft`), published_at (NULL for drafts), view_count, created_at, updated_at |
| comments   | 5,000,000 | 250,000 | id, post_id, user_id, body (TEXT 200 B), created_at, updated_at (~5 per post) |
| post_views | 0 at start | 0      | id, post_id, viewed_at |

About 1,800 published posts per category on Cloud (about 90 locally).

Two MySQL schemas with **identical data**:

- `bench_naive`: primary keys plus the single-column foreign-key indexes that
  `foreignId()->constrained()` creates anyway (`posts.user_id`, `posts.category_id`,
  `comments.post_id`, `comments.user_id`). Nothing else.
- `bench_optimized`: also has the indexes a typical codebase forgets:
  `categories(slug)` unique, `posts(category_id, status, published_at, id)`,
  `comments(post_id, created_at, id)`, `post_views(post_id)`.

Files: `shared/schema.sql`, `shared/seed.sql` (deterministic, CRC32 of ids), `shared/build_optimized.sql`,
`shared/optimized_indexes.sql`, `shared/reset.sql`, runner `shared/seed.sh`.
**Neither app has migrations or seeders for these tables.** Models map onto the existing tables.

Local services (already running, do not create others, never touch any other database):

| service | host | credentials |
|---|---|---|
| MySQL 8.4 `perfbench-mysql` | 127.0.0.1:3410 | user `bench` / `bench`, schemas `bench_naive`, `bench_optimized` |
| Redis `perfbench-redis` | 127.0.0.1:6390 | no password |

Reseed locally: `MYSQL="docker exec -i perfbench-mysql mysql -uroot -pperfbench" SCALE=0.05 shared/seed.sh`

## Endpoints (both apps, identical contract)

`{v}` is `naive`, `optimized` or `cached`. `naive` uses the `bench_naive` schema; `optimized` and
`cached` use `bench_optimized`. Both apps write conventional framework code: resource routes,
route model binding, Eloquent / Laravel Go models, API resources and actions for shared queries.

### E1 `GET /api/{v}/categories/{category:slug}/posts?page={n}` (80% of traffic)

20 published posts of the category, newest first (`published_at DESC, id DESC`), page `n`
(default 1). Unknown category → 404 `{"message":"Not Found"}`. A page past the end → `"data":[]`.

```json
{"data":[{"id":123,"title":"Post number 123","excerpt":"…","published_at":"2025-03-04T05:06:07Z",
  "author":{"id":45,"name":"User 45"},"comments_count":6}]}
```

### E2 `GET /api/{v}/posts/{post}` (20% of traffic)

Any post by id, its author and its latest 10 comments (`created_at DESC, id DESC`), each with its
author. The request also records a view. Unknown id → 404.

```json
{"data":{"id":123,"title":"…","body":"…","published_at":"2025-03-04T05:06:07Z","view_count":0,
  "author":{"id":45,"name":"User 45"},
  "comments":[{"id":9,"body":"…","created_at":"2025-01-02T03:04:05Z","author":{"id":7,"name":"User 7"}}]}}
```

Timestamps are UTC, `YYYY-MM-DDTHH:MM:SSZ`.

### What each variant does

| | naive | optimized | cached |
|---|---|---|---|
| category / post lookup | route model binding | route model binding | route model binding |
| post list | every column; author and comments lazy loaded per post; comments counted in memory (42 queries) | selected columns, `withCount`, eager-loaded authors (3 queries) | optimized, in the cache for 60 s (1 query on a hit) |
| single post | author and comments lazy loaded, then each commenter (5 + comments) | eager loaded author, comments and commenters (4) | optimized, in the cache for 60 s (1 on a hit) |
| recording the view | in the request | queued job | queued job |

Laravel Go's `model.Create` and `model.Increment` read the row back after writing, so its naive single
post runs 2 more queries than PHP's.

### Parity and debug headers

When `BENCH_DEBUG=true` (local only; off on Cloud) both apps add `X-Query-Count: <n>`, the number of
SQL statements the request ran. `shared/parity.sh PHP_URL GO_URL` requests a fixed list of URLs per
variant from both apps. It fails unless the status codes match, the JSON is identical after
`jq -S -c`, and each app's query count matches the expected count above.

### Runtime configuration (production-like on Cloud)

- PHP: `APP_DEBUG=false`, `config:cache`, `route:cache`, `event:cache`, opcache on (Cloud default),
  no session/cookie/CSRF middleware on these routes (`api` routes, no Sanctum), logging to stderr at `error`.
- Go: built with `go build`, no debug logging, request logging off or at error level.
- Both: DB connection pool / persistent settings left at framework defaults (note them in the README).


## Runtime targets on Laravel Cloud (region `us-east-1`, k6 box is in Virginia)

| target | app | runtime |
|---|---|---|
| php-fpm | php/ | PHP 8.5, Octane off |
| php-octane | php/ (second environment) | Octane on |
| go | go/ | compiled binary |

All three: same instance size (`pro.m-1vcpu-4gb`, matching Laravel's published benchmark), one
replica, autoscaling off, hibernation off, firewall browser-integrity check and rate limit off.
Shared: one Laravel MySQL 8.4 cluster (`mysql-pro-4gb`), one Valkey cache, queue workers run as
background processes on each app instance. Apps are tested one at a time, never at the same time.

## Load test (k6 on OVH `ubuntu@15.204.239.13`, 2 vCPU / 3.7 GB, Virginia)

- Executor `constant-arrival-rate` (open model), 80/20 E1/E2 mix, random category/page/post ids
  from a fixed seed so every target sees the same request sequence.
- Steps: 10, 50, 100, 250 RPS. 30 s warm-up (discarded) + 2 min measured per step.
  A step aborts when the error rate goes above 20%, and higher steps for that variant are skipped.
- Plus one ramp test per (target, variant): 1 → 500 RPS over 8 min, best 10 s window with no
  failures (same method as Laravel's post, so the numbers are comparable).
- Recorded: p50/p90/p95/p99/max, throughput, error rate, dropped iterations (k6 JSON summary);
  app CPU/RAM (`cloud env:metrics`); DB CPU (`cloud db-cluster:metrics`); OVH CPU + steal (`vmstat`).
  Before every run: `shared/reset.sql` on both schemas and flush Redis.
  A run is invalid if k6's box goes above 70% CPU or reports dropped iterations below target load.
- Responses are small (~5 KB) so the OVH network link is not the bottleneck.

## Phases

0. **Main session**: this spec, `shared/schema.sql`, `shared/seed.sql`, `shared/parity.sh`, local
   MySQL + Redis containers (`perfbench-mysql` on 3410, `perfbench-redis` on 6390; never the EOR,
   SSO or wallet databases), Laravel Go CLI installed.
1. **Two parallel sessions**:
   - PHP session builds `php/`
   - Go session builds `go/`

   Each works only in its own folder, against the local `perfbench-*` containers at `SCALE=0.05`,
   until `shared/parity.sh` passes for its side. Sessions do not commit.
2. **Main session**: cross-app parity check, k6 scripts, commit, create the GitHub repo, push.
3. **Deploy session**: create Cloud resources with the `cloud` CLI. Then seed the DB from the OVH
   box (DB public only while seeding), install k6 on OVH, and smoke-test all three targets.
4. **Main session**: run the matrix, collect results, write the report and charts.
5. **Teardown**: delete all Cloud resources (asks the user first).
