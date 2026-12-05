# Laravel PHP vs Laravel Go: is it the framework, or your code?

Laravel now ships a Go version and a Rust version, and the headline numbers say they're many times
faster than Laravel PHP. But most slow Laravel apps aren't slow because of PHP. They're slow
because of a few everyday mistakes.

This repo tests that. It builds the same small blog API twice, once in **Laravel PHP** and once in
**Laravel Go**, and makes the same mistakes in both. Then it fixes them in both and load-tests
everything on the same servers.

## The mistakes

Both apps make these mistakes in their "naive" version:

1. **N+1 queries.** Loading each post's author and comments one query at a time inside a loop.
2. **Missing indexes.** Filtering and sorting on columns that have no index.
3. **Loading whole rows.** Fetching every column, including large text, when the page needs two or three.
4. **Counting in memory.** Loading all comments just to count them, instead of `COUNT` in the database.
5. **Slow work during the request.** Recording a page view synchronously instead of in a background job.
6. **No caching.** Rebuilding the same response for every request.

## Two versions of each app

| version | what changes |
|---|---|
| **naive** | all six mistakes above |
| **optimized** | all six fixed: indexes, eager loading, only the needed columns, counting in the database, a queued job for page views, and Redis caching |

Both apps are written the way each framework's documentation recommends: resource routes, route
model binding, models, API resources and small actions for the shared queries. The PHP and Go
versions return the same JSON and run the same queries, checked by
[`shared/parity.sh`](shared/parity.sh). The only difference is the language and framework
underneath.

## Setup

- **Data:** 25,000 users, 250,000 posts, 1,250,000 comments in MySQL 8.4.
- **Servers:** Laravel Cloud, us-east-1, Flex instances: each app gets 2 GB and a shared vCPU,
  and MySQL runs on a 2 GB Flex database. PHP is tested on both PHP-FPM and Octane.
- **Traffic:** 80% feed pages and 20% single posts, generated with [k6](https://k6.io) from a
  separate server in the same area.
- **Load levels:** 10, 50, 100 and 250 requests per second. We measure p50, p95 and p99 latency
  and the error rate.

## Results

![p95 latency per load level](results/report/final.png)

p95 latency, measured for 2 minutes per step after a 30 s warm-up. "Fell over" means 20% or more
of requests failed or timed out (10 s), or p95 hit the timeout; higher steps are then skipped.

| app | 10 req/s | 50 req/s | 100 req/s | 250 req/s |
|---|---|---|---|---|
| PHP naive (PHP-FPM) | 1,726 ms | fell over (~18 req/s max) | skipped | skipped |
| PHP naive (Octane) | 807 ms | fell over (13% errors, p95 hit 10 s) | fell over (timeouts) | skipped |
| Go naive | 253 ms | 3,319 ms | 8,998 ms (3% errors) | fell over (timeouts) |
| PHP optimized (PHP-FPM) | 179 ms | 1,042 ms | 3,623 ms | fell over (timeouts) |
| PHP optimized (Octane) | 148 ms | 805 ms | 2,955 ms | 4,211 ms |
| Go optimized | 126 ms | 161 ms | 149 ms | 192 ms |

- With all six mistakes, both PHP runtimes fall over by 50 to 100 req/s.
- Go makes the same mistakes faster, but its p95 reaches 9 s at 100 req/s and it falls over at 250.
- Fixing the mistakes let PHP (Octane) serve 250 req/s with zero errors, which naive Go could not.
- With the mistakes fixed, Go is still the fastest: under 200 ms p95 at every level.

A first run also included a seventh mistake, `get()` on large datasets (loading every post of a
category to show 20). Naive PHP could not serve even 10 req/s with it, so it was dropped; that
run is kept in git history (commit 7cf78cd).

Full numbers (p50/p95/p99, error rates) are in [`results/SUMMARY.md`](results/SUMMARY.md), and
the raw k6 output is in [`results/raw/`](results/raw/).

## More detail

[PLAN.md](PLAN.md) holds the full spec: the data model, the exact SQL each variant runs and how
the load test works.
