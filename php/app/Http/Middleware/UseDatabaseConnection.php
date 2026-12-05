<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpFoundation\Response;

class UseDatabaseConnection
{
    public function handle(Request $request, Closure $next, string $connection): Response
    {
        DB::setDefaultConnection($connection);

        return $next($request);
    }
}
