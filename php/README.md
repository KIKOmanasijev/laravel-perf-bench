# Laravel PHP app

A Laravel 13 API that serves a blog's posts in three variants: `naive`, `optimized` and `cached`.
The Go app in [`../go`](../go) serves the same routes and returns the same JSON.

| route | controller action |
|---|---|
| `GET /api/{variant}/categories/{category:slug}/posts?page=` | `PostController@index` |
| `GET /api/{variant}/posts/{post}` | `PostController@show` |

## Where things are

| path | what it holds |
|---|---|
| `routes/api.php` | one group per variant, each with its own database connection |
| `app/Http/Controllers/NaivePostController.php` | the deliberate mistakes: lazy loading (N+1), every column, counting in PHP, the view recorded during the request |
| `app/Http/Controllers/OptimizedPostController.php` | the same responses, using the actions below and a queued job |
| `app/Http/Controllers/CachedPostController.php` | the optimized version, with the results in `Cache::remember` for a minute |
| `app/Actions/ListPublishedPosts.php` | one page of a category's posts: selected columns, `withCount`, eager-loaded authors |
| `app/Actions/LoadPostDetails.php` | eager loads a post's author and its latest 10 comments with their authors |
| `app/Http/Resources` | `PostSummaryResource`, `PostResource`, `CommentResource`, `UserResource` |
| `app/Jobs/RecordPostView.php` | records a view on the Redis queue |
| `app/Http/Middleware/UseDatabaseConnection.php` | switches the default connection for a route group, before route model binding |
| `app/Http/Middleware/CountQueries.php` | adds `X-Query-Count` when `BENCH_DEBUG=true` |

The `naive` and `optimized` connections point at two schemas with the same data. The naive schema
lacks the indexes the queries need. There are no migrations or seeders: the tables and data come
from [`../shared/seed.sh`](../shared/seed.sh). Do not run `php artisan migrate` against them.

## Environment

| variable | value | notes |
|---|---|---|
| `DB_CONNECTION` | `optimized` | the default connection, used by the queue worker |
| `DB_HOST`, `DB_PORT`, `DB_USERNAME`, `DB_PASSWORD` | local: `127.0.0.1`, `3410`, `bench`, `bench` | on Cloud they come from the attached MySQL cluster |
| `BENCH_NAIVE_DATABASE`, `BENCH_OPTIMIZED_DATABASE` | `bench_naive`, `bench_optimized` | the two schemas |
| `CACHE_STORE`, `QUEUE_CONNECTION` | `redis`, `redis` | |
| `SESSION_DRIVER` | `array` | the API never starts a session |
| `BENCH_DEBUG` | local: `true`, Cloud: unset | adds `X-Query-Count` |
| `OCTANE_SERVER` | `frankenphp` | only for the Octane environment |

## Run locally

Needs the `perfbench-mysql` (port 3410) and `perfbench-redis` (port 6390) containers.

```bash
cp .env.example .env && composer install && php artisan key:generate
php artisan serve --host=127.0.0.1 --port=8001
php artisan queue:work
```

```bash
vendor/bin/phpunit                                                # read-only feature tests
../shared/parity.sh http://127.0.0.1:8001 http://127.0.0.1:8002   # against the Go app
```

The tests only list posts and request missing records, so they write nothing. `phpunit.xml`
forces the database settings, so the tests can't reach another database.

## Laravel Cloud

The application's root directory is `php`. It has two environments on the same branch:
**php-fpm** (Octane off) and **php-octane** (Octane on, FrankenPHP).

- Build commands: `composer install --no-dev --optimize-autoloader`, then `php artisan config:cache`,
  `route:cache` and `event:cache`.
- Deploy commands: none.
- Queue worker, as a background process: `php artisan queue:work --sleep=1 --tries=3 --max-time=3600`.
