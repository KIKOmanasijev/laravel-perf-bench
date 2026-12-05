package routes

import (
	"go.laravel.com/config"
	"go.laravel.com/routing"

	"app/bench"
	cachedposts "app/handlers/cached/posts"
	naiveposts "app/handlers/naive/posts"
	optimizedposts "app/handlers/optimized/posts"
)

func API(route *routing.Router, cfg *config.Config) {
	route = route.Middleware(bench.CountQueries{})

	route.Prefix("/naive").Name("naive.").Middleware(bench.UseConnection{Name: "naive"}).Group(func(route *routing.Router) {
		route.Prefix("/categories/{category}").Name("categories.").Resource("posts", routing.Resource{Index: naiveposts.Index})
		route.Resource("posts", routing.Resource{Show: naiveposts.Show})
	})

	route.Prefix("/optimized").Name("optimized.").Middleware(bench.UseConnection{Name: "optimized"}).Group(func(route *routing.Router) {
		route.Prefix("/categories/{category}").Name("categories.").Resource("posts", routing.Resource{Index: optimizedposts.Index})
		route.Resource("posts", routing.Resource{Show: optimizedposts.Show})
	})

	route.Prefix("/cached").Name("cached.").Middleware(bench.UseConnection{Name: "optimized"}).Group(func(route *routing.Router) {
		route.Prefix("/categories/{category}").Name("categories.").Resource("posts", routing.Resource{Index: cachedposts.Index})
		route.Resource("posts", routing.Resource{Show: cachedposts.Show})
	})
}
