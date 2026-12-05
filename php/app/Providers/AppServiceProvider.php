<?php

namespace App\Providers;

use App\Support\QueryCounter;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(QueryCounter::class);
    }

    public function boot(): void
    {
        if (config('bench.debug')) {
            // Resolve once and capture the instance: under Octane every request gets a clone of
            // this container, and the clone keeps pointing at this same counter object.
            $counter = $this->app->make(QueryCounter::class);
            DB::listen(function () use ($counter) {
                $counter->count++;
            });
        }
    }
}
