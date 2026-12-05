# Results: p95 latency per load level

Measured over 2 minutes after a 30 s warm-up, from a k6 box in Virginia to Laravel Cloud us-east-1.
A step "fails" when 20% or more requests error or the app cannot keep up with 90% of the target rate;
higher rates are then skipped.

| app | 10 rps | 50 rps | 100 rps | 250 rps |
|---|---|---|---|---|
| PHP-FPM naive | 1726 ms | **failed** (21.14% errors, 17.7 rps) | skipped | skipped |
| PHP Octane naive | 807 ms | 10000 ms (12.57% err) | **failed** (100% errors, 1.5 rps) | skipped |
| Go naive | 253 ms | 3319 ms | 8998 ms (3.24% err) | **failed** (99.3% errors, 1.2 rps) |
| PHP-FPM optimized | 179 ms | 1042 ms | 3623 ms (0.73% err) | **failed** (100% errors, 0.7 rps) |
| PHP Octane optimized | 148 ms | 805 ms | 2955 ms | 4211 ms |
| Go optimized | 126 ms | 161 ms | 149 ms | 192 ms |

p50 / p95 / p99 in ms (rps achieved, error %):

- PHP-FPM naive @ 10: 161 / 1726 / 2725 (10.0 rps, 0% err, 0 dropped)
- PHP-FPM naive @ 50: 6609 / 10000 / 10001 (17.7 rps, 21.14% err, 0 dropped) FAILED
- PHP Octane naive @ 10: 131 / 807 / 1506 (10.0 rps, 0% err, 0 dropped)
- PHP Octane naive @ 50: 4635 / 10000 / 10001 (47.0 rps, 12.57% err, 0 dropped)
- PHP Octane naive @ 100: 9987 / 9990 / 9991 (1.5 rps, 100% err, 0 dropped) FAILED
- Go naive @ 10: 93 / 253 / 665 (10.0 rps, 0% err, 0 dropped)
- Go naive @ 50: 102 / 3319 / 5551 (49.1 rps, 0% err, 0 dropped)
- Go naive @ 100: 109 / 8998 / 10000 (95.5 rps, 3.24% err, 0 dropped)
- Go naive @ 250: 30 / 104 / 154 (1.2 rps, 99.3% err, 0 dropped) FAILED
- PHP-FPM optimized @ 10: 65 / 179 / 255 (10.0 rps, 0% err, 0 dropped)
- PHP-FPM optimized @ 50: 50 / 1042 / 2330 (49.9 rps, 0% err, 0 dropped)
- PHP-FPM optimized @ 100: 53 / 3623 / 8777 (98.2 rps, 0.73% err, 0 dropped)
- PHP-FPM optimized @ 250: 101 / 252 / 282 (0.7 rps, 100% err, 0 dropped) FAILED
- PHP Octane optimized @ 10: 55 / 148 / 225 (10.0 rps, 0% err, 0 dropped)
- PHP Octane optimized @ 50: 41 / 805 / 1299 (50.0 rps, 0% err, 0 dropped)
- PHP Octane optimized @ 100: 38 / 2955 / 4298 (98.6 rps, 0% err, 0 dropped)
- PHP Octane optimized @ 250: 48 / 4211 / 5092 (243.6 rps, 0% err, 0 dropped)
- Go optimized @ 10: 41 / 126 / 164 (10 rps, 0% err, 0 dropped)
- Go optimized @ 50: 37 / 161 / 561 (50.0 rps, 0% err, 0 dropped)
- Go optimized @ 100: 34 / 149 / 411 (100 rps, 0% err, 0 dropped)
- Go optimized @ 250: 32 / 192 / 643 (250.0 rps, 0% err, 0 dropped)
