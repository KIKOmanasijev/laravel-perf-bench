package bootstrap

import (
	"context"
	"time"

	laravel "go.laravel.com"
	"go.laravel.com/config"
	"go.laravel.com/db"
	"go.laravel.com/db/mysql"

	"app/bench"
	"app/jobs"
	"app/routes"
	"app/services"
)

func Options() laravel.Options {
	return laravel.Options{
		Routes: laravel.Routes{
			API:    routes.API,
			Health: "/up",
		},
		Drivers:   []db.Driver{mysql.Driver},
		Configure: configure,
		Jobs:      jobs.All,
		Services:  laravel.BuildServices(services.New),
		// Counts every statement for X-Query-Count. The counter only exists on
		// requests when BENCH_DEBUG=true, so this is a context lookup otherwise.
		QueryListener: func(ctx context.Context, _ db.ExecutedQuery) {
			bench.CountQuery(ctx)
		},
	}
}

func configure(cfg *config.Config, env *config.Env) {
	// Two schemas with identical data: bench_naive (PK + FK indexes only) and
	// bench_optimized (plus the indexes a typical codebase forgets). The pool
	// size is left at the framework default (MaxConnections 0 = 10).
	cfg.Database.Connections = map[string]config.Connection{
		"naive":     {URL: env.String("NAIVE_DATABASE_URL", "")},
		"optimized": {URL: env.String("OPTIMIZED_DATABASE_URL", "")},
	}
	cfg.Database.Default = "optimized"

	redisQueue := cfg.Queue.Connections["redis"]
	redisQueue.BlockFor = 5 * time.Second
	cfg.Queue.Connections["redis"] = redisQueue
}
