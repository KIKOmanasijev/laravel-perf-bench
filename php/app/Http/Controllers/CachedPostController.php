<?php

namespace App\Http\Controllers;

use App\Actions\ListPublishedPosts;
use App\Actions\LoadPostDetails;
use App\Http\Resources\PostResource;
use App\Http\Resources\PostSummaryResource;
use App\Jobs\RecordPostView;
use App\Models\Category;
use App\Models\Post;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Cache;

class CachedPostController extends Controller
{
    public function index(Request $request, Category $category, ListPublishedPosts $listPublishedPosts): AnonymousResourceCollection
    {
        $page = $request->integer('page', 1);

        $posts = Cache::remember(
            "categories.{$category->id}.posts.page.{$page}",
            now()->addMinute(),
            fn () => $listPublishedPosts->handle($category, $page),
        );

        return PostSummaryResource::collection($posts);
    }

    public function show(Post $post, LoadPostDetails $loadPostDetails): PostResource
    {
        RecordPostView::dispatch($post);

        $post = Cache::remember(
            "posts.{$post->id}",
            now()->addMinute(),
            fn () => $loadPostDetails->handle($post),
        );

        return new PostResource($post);
    }
}
