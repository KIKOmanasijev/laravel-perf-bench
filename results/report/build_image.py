#!/usr/bin/env python3
"""build_image.py data.json out.html : results table image, same look as the roadmap image."""
import json, sys
d = json.load(open(sys.argv[1]))

def cell(c):
    if not isinstance(c, dict):
        c = {'v': c}
    v = c['v']
    est = '<i class="est">estimate</i>' if c.get('est') else ''
    note = f'<div class="cnote">{c["note"]}</div>' if c.get('note') else ''
    if v == 'fail':
        return f'<td><div class="pill fail{" isest" if est else ""}"><span class="x">&#10005;</span> fell over{est}</div>{note}</td>'
    cls = 'good' if v < 150 else 'ok' if v < 500 else 'bad'
    return f'<td><div class="pill {cls}{" isest" if est else ""}"><b>{v:,}</b><span>ms</span>{est}</div>{note}</td>'

rows = ''
for i, r in enumerate(d['rows']):
    sep = ' class="split"' if i == 2 else ''
    tag = f'<span class="tag {r["tag"]}">{r["tag"]}</span>'
    rows += f'<tr{sep}><th><div class="who">{r["label"]} {tag}</div><div class="sub">{r["sub"]}</div></th>' + ''.join(cell(c) for c in r['cells']) + '</tr>'
heads = ''.join(f'<td class="h">{r} <small>req/s</small></td>' for r in d['rates'])
has_est = any(isinstance(c, dict) and c.get('est') for r in d['rows'] for c in r['cells'])
legend = '<div class="legend" style="margin:0 0 14px"><i class="est">estimate</i> = not measured yet</div>' if has_est else ''
badge = '<div class="preview">PREVIEW &middot; projected numbers</div>' if d.get('preview') else ''

html = f'''<!doctype html><html><head><meta charset="utf-8">
<link href="https://fonts.googleapis.com/css2?family=Inter+Tight:wght@500;600;700;800;900&family=Instrument+Serif:ital@1&family=Caveat:wght@600;700&family=JetBrains+Mono:wght@500;700;800&display=block" rel="stylesheet">
<style>
:root{{--red:#F53003;--ink:#141210;--muted:#6F665E;--paper:#FBF6EF;--line:#E9DFD3;--green:#1F8A4C;--amber:#C27A00}}
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{width:2000px;height:2000px;background:var(--paper);overflow:hidden}}
body{{font-family:'Inter Tight',sans-serif;color:var(--ink);position:relative}}
.dots{{position:absolute;inset:0;background-image:radial-gradient(#d9cdbf 1.6px,transparent 1.6px);background-size:44px 44px;opacity:.5;-webkit-mask-image:radial-gradient(ellipse 80% 70% at 60% 55%,#000 30%,transparent 85%)}}
.glow{{position:absolute;border-radius:50%;filter:blur(90px)}}
.g1{{width:900px;height:900px;right:-260px;top:-200px;background:#ffcdb8;opacity:.75}}
.g2{{width:700px;height:700px;left:-300px;bottom:-200px;background:#ffe3c9;opacity:.8}}
.top{{position:absolute;left:110px;top:100px;right:110px}}
.kicker{{font-family:'Caveat';font-size:58px;color:var(--red);transform:rotate(-2deg);display:inline-block;margin-bottom:6px}}
h1{{font-weight:900;font-size:112px;line-height:.98;letter-spacing:-4.5px}}
h1 .serif{{font-family:'Instrument Serif';font-style:italic;font-weight:400;letter-spacing:-2px;font-size:124px;color:var(--red)}}
.lead{{font-weight:600;font-size:38px;color:var(--muted);margin-top:30px;letter-spacing:-.5px;line-height:1.25}}
.rows{{position:absolute;right:110px;top:120px;width:520px;background:linear-gradient(135deg,#F53003,#FF5A2A);color:#fff;border-radius:34px;padding:30px 38px 32px;box-shadow:0 30px 60px -30px rgba(245,48,3,.55);transform:rotate(2deg)}}
.rows .n{{font-weight:900;font-size:120px;letter-spacing:-6px;line-height:.9}}
.rows .n small{{font-size:46px;letter-spacing:-1px;margin-left:10px}}
.rows .d{{font-family:'JetBrains Mono';font-weight:700;font-size:25px;color:#ffe3d8;margin-top:16px;line-height:1.5}}
.rows .box{{display:inline-block;margin-top:16px;background:#141210;color:#fff;font-weight:800;font-size:27px;padding:9px 18px;border-radius:999px;letter-spacing:-.3px}}
.card{{position:absolute;left:110px;right:110px;top:690px;background:#fff;border-radius:40px;border:2px solid #f1e7dc;box-shadow:0 40px 80px -40px rgba(80,30,0,.35);padding:30px 46px 20px}}
table{{width:100%;border-collapse:collapse}}
td.h{{font-family:'JetBrains Mono';font-weight:800;font-size:40px;text-align:center;padding:14px 0 26px;color:var(--ink)}}
td.h small{{font-size:24px;color:var(--muted);font-weight:500}}
.cap{{font-family:'JetBrains Mono';font-size:24px;color:var(--muted);text-align:left;vertical-align:bottom;padding-bottom:26px}}
tr th{{text-align:left;padding:24px 0;width:430px}}
tr + tr th, tr + tr td{{border-top:2px solid #f3ebe2}}
tr.split th, tr.split td{{border-top:4px dashed #ead9c8}}
.who{{font-weight:900;font-size:62px;letter-spacing:-2px;display:flex;align-items:center;gap:18px}}
.sub{{font-family:'JetBrains Mono';font-size:24px;color:var(--muted);margin-top:4px}}
.tag{{font-size:26px;font-weight:800;letter-spacing:0;padding:8px 18px;border-radius:999px;transform:translateY(-4px)}}
.tag.naive{{background:#f1e7dc;color:#7a6b5e}}
.tag.optimized{{background:var(--red);color:#fff}}
td{{text-align:center;padding:24px 10px}}
.pill{{display:inline-flex;align-items:baseline;justify-content:center;gap:8px;min-width:330px;padding:22px 0;border-radius:26px;font-weight:900}}
.pill b{{font-size:68px;letter-spacing:-2px}}
.pill span{{font-size:30px;font-weight:700}}
.good{{background:#e6f4ea;color:var(--green)}}
.ok{{background:#fdf1dc;color:var(--amber)}}
.bad{{background:#fde5dc;color:#c2410c}}
.fail{{background:var(--ink);color:#fff;font-size:40px;align-items:center;font-weight:800;letter-spacing:-.5px}}
.fail .x{{color:var(--red);font-size:40px}}
.foot{{position:absolute;left:110px;right:110px;bottom:80px;display:flex;justify-content:space-between;align-items:flex-end}}
.note{{font-family:'Caveat';font-weight:700;font-size:50px;color:var(--ink);transform:rotate(-1.5deg);max-width:1150px;line-height:1.05}}
.note b{{color:var(--red)}}
.meta{{font-family:'JetBrains Mono';font-size:24px;color:var(--muted);text-align:right;line-height:1.55}}

.pill{{position:relative}}
.isest{{opacity:.55;border:3px dashed currentColor}}
.est{{position:absolute;top:-16px;right:-14px;font-style:normal;font-family:'JetBrains Mono';font-weight:800;font-size:20px;letter-spacing:.5px;text-transform:uppercase;background:#fff;color:var(--muted);border:2px solid #d9cbbd;padding:5px 12px;border-radius:999px;transform:rotate(4deg)}}
.cnote{{font-family:'JetBrains Mono';font-size:20px;color:var(--muted);margin-top:8px}}
.legend{{font-family:'JetBrains Mono';font-size:24px;color:var(--muted);margin-top:18px}}
.legend .est{{position:static;display:inline-block;transform:rotate(-2deg);margin-right:8px}}
.preview{{position:absolute;right:110px;top:110px;font-family:'JetBrains Mono';font-weight:800;font-size:26px;color:#fff;background:var(--red);padding:12px 22px;border-radius:999px;transform:rotate(3deg)}}
</style></head><body>
<div class="glow g1"></div><div class="glow g2"></div><div class="dots"></div>{badge}
<div class="top">
  <div class="kicker">same app, same SQL, same servers &rarr;</div>
  <h1>Laravel Go won't fix<br><span class="serif">your N+1 queries.</span></h1>
  <div class="lead">p95 response time under load. Lower is better.<br>"Naive" makes {d.get("mistakes", 6)} everyday mistakes. "Optimized" fixes them (and caches).</div>
</div>
<div class="rows"><div class="n">1.5M<small>rows</small></div><div class="d">25,000 users<br>250,000 posts<br>1,250,000 comments</div><div class="box">on 1 shared vCPU &middot; 2 GB RAM</div></div>
<div class="card"><table>
<tr><td class="cap">traffic &rarr;</td>{heads}</tr>
{rows}
</table></div>
<div class="foot">
  <div class="note">{d.get("note", "")}</div>
  <div class="meta">{legend}Laravel Cloud &middot; Flex, 2 GB<br>MySQL 8.4 &middot; us-east-1<br>k6 &middot; 2 min per step</div>
</div>
</body></html>'''
open(sys.argv[2], 'w').write(html)
