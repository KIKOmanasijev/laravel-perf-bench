-- Applied to bench_optimized only.
ALTER TABLE categories ADD UNIQUE INDEX categories_slug_unique (slug);
ALTER TABLE posts ADD INDEX posts_feed_index (category_id, status, published_at, id);
ALTER TABLE comments ADD INDEX comments_post_created_index (post_id, created_at, id);
ALTER TABLE post_views ADD INDEX post_views_post_id_index (post_id);
