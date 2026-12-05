#!/usr/bin/env bash
# Runs on the OVH load box: reset the schema the variant writes to, then one k6 step.
#   ~/bench/k6/remote-step.sh TARGET VARIANT RATE BASE_URL
set -uo pipefail
TARGET=$1 VARIANT=$2 RATE=$3 BASE=$4
cd ~/bench
source ~/bench/.db.env   # DB_HOST DB_PORT DB_USER DB_PASS (chmod 600, never committed)
SCHEMA=bench_optimized; [ "$VARIANT" = naive ] && SCHEMA=bench_naive
MYSQL_PWD="$DB_PASS" mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USER" "$SCHEMA" < shared/reset.sql
mkdir -p results/raw
name="$TARGET-$VARIANT-$RATE"
vmstat -n 5 > "results/raw/$name.vmstat" & VM=$!
ulimit -n 65535 2>/dev/null || ulimit -n "$(ulimit -Hn)"
~/bin/k6 run -q --no-color -e BASE_URL="$BASE" -e VARIANT="$VARIANT" -e RATE="$RATE" \
  -e OUT="results/raw/$name.json" k6/bench.js > "results/raw/$name.log" 2>&1
kill $VM 2>/dev/null
tail -1 "results/raw/$name.log" | grep '^{' || cat "results/raw/$name.json"
