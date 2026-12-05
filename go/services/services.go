package services

import (
	"context"

	laravel "go.laravel.com"
	"go.laravel.com/config"
)

type Services struct {
	// Debug adds the X-Query-Count header to benchmark responses (BENCH_DEBUG).
	Debug bool
}

func New(env *config.Env, app *laravel.App) Services {
	return Services{Debug: env.Bool("BENCH_DEBUG", false)}
}

func From(ctx context.Context) *Services {
	return laravel.ServicesOf[*Services](ctx)
}
