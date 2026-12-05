package posts

import (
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

	posts, err := blog.ListPublishedPosts(r, category, filters.Page)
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

	if err := blog.LoadPostDetails(r, &post); err != nil {
		return web.Fail(err)
	}

	return web.JSON(resources.NewPost(post))
}
