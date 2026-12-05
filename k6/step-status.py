#!/usr/bin/env python3
"""step-status.py result.json target_rps -> 'ok …' or 'FAIL …' (FAIL when error rate >= 20%,
aborted, or under 90% of the target rate achieved)."""
import json, sys
d = json.load(open(sys.argv[1])); r = int(sys.argv[2])
bad = d.get('aborted') or (d.get('error_rate') or 0) >= 0.2 or d.get('achieved_rps', 0) < 0.9 * r
l = d['latency_ms']
print('FAIL' if bad else 'ok',
      f"rps={d['achieved_rps']:.1f} err={100 * (d['error_rate'] or 0):.1f}% "
      f"p50={l['p50']:.0f} p95={l['p95']:.0f} p99={l['p99']:.0f} dropped={d['dropped_iterations']}")
