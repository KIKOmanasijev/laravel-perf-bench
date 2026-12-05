<?php

namespace App\Jobs;

use App\Models\Post;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Queue\Queueable;
use Illuminate\Queue\Attributes\WithoutRelations;

class RecordPostView implements ShouldQueue
{
    use Queueable;

    public function __construct(
        #[WithoutRelations]
        public Post $post,
    ) {}

    public function handle(): void
    {
        $this->post->views()->create(['viewed_at' => now()]);
        $this->post->increment('view_count');
    }
}
