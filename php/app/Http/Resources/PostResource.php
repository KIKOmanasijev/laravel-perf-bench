<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PostResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'title' => $this->title,
            'body' => $this->body,
            'published_at' => $this->published_at?->toIso8601ZuluString(),
            'view_count' => $this->view_count,
            'author' => new UserResource($this->author),
            'comments' => CommentResource::collection($this->latestComments),
        ];
    }
}
