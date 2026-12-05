#!/usr/bin/env bash
# Runs ON the OVH load box (start with nohup), so a dropped laptop SSH session can't lose a run.
#   nohup ~/bench/k6/run-matrix-remote.sh "go:naive:100,250" "php-fpm:cached:100,250" … > ~/bench/results/raw/remote.out 2>&1 &
# Each argument is target:variant:rate,rate,… — rates run in order and the rest are skipped once one fails.
# URLs come from ~/bench/targets.env (PHP_FPM_URL, PHP_OCTANE_URL, GO_URL).
set -uo pipefail
cd ~/bench
source ~/bench/targets.env
url() { case $1 in php-fpm) echo "$PHP_FPM_URL";; php-octane) echo "$PHP_OCTANE_URL";; go) echo "$GO_URL";; esac; }
log() { echo "[$(date -u +%H:%M:%S)] $*" >> results/raw/matrix.log; }
for spec in "$@"; do
  IFS=: read -r t v rates <<< "$spec"
  stop=0
  for r in ${rates//,/ }; do
    name="$t-$v-$r"
    if [ $stop = 1 ]; then log "skip $name (previous step failed)"; echo '{"skipped":true}' > "results/raw/$name.json"; continue; fi
    sleep 65
    log "run  $name"
    start=$(date -u +%s)
    bash k6/remote-step.sh "$t" "$v" "$r" "$(url "$t")" > /dev/null
    echo "{\"start\":$start,\"end\":$(date -u +%s)}" > "results/raw/$name.window.json"
    line=$(python3 -I k6/step-status.py "results/raw/$name.json" "$r" 2>&1 | tail -1)
    log "     $name $line"
    [[ $line == ok* ]] || stop=1
  done
done
log "matrix done"
