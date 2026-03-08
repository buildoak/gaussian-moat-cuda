---
date: 2026-02-27
engine: coordinator
status: complete
---

# Segmented Moat Detector: Run 4 Results

## Algorithm Description
The segmented moat detector processes Gaussian primes in horizontal strips of first-octant coordinates `(a, b)` and assigns global component IDs with a Union-Find. Connectivity inside each strip is built using D4 image expansion plus canonicalization back to `(a >= b >= 0)`. Cross-strip edges are resolved by retaining prior-strip boundary primes that can still reach future strips under step size `k`, then unioning them with primes in the next strip's bottom interaction zone.

## Implementation
- segmented_sieve.rs: Strip-based Gaussian prime generation
- bfs_segmented.rs: Strip BFS with D4 expansion and cross-strip Union-Find
- union_find.rs: Weighted UF with path compression, component size/max_norm tracking

## Cross-Validation Results
| k | Norm Bound | Segmented | Whole-Bitmap | Match? |
|---|------------|-----------|--------------|--------|
| 2.0 | 10,000 | 92 | 92 | YES |
| 3.0 | 100,000 | 380 | 380 | YES |

## Scalability Results
| Norm Bound | k | Strip Height | Trapped? | Component Size | Max Norm | Time |
|------------|---|-------------|----------|----------------|----------|------|
| 10^4 | 2.0 | 50 | YES | 92 | 2,053 | 1.4ms |
| 10^5 | 3.0 | 100 | YES | 380 | 8,737 | 26ms |
| 10^6 | 5.99 | 500 | NO | 39,263 | 999,961 | 0.4s |
| 10^7 | 5.99 | 500 | NO | 332,401 | 9,999,973 | 4.6s |
| 10^8 | 5.99 | 500 | NO | 2,880,686 | 99,999,989 | 66s |
| 10^9 | 5.99 | 1000 | NO | 25,409,386 | 999,999,937 | 817s (13.6min) |

## sqrt(36) Status
At k=5.99 (just below sqrt(36) = 5.9999...), the origin component escapes to the boundary at every tested norm up to 10^9. The component consistently reaches primes with norm > 0.999 * norm_bound, meaning it is NOT trapped.

At norm 10^9, the origin component contains 25,409,386 of 25,425,200 total primes (99.94%), confirming that essentially all primes are connected at k=5.99.

This suggests:
1. The moat at sqrt(36) does not exist at norms below 10^9
2. The moat requires norm bounds of 10^10+ to become apparent (sqrt(26) required ~2*10^10)
3. Extrapolating from sqrt(26): the sqrt(36) moat boundary may require norm ~10^12-10^14

## Performance Analysis
Runtime growth is approximately multiplicative by decade: `10^5/10^4 ~ 18x`, `10^6/10^5 ~ 16x`, `10^7/10^6 ~ 11x`, `10^8/10^7 ~ 14x`, so the observed trend is roughly ~15x per decade.

The dominant cost is D4 neighbor expansion and neighbor membership checks; UF operations remain close to amortized near-constant time and are not the primary bottleneck in current runs.

## Memory Limits
Current approach: global Union-Find with all primes.
- 10^8: ~3M primes, ~96MB UF, feasible
- 10^9: ~25M primes, ~800MB UF, feasible
- 10^10: ~200M primes, ~6.4GB UF, tight
- 10^12: ~16B primes, ~512GB UF, NOT feasible without compaction

## Recommendations for sqrt(38) Push
1. Need UF compaction for norms beyond 10^10
2. D4 expansion is the bottleneck -- consider octant-only offset table
3. Parallel strip processing possible since UF is the only shared state
4. zebengberg's approach may use different optimization -- consult their algorithm

## Correctness Audit
| Edge Case | Status | Notes |
|---|---|---|
| Primes at strip boundary (`b == b_end - 1`) | PASS | Half-open strip bounds are consistent in sieve + BFS (`b >= b_start && b < b_end`) |
| `k` larger than strip height | PASS | Verified with `strip_height=1` stress runs against whole-bitmap BFS |
| First strip (`b=0`) boundary handling | PASS | Inert primes are injected only in strip `b_start=0`, as expected |
| Last strip boundary handling | PASS | Final strip uses `b_end = min(b_start + H, max_b + 1)` and is fully processed |
| Origin component tracking through UF compression | PASS | Origin stores element ID; UF `find()` resolves current root for size/max_norm queries |
| Norm overflow handling | PASS (hardened) | UF norm assignment now uses `u128` intermediates before cast |
| D4 image deduplication | PASS | Unique-image expansion matches octant BFS reference behavior |
| `active_boundary` retain/extend across multiple strips | PASS | Retain and bottom-zone logic correctly preserves cross-strip reachability windows |
