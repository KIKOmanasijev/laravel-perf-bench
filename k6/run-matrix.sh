#!/usr/bin/env bash
# Orchestrates the whole matrix from the laptop; k6 itself runs on the OVH box.
#   PHP_FPM_URL=… PHP_OCTANE_URL=… GO_URL=… ENV_IDS="php-fpm=env-… php-octane=env-… go=env-…" \
#   DB_CLUSTER=… k6/run-matrix.sh [targets…]
# A target's higher rates are skipped once a step fails (error rate >= 20%, aborted, or < 90% of
# the target RPS achieved). 65 s pause before each step so the 60 s caches expire and queues drain.
set -uo pipefail
cd "$(dirname "$0")/.."
BOX=ubuntu@15.204.239.13
RATES=${RATES:-"10 50 100 250"}
VARIANTS=${VARIANTS:-"naive cached"}
TARGETS=${*:-"php-fpm php-octane go"}
mkdir -p results/raw
rsync -q -a k6/bench.js k6/remote-step.sh "$BOX:bench/k6/" && rsync -q -a shared/ "$BOX:bench/shared/"
url() { case $1 in php-fpm) echo "$PHP_FPM_URL";; php-octane) echo "$PHP_OCTANE_URL";; go) echo "$GO_URL";; esac; }
envid() { for kv in $ENV_IDS; do [ "${kv%%=*}" = "$1" ] && echo "${kv#*=}"; done; }
log() { echo "[$(date -u +%H:%M:%S)] $*" | tee -a results/raw/matrix.log; }

for t in $TARGETS; do
  for v in $VARIANTS; do
    stop=0
    for r in $RATES; do
      name="$t-$v-$r"
      if [ $stop = 1 ]; then log "skip $name (previous step failed)"; echo '{"skipped":true}' > "results/raw/$name.json"; continue; fi
      sleep 65
      log "run  $name"
      start=$(date -u +%s)
      ssh -o ServerAliveInterval=30 "$BOX" "bash ~/bench/k6/remote-step.sh $t $v $r $(url "$t")" > /dev/null
      rsync -q -a "$BOX:bench/results/raw/$name.*" results/raw/
      echo "{\"start\":$start,\"end\":$(date -u +%s)}" > "results/raw/$name.window.json"
      line=$(python3 -I k6/step-status.py "results/raw/$name.json" "$r" 2>&1)
      log "     $name $line"
      [[ $line == ok* ]] || stop=1
    done
  done
  id=$(envid "$t"); [ -n "$id" ] && cloud env:metrics "$id" --period=1h --json -n > "results/raw/$t.metrics.json" 2>/dev/null
done
[ -n "${DB_CLUSTER:-}" ] && cloud db-cluster:metrics "$DB_CLUSTER" --period=6h --json -n > results/raw/db.metrics.json 2>/dev/null
log "matrix done"
