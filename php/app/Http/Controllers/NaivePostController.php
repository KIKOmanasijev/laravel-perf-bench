<?php

namespace App\Http\Controllers;

use App\Http\Resources\PostResource;
use App\Http\Resources\PostSummaryResource;
use App\Models\Category;
use App\Models\Post;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * Written the way a lot of real apps are: every column is loaded, relations are
 * lazy loaded (N+1), comments are counted in PHP and the view is recorded
 * during the request. The naive schema also lacks the indexes these queries need.
 */
class NaivePostController extends Controller
{
    public function index(Request $request, Category $category): AnonymousResourceCollection
    {
        $posts = $category->posts()
            ->published()
            ->latest('published_at')
            ->latest('id')
            ->forPage($request->integer('page', 1), 20)
            ->get();

        return PostSummaryResource::collection($posts);
    }

    public function show(Post $post): PostResource
    {
        $post->views()->create(['viewed_at' => now()]);
        $post->increment('view_count');

        return new PostResource($post);
    }
}
