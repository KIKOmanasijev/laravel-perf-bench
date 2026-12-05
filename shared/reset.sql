-- Run against a bench schema before every load-test run so each target starts from the same state.
TRUNCATE TABLE post_views;
UPDATE posts SET view_count = 0 WHERE view_count <> 0;
