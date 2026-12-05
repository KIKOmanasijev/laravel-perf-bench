package posts

import (
	"context"
	"fmt"
	"time"

	"go.laravel.com/cache"
	"go.laravel.com/model"
	"go.laravel.com/queue"
	"go.laravel.com/web"

	"app/blog"
	"app/jobs"
	"app/models"
	"app/resources"
)

func Index(r *web.Request) *web.Response {
	category, err := model.FromRoute[models.Category](r, "category")
	if err != nil {
		return web.Fail(err)
	}

	filters := blog.PostFilters{Page: 1}
	if err := r.QueryInto(&filters); err != nil {
		return web.Fail(err)
	}

	key := fmt.Sprintf("categories.%d.posts.page.%d", category.ID, filters.Page)
	posts, err := cache.Remember(r, key, time.Minute, func(ctx context.Context) ([]models.Post, error) {
		return blog.ListPublishedPosts(ctx, category, filters.Page)
	})
	if err != nil {
		return web.Fail(err)
	}

	return web.JSON(resources.PostSummaries(posts))
}

func Show(r *web.Request) *web.Response {
	post, err := model.FromRoute[models.Post](r, "post")
	if err != nil {
		return web.Fail(err)
	}

	if _, err := queue.Dispatch(r, jobs.RecordPostView{PostID: post.ID}); err != nil {
		return web.Fail(err)
	}

	post, err = cache.Remember(r, fmt.Sprintf("posts.%d", post.ID), time.Minute, func(ctx context.Context) (models.Post, error) {
		return post, blog.LoadPostDetails(ctx, &post)
	})
	if err != nil {
		return web.Fail(err)
	}

	return web.JSON(resources.NewPost(post))
}
