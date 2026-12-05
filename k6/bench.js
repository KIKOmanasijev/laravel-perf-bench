// Constant-arrival-rate load test for one target + variant at one rate.
//   k6 run -e BASE_URL=https://… -e VARIANT=optimized -e RATE=100 -e OUT=result.json bench.js
// 30 s warm-up (tagged phase=warmup, ignored) then the measured window (phase=measure).
// 80% feed pages, 20% single posts. The request sequence is deterministic per iteration number,
// so every target sees the same URLs in the same order.
import http from 'k6/http';
import exec from 'k6/execution';

const BASE = __ENV.BASE_URL;
const VARIANT = __ENV.VARIANT;
const RATE = parseInt(__ENV.RATE || '10', 10);
const WARMUP = __ENV.WARMUP || '30s';
const DURATION = __ENV.DURATION || '2m';
const POSTS = parseInt(__ENV.POSTS || '250000', 10);
const CATEGORIES = 500;
const vus = Math.min(Math.max(RATE * 2, 20), 400);

const scenario = (phase, startTime, duration) => ({
  executor: 'constant-arrival-rate', rate: RATE, timeUnit: '1s', duration, startTime,
  preAllocatedVUs: vus, maxVUs: 1500, gracefulStop: '10s', tags: { phase }, exec: 'hit',
});

export const options = {
  scenarios: { warmup: scenario('warmup', '0s', WARMUP), measure: scenario('measure', WARMUP, DURATION) },
  summaryTrendStats: ['avg', 'min', 'med', 'max', 'p(90)', 'p(95)', 'p(99)'],
  thresholds: {
    // Declared so k6 reports the measure-only submetrics; the abort stops hopeless runs early.
    'http_req_duration{phase:measure}': ['max>=0'],
    'http_req_duration{phase:measure,endpoint:feed}': ['max>=0'],
    'http_req_duration{phase:measure,endpoint:post}': ['max>=0'],
    'http_reqs{phase:measure}': ['count>=0'],
    'dropped_iterations{phase:measure}': ['count>=0'],
    'http_req_failed{phase:measure}': [{ threshold: 'rate<0.2', abortOnFail: true, delayAbortEval: '20s' }],
  },
  discardResponseBodies: true,
  noConnectionReuse: false,
};

function rng(seed) { // mulberry32
  return () => {
    seed |= 0; seed = (seed + 0x6D2B79F5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function hit() {
  const r = rng(exec.scenario.iterationInTest + (exec.scenario.name === 'measure' ? 1e7 : 0));
  const params = { timeout: '10s', tags: {} };
  if (r() < 0.8) {
    const cat = 1 + Math.floor(r() * CATEGORIES);
    const x = r();
    const page = x < 0.5 ? 1 : x < 0.75 ? 2 : x < 0.875 ? 3 : x < 0.95 ? 4 : 5;
    params.tags = { endpoint: 'feed', name: 'feed' };
    http.get(`${BASE}/api/${VARIANT}/categories/category-${cat}/posts?page=${page}`, params);
  } else {
    const id = 1 + Math.floor(r() * POSTS);
    params.tags = { endpoint: 'post', name: 'post' };
    http.get(`${BASE}/api/${VARIANT}/posts/${id}`, params);
  }
}

function seconds(d) { const m = /^(\d+)(s|m)$/.exec(d); return m ? +m[1] * (m[2] === 'm' ? 60 : 1) : NaN; }

export function handleSummary(data) {
  const m = (k) => (data.metrics[k] || {}).values || {};
  const d = m('http_req_duration{phase:measure}');
  const reqs = m('http_reqs{phase:measure}');
  const out = {
    base_url: BASE, variant: VARIANT, target_rps: RATE, duration: DURATION,
    requests: reqs.count || 0, achieved_rps: (reqs.count || 0) / seconds(DURATION),
    error_rate: m('http_req_failed{phase:measure}').rate ?? null,
    dropped_iterations: m('dropped_iterations{phase:measure}').count || 0,
    latency_ms: { p50: d.med, p90: d['p(90)'], p95: d['p(95)'], p99: d['p(99)'], max: d.max, avg: d.avg },
    feed_ms: m('http_req_duration{phase:measure,endpoint:feed}'),
    post_ms: m('http_req_duration{phase:measure,endpoint:post}'),
    aborted: !!(data.state && data.state.testRunDurationMs && data.metrics['http_req_failed{phase:measure}'] &&
      data.metrics['http_req_failed{phase:measure}'].thresholds &&
      Object.values(data.metrics['http_req_failed{phase:measure}'].thresholds).some((t) => !t.ok)),
  };
  return { [__ENV.OUT || 'result.json']: JSON.stringify(out, null, 2), stdout: JSON.stringify(out) + '\n' };
}
