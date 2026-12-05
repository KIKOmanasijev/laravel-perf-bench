#!/usr/bin/env bash
# Seed both bench schemas.
#   local: MYSQL="docker exec -i perfbench-mysql mysql -uroot -pperfbench" SCALE=0.05 shared/seed.sh
#   cloud: MYSQL="mysql -h HOST -P PORT -u USER -pPASS" SCALE=1 shared/seed.sh
set -euo pipefail
cd "$(dirname "$0")"
: "${MYSQL:?set MYSQL to a mysql client command}" "${SCALE:?set SCALE (cloud 1, local 0.05)}"
start=$(date +%s)
{ echo "SET @scale=${SCALE};"; cat schema.sql seed.sql; } | $MYSQL bench_naive
echo "bench_naive seeded in $(( $(date +%s) - start ))s"
{ cat schema.sql build_optimized.sql optimized_indexes.sql; echo "ANALYZE TABLE categories, users, posts, comments, post_views;"; } | $MYSQL bench_optimized
echo "bench_optimized built in $(( $(date +%s) - start ))s total"
echo "SELECT (SELECT COUNT(*) FROM users) users, (SELECT COUNT(*) FROM posts) posts, (SELECT COUNT(*) FROM comments) comments;" | $MYSQL bench_optimized
