<?php

namespace App\Actions;

use App\Models\Post;

final readonly class LoadPostDetails
{
    public function handle(Post $post): Post
    {
        return $post->load([
            'author:id,name',
            'latestComments' => fn ($query) => $query->select(['id', 'post_id', 'user_id', 'body', 'created_at']),
            'latestComments.author:id,name',
        ]);
    }
}
