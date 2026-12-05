// Package blog holds the post queries that the optimized and cached handlers
// share.
package blog

import (
	"context"
	"slices"
	"time"

	"go.laravel.com/db"
	"go.laravel.com/model"

	"app/models"
)

const PerPage = 20

// PostFilters is the query string of a post list.
type PostFilters struct {
	Page int `json:"page"`
}

// postRow is a post list row. It's scanned with the query builder because a
// model query always selects every column.
type postRow struct {
	ID            int64
	UserID        int64
	Title         string
	Excerpt       string
	PublishedAt   *time.Time
	CommentsCount int
}

// ListPublishedPosts returns a page of the category's published posts with
// only the columns the list shows, each post's comment count, and its author.
func ListPublishedPosts(ctx context.Context, category models.Category, page int) ([]models.Post, error) {
	commentsCount := db.Table("comments").SelectRaw("COUNT(*)").WhereColumn("comments.post_id", "=", "posts.id")

	rows, err := model.Query[models.Post]().
		Scope(models.Published).
		WhereEq("category_id", category.ID).
		Latest("published_at").
		Latest("id").
		ForPage(page, PerPage).
		Select("id", "user_id", "title", "excerpt", "published_at").
		SelectSub(commentsCount, "comments_count").
		Get[postRow](ctx)
	if err != nil {
		return nil, err
	}

	posts := make([]models.Post, 0, len(rows))
	userIDs := make([]int64, 0, len(rows))
	for _, row := range rows {
		posts = append(posts, models.Post{
			ID:            row.ID,
			UserID:        row.UserID,
			Title:         row.Title,
			Excerpt:       row.Excerpt,
			PublishedAt:   row.PublishedAt,
			CommentsCount: &row.CommentsCount,
		})
		if !slices.Contains(userIDs, row.UserID) {
			userIDs = append(userIDs, row.UserID)
		}
	}
	if len(posts) == 0 {
		return posts, nil
	}

	authors, err := db.Table("users").Select("id", "name").WhereIn("id", userIDs).Get[models.User](ctx)
	if err != nil {
		return nil, err
	}

	byID := make(map[int64]*models.User, len(authors))
	for i := range authors {
		byID[authors[i].ID] = &authors[i]
	}
	for i := range posts {
		posts[i].Author = byID[posts[i].UserID]
	}

	return posts, nil
}

// LoadPostDetails loads the post's author and its latest comments with their
// authors.
func LoadPostDetails(ctx context.Context, post *models.Post) error {
	if err := model.Load(ctx, post, "author"); err != nil {
		return err
	}

	return model.LoadQuery(ctx, post, "comments", func(q *model.Builder[models.Comment]) *model.Builder[models.Comment] {
		return models.LatestComments(q).With("author")
	})
}
