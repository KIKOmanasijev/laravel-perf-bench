<?php

namespace App\Actions;

use App\Models\Category;
use App\Models\Post;
use Illuminate\Database\Eloquent\Collection;

final readonly class ListPublishedPosts
{
    /**
     * @return Collection<int, Post>
     */
    public function handle(Category $category, int $page): Collection
    {
        return $category->posts()
            ->select(['id', 'user_id', 'title', 'excerpt', 'published_at'])
            ->published()
            ->with('author:id,name')
            ->withCount('comments')
            ->latest('published_at')
            ->latest('id')
            ->forPage($page, 20)
            ->get();
    }
}
