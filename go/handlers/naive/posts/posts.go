// Package posts is written the way a lot of real apps are: every column is
// loaded, relationships are loaded one model at a time (N+1), comments are
// counted in Go and the view is recorded during the request. The naive schema
// also lacks the indexes these queries need.
package posts

import (
	"time"

	"go.laravel.com/model"
	"go.laravel.com/web"

	"app/blog"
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

	posts, err := model.Query[models.Post]().
		Scope(models.Published).
		WhereEq("category_id", category.ID).
		Latest("published_at").
		Latest("id").
		ForPage(filters.Page, blog.PerPage).
		Get(r)
	if err != nil {
		return web.Fail(err)
	}

	for i := range posts {
		if err := model.Load(r, &posts[i], "author", "comments"); err != nil {
			return web.Fail(err)
		}
	}

	return web.JSON(resources.PostSummaries(posts))
}

func Show(r *web.Request) *web.Response {
	post, err := model.FromRoute[models.Post](r, "post")
	if err != nil {
		return web.Fail(err)
	}

	if err := model.Load(r, &post, "author"); err != nil {
		return web.Fail(err)
	}

	if err := model.LoadQuery(r, &post, "comments", models.LatestComments); err != nil {
		return web.Fail(err)
	}

	for i := range post.Comments {
		if err := model.Load(r, &post.Comments[i], "author"); err != nil {
			return web.Fail(err)
		}
	}

	if err := model.Create(r, &models.PostView{PostID: post.ID, ViewedAt: time.Now()}); err != nil {
		return web.Fail(err)
	}

	if err := model.Increment(r, &post, "view_count", 1); err != nil {
		return web.Fail(err)
	}

	return web.JSON(resources.NewPost(post))
}
