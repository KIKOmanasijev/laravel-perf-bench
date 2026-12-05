<?php

namespace Tests\Feature;

use Illuminate\Database\Events\QueryExecuted;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

/**
 * Read-only: lists posts and requests missing records, so nothing is written.
 * Needs the local perfbench MySQL on 127.0.0.1:3410, seeded with shared/seed.sh.
 */
class PostTest extends TestCase
{
    public function test_naive_and_optimized_list_the_same_posts(): void
    {
        foreach (['', '?page=2', '?page=999'] as $query) {
            $naive = $this->getJson("/api/naive/categories/category-7/posts{$query}")->assertOk();
            $optimized = $this->getJson("/api/optimized/categories/category-7/posts{$query}")->assertOk();

            $this->assertSame($naive->json(), $optimized->json(), $query);
        }
    }

    public function test_post_list_shape(): void
    {
        $this->getJson('/api/optimized/categories/category-7/posts')
            ->assertOk()
            ->assertJsonCount(20, 'data')
            ->assertJsonStructure(['data' => [['id', 'title', 'excerpt', 'published_at', 'author' => ['id', 'name'], 'comments_count']]])
            ->assertJsonPath('data.0.published_at', fn (string $at) => (bool) preg_match('/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ$/', $at));
    }

    public function test_query_counts(): void
    {
        $this->getJson('/api/naive/categories/category-7/posts')->assertHeader('X-Query-Count', '42');
        $this->getJson('/api/optimized/categories/category-7/posts')->assertHeader('X-Query-Count', '3');
        $this->getJson('/api/optimized/categories/category-7/posts?page=999')->assertHeader('X-Query-Count', '2');
    }

    public function test_each_variant_queries_its_own_database(): void
    {
        foreach (['naive' => 'naive', 'optimized' => 'optimized', 'cached' => 'optimized'] as $variant => $connection) {
            $connections = [];
            DB::listen(function (QueryExecuted $query) use (&$connections) {
                $connections[] = $query->connectionName;
            });

            $this->getJson("/api/{$variant}/categories/category-7/posts")->assertOk();

            $this->assertSame([$connection], array_values(array_unique($connections)), $variant);
        }
    }

    public function test_missing_records_are_404(): void
    {
        foreach (['naive', 'optimized', 'cached'] as $variant) {
            $this->getJson("/api/{$variant}/categories/nope/posts")->assertNotFound()->assertExactJson(['message' => 'Not Found']);
            $this->getJson("/api/{$variant}/posts/999999999")->assertNotFound()->assertExactJson(['message' => 'Not Found']);
        }
    }
}
