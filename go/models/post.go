package models

import (
	"time"

	"go.laravel.com/model"
)

type Post struct {
	ID          int64      `json:"id"`
	UserID      int64      `json:"user_id"`
	CategoryID  int64      `json:"category_id"`
	Title       string     `json:"title"`
	Slug        string     `json:"slug"`
	Excerpt     string     `json:"excerpt"`
	Body        string     `json:"body"`
	Status      string     `json:"status"`
	PublishedAt *time.Time `json:"published_at"`
	ViewCount   int64      `json:"view_count"`
	CreatedAt   *time.Time `json:"created_at"`
	UpdatedAt   *time.Time `json:"updated_at"`

	Author        *User     `json:"author,omitzero" model:"belongs_to,foreign_key=user_id"`
	Comments      []Comment `json:"comments,omitzero" model:"has_many"`
	CommentsCount *int      `json:"comments_count,omitzero" model:"count"`
}

func Published(q *model.Builder[Post]) *model.Builder[Post] {
	return q.WhereEq("status", "published")
}

// LatestComments orders a post's comments newest first and keeps the latest 10.
func LatestComments(q *model.Builder[Comment]) *model.Builder[Comment] {
	return q.Latest("created_at").Latest("id").Limit(10)
}
