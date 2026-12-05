#!/usr/bin/env python3
"""Turn results/raw/*.json into results/summary.json and results/SUMMARY.md."""
import json, pathlib
root = pathlib.Path(__file__).resolve().parents[1]
raw = root / 'raw'
TARGETS = ['php-fpm', 'php-octane', 'go']
VARIANTS = {'naive': 'naive', 'cached': 'optimized'}
RATES = [10, 50, 100, 250]

def cell(t, v, r):
    f = raw / f'{t}-{v}-{r}.json'
    if not f.exists():
        return {'status': 'missing'}
    d = json.loads(f.read_text())
    if d.get('skipped'):
        return {'status': 'skipped'}
    err = d.get('error_rate') or 0
    ok = not d.get('aborted') and err < 0.2 and d['achieved_rps'] >= 0.9 * r
    l = d['latency_ms']
    return {'status': 'ok' if ok else 'failed', 'rps': round(d['achieved_rps'], 1),
            'error_pct': round(100 * err, 2), 'p50': round(l['p50'] or 0), 'p95': round(l['p95'] or 0),
            'p99': round(l['p99'] or 0), 'dropped': d.get('dropped_iterations', 0)}

summary = {t: {VARIANTS[v]: {r: cell(t, v, r) for r in RATES} for v in VARIANTS} for t in TARGETS}
(root / 'summary.json').write_text(json.dumps(summary, indent=2))

def fmt(c):
    if c['status'] in ('missing', 'skipped'):
        return 'not run' if c['status'] == 'missing' else 'skipped'
    s = f"{c['p95']} ms"
    if c['status'] == 'failed':
        s = f"**failed** ({c['error_pct']}% errors, {c['rps']} rps)"
    elif c['error_pct'] > 0:
        s += f" ({c['error_pct']}% err)"
    return s

lines = ['# Results: p95 latency per load level', '',
         'Measured over 2 minutes after a 30 s warm-up, from a k6 box in Virginia to Laravel Cloud us-east-1.',
         'A step "fails" when 20% or more requests error or the app cannot keep up with 90% of the target rate;',
         'higher rates are then skipped.', '',
         '| app | ' + ' | '.join(f'{r} rps' for r in RATES) + ' |', '|---|' + '---|' * len(RATES)]
names = {'php-fpm': 'PHP-FPM', 'php-octane': 'PHP Octane', 'go': 'Go'}
for v in ['naive', 'optimized']:
    for t in TARGETS:
        lines.append(f'| {names[t]} {v} | ' + ' | '.join(fmt(summary[t][v][r]) for r in RATES) + ' |')
lines += ['', 'p50 / p95 / p99 in ms (rps achieved, error %):', '']
for v in ['naive', 'optimized']:
    for t in TARGETS:
        for r in RATES:
            c = summary[t][v][r]
            if c['status'] in ('ok', 'failed'):
                lines.append(f"- {names[t]} {v} @ {r}: {c['p50']} / {c['p95']} / {c['p99']} ({c['rps']} rps, {c['error_pct']}% err, {c['dropped']} dropped){' FAILED' if c['status']=='failed' else ''}")
(root / 'SUMMARY.md').write_text('\n'.join(lines) + '\n')
print((root / 'SUMMARY.md').read_text())
