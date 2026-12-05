<?php

namespace App\Http\Middleware;

use App\Support\QueryCounter;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CountQueries
{
    public function __construct(private QueryCounter $counter) {}

    public function handle(Request $request, Closure $next): Response
    {
        if (! config('bench.debug')) {
            return $next($request);
        }

        $this->counter->count = 0;
        $response = $next($request);
        $response->headers->set('X-Query-Count', (string) $this->counter->count);

        return $response;
    }
}
