// Package resources shapes models into the JSON the API returns, like
// Laravel's API resources.
package resources

import (
	"time"

	"app/models"
)

// Data wraps a response in a top-level "data" key.
type Data[T any] struct {
	Data T `json:"data"`
}

type User struct {
	ID   int64  `json:"id"`
	Name string `json:"name"`
}

type Comment struct {
	ID        int64      `json:"id"`
	Body      string     `json:"body"`
	CreatedAt *time.Time `json:"created_at"`
	Author    User       `json:"author"`
}

type PostSummary struct {
	ID            int64      `json:"id"`
	Title         string     `json:"title"`
	Excerpt       string     `json:"excerpt"`
	PublishedAt   *time.Time `json:"published_at"`
	Author        User       `json:"author"`
	CommentsCount int        `json:"comments_count"`
}

type Post struct {
	ID          int64      `json:"id"`
	Title       string     `json:"title"`
	Body        string     `json:"body"`
	PublishedAt *time.Time `json:"published_at"`
	ViewCount   int64      `json:"view_count"`
	Author      User       `json:"author"`
	Comments    []Comment  `json:"comments"`
}

func NewUser(u *models.User) User {
	return User{ID: u.ID, Name: u.Name}
}

func NewComment(c models.Comment) Comment {
	return Comment{ID: c.ID, Body: c.Body, CreatedAt: c.CreatedAt, Author: NewUser(c.Author)}
}

// NewPostSummary uses the comment count from the query when there is one,
// and otherwise counts the comments that were loaded.
func NewPostSummary(p models.Post) PostSummary {
	count := len(p.Comments)
	if p.CommentsCount != nil {
		count = *p.CommentsCount
	}

	return PostSummary{
		ID:            p.ID,
		Title:         p.Title,
		Excerpt:       p.Excerpt,
		PublishedAt:   p.PublishedAt,
		Author:        NewUser(p.Author),
		CommentsCount: count,
	}
}

func PostSummaries(posts []models.Post) Data[[]PostSummary] {
	summaries := make([]PostSummary, 0, len(posts))
	for _, p := range posts {
		summaries = append(summaries, NewPostSummary(p))
	}

	return Data[[]PostSummary]{Data: summaries}
}

func NewPost(p models.Post) Data[Post] {
	comments := make([]Comment, 0, len(p.Comments))
	for _, c := range p.Comments {
		comments = append(comments, NewComment(c))
	}

	return Data[Post]{Data: Post{
		ID:          p.ID,
		Title:       p.Title,
		Body:        p.Body,
		PublishedAt: p.PublishedAt,
		ViewCount:   p.ViewCount,
		Author:      NewUser(p.Author),
		Comments:    comments,
	}}
}
