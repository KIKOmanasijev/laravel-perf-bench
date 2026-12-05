# Laravel Go app

A Laravel for Go (`go.laravel.com` v0.2.0, beta) API that serves the same routes and JSON as the
PHP app in [`../php`](../php), in three variants: `naive`, `optimized` and `cached`.

| route | handler |
|---|---|
| `GET /api/{variant}/categories/{category}/posts?page=` | `posts.Index` |
| `GET /api/{variant}/posts/{post}` | `posts.Show` |

## Where things are

| path | what it holds |
|---|---|
| `routes/api.go` | one group per variant, each with its own database connection |
| `handlers/naive/posts` | the deliberate mistakes: relationships loaded one model at a time (N+1), every column, counting in Go, the view recorded during the request |
| `handlers/optimized/posts` | the same responses, using the `blog` package and a queued job |
| `handlers/cached/posts` | the optimized version, with the results in `cache.Remember` for a minute |
| `blog` | `ListPublishedPosts` and `LoadPostDetails`, shared by the optimized and cached handlers |
| `resources` | shapes models into the response JSON, like Laravel's API resources |
| `models` | `Category` (bound by slug), `Post`, `Comment`, `User`, `PostView` |
| `jobs/record_post_view.go` | records a view on the Redis queue |
| `bench` | the `UseConnection` and `CountQueries` middleware |

A model query always selects every column, so `ListPublishedPosts` reads its columns with the query
builder (`Select` and `SelectSub`) instead.

`model.Create` and `model.Increment` read the row back after writing. So the naive post page runs 2
more queries than the PHP version, and `shared/parity.sh` expects that.

## Environment

| variable | value | notes |
|---|---|---|
| `NAIVE_DATABASE_URL` | `mysql://bench:bench@127.0.0.1:3410/bench_naive` | the `naive` connection |
| `OPTIMIZED_DATABASE_URL` | `mysql://bench:bench@127.0.0.1:3410/bench_optimized` | the `optimized` connection, also the default |
| `REDIS_URL` | `redis://127.0.0.1:6390` | cache and queue |
| `CACHE_STORE`, `QUEUE_CONNECTION` | `redis`, `redis` | |
| `BENCH_DEBUG` | local: `true`, Cloud: `false` | adds `X-Query-Count` |

On Cloud, set both database URLs by hand. Cloud's own database variables point at a single schema.

## Run locally

```bash
cp .env.example .env          # then set APP_KEY with ./app key:generate --show
go build -o app .
./app serve                   # http://127.0.0.1:8002
./app queue:work
```

## Laravel Cloud

- Build command: `go build -o app .`
- Deploy command: none.
- Queue worker, as a background process: `./app queue:work`.
