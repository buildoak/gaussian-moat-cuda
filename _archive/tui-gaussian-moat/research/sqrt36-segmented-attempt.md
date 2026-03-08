---
date: 2026-02-27
engine: coordinator
status: complete
---

# sqrt(36) Segmented Attempt

## Goal
Run segmented strip-BFS at `k=5.99` and increasing norm bounds, validate implementation against whole-bitmap checkpoints, and evaluate whether the origin component is trapped.

## Environment
- Binary: `target/release/tui-gaussian-moat`
- Command form:
  - `segmented-bfs --norm-bound <N> --step-size <k> --strip-height <H>`

## Recorded Runs (from research/logs)

| Norm Bound | k | Strip Height | Trapped | Origin Component | Max Norm | Strips | Total Primes | Time |
|---|---|---|---|---:|---:|---:|---:|---|
| 10,000 | 2.0 | 50 | true | 92 | 2,053 | 2 | 623 | 1.433583ms |
| 100,000 | 3.0 | 100 | true | 380 | 8,737 | 3 | 4,818 | 25.82425ms |
| 1,000,000 | 5.99 | 500 | false | 39,263 | 999,961 | 2 | 39,263 | 418.622167ms |
| 10,000,000 | 5.99 | 500 | false | 332,401 | 9,999,973 | 5 | 332,406 | 4.601280583s |
| 100,000,000 | 5.99 | 500 | false | 2,880,686 | 99,999,989 | 15 | 2,881,124 | 65.622264417s |
| 1,000,000,000 | 5.99 | 1000 | false | 25,409,386 | 999,999,937 | 23 | 25,425,200 | 817.210556125s |

Log files:
- `research/logs/segmented-bfs-n10000-k2.0-h50.log`
- `research/logs/segmented-bfs-n100000-k3.0-h100.log`
- `research/logs/segmented-bfs-n1000000-k5.99-h500.log`
- `research/logs/segmented-bfs-n10000000-k5.99-h500.log`
- `research/logs/segmented-bfs-n100000000-k5.99-h500.log`

## Additional Run 4 Edge-Case Validation

### 1) k larger than strip height (`k=3.0`, `H=1`)
Command:
```bash
cargo run --release -- segmented-bfs --norm-bound 100000 --step-size 3.0 --strip-height 1
cargo run --release -- bfs --norm-bound 100000 --step-size 3.0
```
Result:
- segmented: `origin_component_size=380`, `max_norm_reached=8737`, `trapped=true`
- whole-bitmap octant BFS: `bfs_reachable_count=380`, `bfs_max_norm_reached=8737`, `bfs_trapped=true`
- status: MATCH

### 2) multi-strip spanning stress (`k=5.99`, `H=1`)
Command:
```bash
cargo run --release -- segmented-bfs --norm-bound 1000000 --step-size 5.99 --strip-height 1
cargo run --release -- bfs --norm-bound 1000000 --step-size 5.99
```
Result:
- segmented: `origin_component_size=39263`, `max_norm_reached=999961`, `trapped=false`, `strips_processed=708`
- whole-bitmap octant BFS: `bfs_reachable_count=39263`, `bfs_max_norm_reached=999961`, `bfs_trapped=false`
- status: MATCH

### 3) non-divisible last strip (`k=2.0`, `H=7`)
Command:
```bash
cargo run --release -- segmented-bfs --norm-bound 10000 --step-size 2.0 --strip-height 7
```
Result:
- `origin_component_size=92`, `max_norm_reached=2053`, `trapped=true`, `strips_processed=11`
- matches known `k=2.0` checkpoint

## Attempt Status for sqrt(36)
At `k=5.99` the component reaches near-boundary norms (`>0.999 * norm_bound`) for all tested segmented runs through `10^9`; no trapping behavior is observed in this range.

### Component Saturation at k=5.99
| Norm Bound | Origin / Total Primes | Saturation |
|---|---|---|
| 10^6 | 39,263 / 39,263 | 100.0% |
| 10^7 | 332,401 / 332,406 | 99.999% |
| 10^8 | 2,880,686 / 2,881,124 | 99.98% |
| 10^9 | 25,409,386 / 25,425,200 | 99.94% |

The origin component contains virtually all Gaussian primes at every tested scale.

### Performance Scaling
Time per decade: approximately 12-16x.
Projected: 10^10 ~2.7h, 10^11 ~36h, 10^12 ~20 days.

### Memory Scaling
UF: ~32 bytes/prime. At 10^9: ~800 MB. At 10^10: ~6.4 GB. At 10^11+: requires compaction.

## Conclusion
**sqrt(36) NOT reproduced.** The origin component fully saturates the search space at every tested norm through 10^9. To push further, the inner loop needs optimization (spatial index or octant-only offset table) and UF compaction for norms beyond 10^10.
