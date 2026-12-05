#!/usr/bin/env bash
# Cross-app parity check (local only). Both apps must run with BENCH_DEBUG=true.
#   shared/parity.sh http://127.0.0.1:8001 http://127.0.0.1:8002
# Pass the same URL twice to check a single app against the expected query counts only.
# Exit code 0 only when status codes, normalised JSON and X-Query-Count match for every URL.
set -uo pipefail
PHP_URL=${1:?PHP base URL}; GO_URL=${2:?Go base URL}
MYSQL=${MYSQL:-"docker exec -i perfbench-mysql mysql -uroot -pperfbench"}
REDIS=${REDIS:-"docker exec -i perfbench-redis redis-cli"}
cd "$(dirname "$0")"
command -v jq >/dev/null || { echo "jq is required"; exit 2; }

fail=0
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

reset_state() {
  sleep 0.5   # let queued view jobs from the previous call finish first
  $MYSQL bench_naive < reset.sql 2>/dev/null
  $MYSQL bench_optimized < reset.sql 2>/dev/null
  $REDIS FLUSHALL >/dev/null   # the cache lives in Redis database 1, the queue in 0
}

fetch() { # base path out -> writes body to out, prints "status querycount"
  curl -s -o "$2.body" -D "$2.hdr" -w '%{http_code}' "$1/api$3" > "$2.code"
  printf '%s %s' "$(cat "$2.code")" "$(grep -i '^x-query-count:' "$2.hdr" | tr -d '\r' | awk '{print $2}')"
}

# Expected query count for a full response, or "" when not checked. Laravel Go reads a row back
# after model.Create and model.Increment, so the naive post page runs 2 more queries in Go.
expected_count() { # app variant path status
  local app=$1 v=$2 p=$3 st=$4
  [ "$st" = 200 ] || { echo 1; return; }
  case "$v:$p" in
    *page=999*)            echo 2 ;;
    naive:*/categories/*)  echo 42 ;;
    *:*/categories/*)      echo 3 ;;
    naive:/naive/posts/*)
      local id=${p##*/} c extra=0
      c=$($MYSQL -N bench_naive -e "SELECT LEAST(10, COUNT(*)) FROM comments WHERE post_id=$id" 2>/dev/null)
      [ "$app" = go ] && extra=2
      echo $((5 + c + extra)) ;;
    *)  # optimized and cached: post, author, comments and, when there are comments, their authors
      local id=${p##*/} c
      c=$($MYSQL -N bench_optimized -e "SELECT COUNT(*) > 0 FROM comments WHERE post_id=$id" 2>/dev/null)
      echo $((3 + c)) ;;
  esac
}

check() { # variant path
  local v=$1 p=$2
  reset_state; local a; a=$(fetch "$PHP_URL" "$tmp/php" "$p")
  reset_state; local b; b=$(fetch "$GO_URL"  "$tmp/go"  "$p")
  local sa=${a%% *} qa=${a#* } sb=${b%% *} qb=${b#* }
  local ja jb
  ja=$(jq -S -c . "$tmp/php.body" 2>/dev/null || echo "INVALID JSON")
  jb=$(jq -S -c . "$tmp/go.body"  2>/dev/null || echo "INVALID JSON")
  local ea eb; ea=$(expected_count php "$v" "$p" "$sa"); eb=$(expected_count go "$v" "$p" "$sb")
  local ok=1 why=""
  [ "$sa" = "$sb" ] || { ok=0; why+=" status php=$sa go=$sb;"; }
  [ "$ja" = "$jb" ] || { ok=0; why+=" body differs;"; }
  [ "$qa" = "$ea" ] || { ok=0; why+=" php queries $qa != expected $ea;"; }
  [ "$qb" = "$eb" ] || { ok=0; why+=" go queries $qb != expected $eb;"; }
  if [ $ok = 1 ]; then echo "ok    $p  ($sa, php $qa / go $qb queries)"; else
    echo "FAIL  $p :$why"; fail=1
    [ "$ja" = "$jb" ] || diff <(echo "$ja" | jq .) <(echo "$jb" | jq .) | head -20
  fi
}

cache_hit() { # path base name: the second call reads from the cache (1 query: the route model) and returns the same body
  local p=$1 base=$2 name=$3
  reset_state; fetch "$base" "$tmp/c1" "$p" >/dev/null
  local r; r=$(fetch "$base" "$tmp/c2" "$p")
  if [ "${r#* }" = 1 ] && cmp -s <(jq -S -c . "$tmp/c1.body") <(jq -S -c . "$tmp/c2.body"); then echo "ok    $name cache hit $p"; else
    echo "FAIL  $name cache hit $p : second call ran ${r#* } queries or returned a different body"; fail=1; fi
}

for v in naive optimized cached; do
  echo "== $v"
  for p in "/$v/categories/category-7/posts" "/$v/categories/category-7/posts?page=2" \
           "/$v/categories/category-500/posts?page=3" "/$v/categories/category-1/posts?page=999" \
           "/$v/categories/does-not-exist/posts" \
           "/$v/posts/1" "/$v/posts/123" "/$v/posts/6" "/$v/posts/30479" "/$v/posts/999999999"; do
    check "$v" "$p"
  done
done
echo "== cache hits"
for p in "/cached/categories/category-7/posts" "/cached/posts/123"; do
  cache_hit "$p" "$PHP_URL" php; cache_hit "$p" "$GO_URL" go
done

reset_state
[ $fail = 0 ] && echo "PARITY OK" || { echo "PARITY FAILED"; exit 1; }
