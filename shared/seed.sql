-- Deterministic seed for bench_naive. Caller sets @scale first (cloud 1.0, local 0.05):
--   mysql bench_naive -e "SET @scale=0.05; SOURCE shared/schema.sql; SOURCE shared/seed.sql;"
-- Content is derived from ids with CRC32, so every run produces identical data.
-- Text contains only ASCII letters, digits, spaces, dots and commas (no JSON-escaping differences).
SET @users    = GREATEST(1000, ROUND(100000  * @scale));
SET @posts    = GREATEST(5000, ROUND(1000000 * @scale));
SET @comments = GREATEST(25000, ROUND(5000000 * @scale));
SET @lorem = ' Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.';
SET @epoch = TIMESTAMP('2024-01-01 00:00:00');
SET SESSION unique_checks = 0;

DROP TABLE IF EXISTS seq;
CREATE TABLE seq (n INT UNSIGNED NOT NULL PRIMARY KEY) ENGINE=InnoDB;
INSERT INTO seq (n)
SELECT a.d + b.d*10 + c.d*100 + d.d*1000 + e.d*10000 + f.d*100000
FROM (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) a,
     (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) b,
     (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) c,
     (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) d,
     (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) e,
     (SELECT 0 d UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9) f;

-- 500 categories
INSERT INTO categories (id, name, slug)
SELECT n + 1, CONCAT('Category ', n + 1), CONCAT('category-', n + 1) FROM seq WHERE n < 500;

-- users
INSERT INTO users (id, name, email, bio, created_at, updated_at)
SELECT n + 1, CONCAT('User ', n + 1), CONCAT('user', n + 1, '@example.test'),
       RPAD(CONCAT('Bio of user ', n + 1, '.'), 500, @lorem),
       @epoch + INTERVAL (n % 31536000) SECOND, @epoch + INTERVAL (n % 31536000) SECOND
FROM seq WHERE n < @users;

-- posts: 90% published, spread over two years, random author and category
INSERT INTO posts (id, user_id, category_id, title, slug, excerpt, body, status, published_at, view_count, created_at, updated_at)
SELECT n + 1,
       1 + CRC32(CONCAT('pu', n)) % @users,
       1 + CRC32(CONCAT('pc', n)) % 500,
       CONCAT('Post number ', n + 1),
       CONCAT('post-number-', n + 1),
       RPAD(CONCAT('Excerpt of post ', n + 1, '.'), 200, @lorem),
       RPAD(CONCAT('Body of post ', n + 1, '.'), 1500, @lorem),
       IF(CRC32(CONCAT('ps', n)) % 10 = 0, 'draft', 'published'),
       IF(CRC32(CONCAT('ps', n)) % 10 = 0, NULL, @epoch + INTERVAL (CRC32(CONCAT('pt', n)) % 63072000) SECOND),
       0,
       @epoch + INTERVAL (CRC32(CONCAT('pt', n)) % 63072000) SECOND,
       @epoch + INTERVAL (CRC32(CONCAT('pt', n)) % 63072000) SECOND
FROM seq WHERE n < @posts;

-- comments: ~5 per post on average (hash-distributed), in 1M-row batches
DROP PROCEDURE IF EXISTS seed_comments;
DELIMITER //
CREATE PROCEDURE seed_comments()
BEGIN
  DECLARE k INT DEFAULT 0;
  WHILE k * 1000000 < @comments DO
    INSERT INTO comments (id, post_id, user_id, body, created_at, updated_at)
    SELECT k * 1000000 + n + 1,
           1 + CRC32(CONCAT('cp', k * 1000000 + n)) % @posts,
           1 + CRC32(CONCAT('cu', k * 1000000 + n)) % @users,
           RPAD(CONCAT('Comment ', k * 1000000 + n + 1, '.'), 200, @lorem),
           @epoch + INTERVAL (CRC32(CONCAT('ct', k * 1000000 + n)) % 63072000) SECOND,
           @epoch + INTERVAL (CRC32(CONCAT('ct', k * 1000000 + n)) % 63072000) SECOND
    FROM seq WHERE k * 1000000 + n < @comments;
    SET k = k + 1;
  END WHILE;
END //
DELIMITER ;
CALL seed_comments();
DROP PROCEDURE seed_comments;
DROP TABLE seq;
SET SESSION unique_checks = 1;
