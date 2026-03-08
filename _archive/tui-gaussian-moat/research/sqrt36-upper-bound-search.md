# sqrt(36) Upper-Bound Search Results

**Date:** 2026-03-02
**Status:** IN PROGRESS -- from-origin run active
**Algorithm:** Tsuchimura v2 BFS, first-octant, streaming segmented sieve
**Hardware:** Mac Mini M4 Pro (10 P-cores, 24GB RAM)
**Step size:** k = 5.9999999, k^2 = 35.9999988

## Upper-Bound Variant Fix (Supersedes Previous Attempt)

### Previous Bug

The old implementation stored `upper_bound_inner_distance` and force-merged primes near the inner band edge ONE AT A TIME during `process_prime`. This was wrong because:
1. Band primes near the inner edge but not near each other weren't connected
2. Seeding happened inline instead of as batch initialization
3. It tested LOCAL connectivity, not origin-reachability

Result: all tests showed ESCAPED (component spanned every band), which was the bug, not the algorithm.

### The Fix

**`tsuchimura_bfs_v2.rs`:** Replaced buggy `new_upper_bound` + inline seeding with a proper `init_upper_bound(band_primes)` method:
1. Inserts ALL band primes into spatial grid with normal neighbor-finding (forming natural local components)
2. Force-merges ALL resulting components into ONE fictitious origin component
3. Sets origin tracking to the highest-norm prime

**`prime_stream_parallel.rs`:** Added `SegmentedPrimeStream::open_ended_from(start_norm)`.

**`tsuchimura_runner_v2.rs`:** When `--upper-bound-start` is provided:
1. Computes band [D-k, D] in distance space
2. Generates band primes, calls `bfs.init_upper_bound(band_primes)`
3. Streams open-ended from `upper_bound_start + 1`

### Key Algorithmic Insight

The correct upper-bound variant per Tsuchimura's paper assumes "everything up to distance D is connected" (one fictitious component). Then it checks: can this component grow beyond D? If the component's root falls out of the band, it stopped growing -- moat exists at or before D.

This works because: if a Gaussian moat exists at distance M < D, then no primes beyond M are reachable from the origin. The fictitious component at D will also die (the primes beyond D can't connect back past the moat). If M > D, the component WILL grow until it reaches M.

## Validation: sqrt(20) (k = 4.472136, known moat at 133,679)

### Test 1: From-Origin (Regression)

```
trapped = true
component_size = 273,791,623
farthest_point = 120510+57857i
farthest_distance = 133,679.065
primes_processed = 396,129,621
total_time = 297.5s (1.33M primes/sec)
```

Matches known reference values exactly.

### Test 2: Upper-Bound at D=140,000 (norm=19.6B)

```
Band: [139995.5, 140000.0], 26,510 band primes
trapped = true
component_size = 2,758,718
farthest_point = 108095+94132i
farthest_distance = 143,336.536
primes_processed = 19,976,798
total_time = 17.9s (1.12M primes/sec)
```

Component grew from 140K to 143.3K, then died. 17x faster than full from-origin run.

### Test 3: Upper-Bound at D=100,000 (norm=10B)

```
Band: [99995.5, 100000.0], 19,413 band primes
trapped = true
component_size = 74,321,746
farthest_point = 120510+57857i
farthest_distance = 133,679.065
primes_processed = 168,620,950
total_time = 143.4s (1.18M primes/sec)
```

**Critical validation:** Starting from D=100K, finds the EXACT SAME farthest point (120510+57857i) and distance (133,679.065) as the from-origin computation. This proves the implementation is correct.

## sqrt(36) Runs

### Note on Connectivity

Per feasibility analysis: p(k) = 10 octant offsets for k^2 in [35, 36). The lattice points at norm exactly 36 are (0,6), (6,0) -- excluded by strict inequality |z1-z2| < k. So k=5.9999999 has identical connectivity to k=sqrt(35).

### Upper-Bound at D=80M (norm=6.4e15)

Tsuchimura's known upper bound. **Infeasible.** At norm 6.4e15, sieve rate collapsed to ~2,575 primes/sec, covering only 9 distance units in 3.5 hours. The sqrt(6.4e15) ~ 80M base prime computation per sieve segment is the bottleneck.

### Upper-Bound at D=1M (norm=10^12)

**Too slow for binary search.** At norm 10^12, processing rate was ~305K primes/sec. After 82 seconds, farthest distance advanced only 685 units (8.3 distance/sec). Reaching a moat at D=10M would take ~66 hours.

### From-Origin, Open-Ended (RUNNING)

PID: 33088 on this machine. Log: `/tmp/sqrt36-from-origin.log`

#### Progress

| Time (s) | Primes | Norm | Distance | Rate (p/s) | Dist/s |
|----------|--------|------|----------|------------|--------|
| 32 | 49M | 2.0B | 44.7K | 1,508K | ~1,400 |
| 158 | 199M | 8.7B | 93.2K | 1,261K | ~590 |
| 463 | 495M | 22.6B | 150.3K | 1,070K | ~325 |
| 1,091 | 1,013M | 47.7B | 218.4K | 928K | ~200 |

#### Projected Times

| Target Distance | Target Norm | Est. Time | Notes |
|-----------------|-------------|-----------|-------|
| 500K | 2.5e11 | ~2 hours | |
| 1M | 1.0e12 | ~8-10 hours | |
| 3M | 9.0e12 | ~4-5 days | sqrt(32) moat at 2.8M |
| 5M | 2.5e13 | ~15 days | |
| 10M | 1.0e14 | ~50+ days | |
| 80M | 6.4e15 | Infeasible | Tsuchimura's upper bound |

#### Rate Degradation

Processing rate decreases as ~N^(-0.17) due to increasing prime density and sieve cost. Distance growth rate decreases faster as ~D^(-1.3) because more primes per unit distance.

## Strategy Assessment

### Binary Search: Not Viable at This Scale

The upper-bound variant works correctly but is only efficient when starting NEAR the moat. At sqrt(36) scale (estimated moat at 3-80M distance), the sieve is too expensive to quickly cover millions of distance units from any starting point.

### From-Origin: Only Path, But Slow

The from-origin approach works but at the current single-threaded rate, reaching the likely moat distance (3-10M+) requires days to weeks.

### Optimization Path (Priority Order)

1. **Parallelize sieve generation** -- 5-8x speedup from using all 10 P-cores. Currently single-threaded.
2. **Pipeline parallelism** -- generate next segment while BFS processes current. Hides sieve latency.
3. **Increase sieve segment size** -- better L1 cache utilization on M4 Pro (192KB L1).

With 10x combined speedup:
- Distance 3M: ~12 hours (instead of 4-5 days)
- Distance 10M: ~5 days (instead of 50+ days)

## Reference Values

| k^2 | k | Octant Offsets | Moat Distance | Source |
|-----|---|---------------|---------------|--------|
| 2 | 1.414 | 0 | ~15 | Our computation |
| 4 | 2.000 | 1 | ~60 | Our computation |
| 8 | 2.828 | 2 | ~119 | Our computation |
| 10 | 3.162 | 3 | ~1,356 | Our computation |
| 20 | 4.472 | 6 | 133,679 | Our computation (verified) |
| 26 | 5.099 | 7 | ~1,015,574 | Previous run |
| 32 | 5.657 | 8 | ~2,823,143 | Tsuchimura |
| 36 | 6.000 | 10 | ??? | In progress |

Tsuchimura's upper bound for k=6: 80,015,782 distance.
