// Package bench holds the middleware every benchmark route shares: the
// database connection each variant reads, and the X-Query-Count header the
// local parity check compares.
package bench

import (
	"context"
	"strconv"
	"sync/atomic"

	"go.laravel.com/db"
	"go.laravel.com/web"

	"app/services"
)

// UseConnection runs the route's queries on the named database connection.
type UseConnection struct {
	Name string
}

func (m UseConnection) Handle(r *web.Request, next web.Next) *web.Response {
	return next(r.WithContext(db.Connection(r, m.Name)))
}

// CountQueries adds X-Query-Count to the response when BENCH_DEBUG=true.
type CountQueries struct{}

type counterKey struct{}

func (CountQueries) Handle(r *web.Request, next web.Next) *web.Response {
	if !services.From(r).Debug {
		return next(r)
	}

	n := new(atomic.Int64)
	res := next(r.WithContext(context.WithValue(r.Context(), counterKey{}, n)))
	res.Header.Set("X-Query-Count", strconv.FormatInt(n.Load(), 10))

	return res
}

// CountQuery counts one statement against the request that ran it. The
// database's QueryListener calls it after every statement.
func CountQuery(ctx context.Context) {
	if n, ok := ctx.Value(counterKey{}).(*atomic.Int64); ok {
		n.Add(1)
	}
}
