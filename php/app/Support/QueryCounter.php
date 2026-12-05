<?php

namespace App\Support;

/**
 * Counts SQL statements for the X-Query-Count debug header. Registered as a singleton and
 * reset at the start of every request by CountQueries, so it is also correct under Octane.
 */
class QueryCounter
{
    public int $count = 0;
}
