---
date: 2026-03-03
engine: coordinator
status: complete
---

# Gaussian Moat Octant Band Processor -- Connectivity Optimization Results

## What Was Implemented

Two optimizations to `src/connectivity/octant_band.rs` and `src/connectivity/sorted_spatial.rs`:

### 1. D4 Associates Loop Removal (offset dedup)

**Before:** For each new prime `(a, b)`, generated 8 D4 associates, then for each associate checked all 112 full-plane offsets = 896 candidate neighbors. Each candidate was canonicalized, Morton-encoded, sort+deduped.

**After:** Iterate 112 full-plane offsets directly from `(a, b)`, canonicalize each, sort+dedup. The `unique_associates` function was deleted.

**Math proof:** Since the canonical function `C(x,y) = (max(|x|,|y|), min(|x|,|y|))` is D4-invariant (`C(g(z)) = C(z)` for any D4 transform `g`), and the offset table `T` is D4-invariant, the set `{C(g(p)+d) : g in D4, d in T}` equals `{C(p+d) : d in T}`. Verified brute-force for all first-octant points `0 <= b <= a <= 15` at k^2=36.

### 2. BTreeMap -> HashMap

Replaced `BTreeMap<u64, u32>` with `HashMap<u64, u32>` in `SortedSpatialIndex`. The access pattern (exact-key insert, exact-key lookup, periodic retain-based eviction) has no ordered traversal dependency, making HashMap strictly better: O(1) average vs O(log N) for both insert and lookup.

## Files Changed

| File | Lines Changed |
|------|--------------|
| `src/connectivity/octant_band.rs` | -37 / +18 (net -19 lines) |
| `src/connectivity/sorted_spatial.rs` | -7 / +7 |

## Test Results

**95/95 tests pass** (unchanged from baseline).

Tsuchimura exact matches verified:

| k^2 | Component Size | Farthest Distance | Status |
|-----|---------------|-------------------|--------|
| 2 | 14 | 11.705 | PASS |
| 4 | 92 | 45.310 | PASS |
| 8 | 380 | 93.472 | PASS |
| 10 | 31,221 | 1024.352 | PASS |

## Performance Comparison

| k^2 | Norm Bound | Before (s) | After (s) | Speedup | Throughput (M primes/s) |
|-----|-----------|-----------|----------|---------|------------------------|
| 2 | 2M | ~instant | 0.005 | -- | -- |
| 4 | 2M | ~instant | 0.004 | -- | -- |
| 8 | 2M | ~instant | 0.006 | -- | 0.1 |
| 10 | 2M | 0.111 | 0.034 | 3.3x | 1.2 |
| 16 | 40M | 2.131 | 0.540 | 3.9x | 1.1 |
| 20 | 200M | 28.0 | 7.269 | 3.9x | 0.8 |

**Lookups per prime:** reduced from 896 raw candidates (before dedup) to 112 raw candidates. After sort+dedup, the actual unique lookups per prime varies by position (~60-112 depending on diagonal/axis proximity).

## Correctness Audit (Codex 5.3 xhigh)

Verdict: **No correctness defects found.**

Key findings:
1. The mathematical proof is complete: D4 group closure + norm preservation + canonical D4-invariance jointly guarantee that the simplified offset loop covers every neighbor relationship.
2. First-octant input convention is enforced by both the prime stream (cornacchia returns ordered pairs) and the canonical function in process_prime.
3. Edge cases (diagonal primes, axis primes, negative coordinates after offset) are all handled by the abs+swap canonical function.
4. Morton encoding is injective (roundtrip-tested), so HashMap keying is safe.
5. No ordered traversal dependency in the spatial index, so HashMap is a drop-in replacement for BTreeMap.

Minor findings:
- A stale test comment still describes strict `< k^2` behavior, but octant code uses inclusive `<= k^2`.
- No direct unit test for compute_neighbor_keys equivalence to the old D4-associate implementation.

## sqrt(36) Time Estimate

At k^2=20 with norm bound 200M, throughput is 0.8M primes/sec processing 5.5M primes.

For k^2=36 with norm bound ~6.4B (80M distance), rough estimates:
- Primes to process: ~180M (extrapolated from prime density)
- Throughput at k^2=36: likely ~0.5-0.6M primes/sec (more offsets: 112 vs 60 for k^2=20, larger band)
- **Single probe: ~300-360 seconds (5-6 minutes)**
- **Full binary search (15 probes): ~75-90 minutes**

This is a significant improvement over the pre-optimization estimate of ~900s per probe (~225 minutes for binary search).

## Verdict

**Ready for sqrt(36) push.** The 3.9x speedup is solid and correctness-verified. Further optimizations are possible (HashSet-based dedup during offset iteration instead of sort+dedup, SIMD Morton encoding, batch processing) but the current throughput is sufficient for a sqrt(36) attempt in ~90 minutes.
