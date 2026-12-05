<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Query Count Header
    |--------------------------------------------------------------------------
    |
    | When enabled, every response carries an X-Query-Count header with the
    | number of SQL statements the request ran. The parity check uses it to
    | compare the PHP and Go apps locally. Keep it off in production.
    |
    */

    'debug' => (bool) env('BENCH_DEBUG', false),

];
