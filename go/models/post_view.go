package models

import "time"

type PostView struct {
	ID       int64     `json:"id"`
	PostID   int64     `json:"post_id"`
	ViewedAt time.Time `json:"viewed_at"`
}
