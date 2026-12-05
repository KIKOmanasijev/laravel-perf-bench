-- Run against bench_optimized after schema.sql, once bench_naive is seeded. Copies the data; indexes follow.
INSERT INTO categories SELECT * FROM bench_naive.categories;
INSERT INTO users      SELECT * FROM bench_naive.users;
INSERT INTO posts      SELECT * FROM bench_naive.posts;
INSERT INTO comments   SELECT * FROM bench_naive.comments;
