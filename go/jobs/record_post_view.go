package jobs

import (
	"context"
	"time"

	"go.laravel.com/model"

	"app/models"
)

// RecordPostView records a view of the post in the queue worker, outside the
// request. It runs on the default (optimized) connection.
type RecordPostView struct {
	PostID int64
}

func (j RecordPostView) Handle(ctx context.Context) error {
	post, err := model.Find[models.Post](ctx, j.PostID)
	if err != nil {
		return err
	}

	if err := model.Create(ctx, &models.PostView{PostID: post.ID, ViewedAt: time.Now()}); err != nil {
		return err
	}

	return model.Increment(ctx, &post, "view_count", 1)
}
