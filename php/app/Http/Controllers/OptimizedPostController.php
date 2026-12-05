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

class OptimizedPostController extends Controller
{
    public function index(Request $request, Category $category, ListPublishedPosts $listPublishedPosts): AnonymousResourceCollection
    {
        $posts = $listPublishedPosts->handle($category, $request->integer('page', 1));

        return PostSummaryResource::collection($posts);
    }

    public function show(Post $post, LoadPostDetails $loadPostDetails): PostResource
    {
        RecordPostView::dispatch($post);

        return new PostResource($loadPostDetails->handle($post));
    }
}
