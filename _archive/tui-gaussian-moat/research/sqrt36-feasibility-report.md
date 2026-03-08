# sqrt(36) Feasibility Report: First-Principles Analysis

**Date:** 2026-03-02
**Status:** Complete
**Method:** Paper analysis + measured benchmarks + extrapolation

## 1. Tsuchimura's Actual Numbers (from METR 2004-13)

| Item | Value |
|------|-------|
| Hardware | 19 machines x 2 Pentium III 1.4GHz (SMP) = 38 CPUs |
| Language | Java (HotSpot Server VM, J2SE 1.4.2) |
| Algorithm | Sequential subgraph construction (Section 3.2) |
| Prime gen rate | 25,000-100,000 primes/sec per CPU |
| Total throughput | ~3.8M primes/sec (38 CPUs combined) |
| sqrt(32) result | Exact: distance 2,823,054.5, 103.7B component, 80hr/1CPU |
| sqrt(32) band size | ~540,000 primes |
| sqrt(34) result | Upper bound: < 24,289,452 distance, 130hr/38CPUs |
| sqrt(36) result | Upper bound: < 80,015,782 distance, 26hr/38CPUs |
| sqrt(36) primes | ~356 billion (26h x 3.8M/s) |
| sqrt(36) growth | ~162K distance units from starting point |
| Parallelism | Embarrassingly parallel sieve across 37 worker machines |

Key insight from paper: "The computational cost of [prime generation] is prohibitively higher than [connectivity testing]." He used 37 machines for sieve, 1 for connectivity.

## 2. Our Measured Scaling Curve

All measurements on M4 Pro (10 P-cores, 24GB RAM), release mode, rayon parallelism.

### Full-range sieve (norm 0 to N):

| Norm Bound | Primes | Wall Time | Primes/sec |
|-----------|--------|-----------|------------|
| 1e8 | 2.9M | 1.2s | 2,365,000 |
| 1e9 | 25.4M | 13.1s | 1,939,000 |
| 1e10 | 227.5M | 179s | 1,269,000 |

### Short-burst sieve at high norms (1e8 norm span starting at N):

| Start Norm | Primes | Time | Primes/sec | sqrt(N) |
|-----------|--------|------|------------|---------|
| 1e9 | 2.4M | 1.6s | 1,490,000 | 33K |
| 1e10 | 2.2M | 3.0s | 728,000 | 100K |
| 1e11 | 2.0M | 3.0s | 668,000 | 316K |
| 1e12 | 1.8M | 2.8s | 650,000 | 1M |
| 1e13 | 1.7M | 2.8s | 598,000 | 3.2M |
| 1e14 | 1.6M | 3.0s | 518,000 | 10M |
| 1e15 | 1.4M | 3.9s | 369,000 | 31.6M |
| **6.4e15** | **1.4M** | **4.5s** | **304,000** | **80M** |

### Live from-origin run (with connectivity overhead):

| Elapsed | Norm | Distance | Rate |
|---------|------|----------|------|
| 7.2 hours | 6.7e11 | 819K | 492K primes/sec |

Rate model: `rate(N) ≈ 24.4M × N^(-0.126)` primes/sec.

## 3. The Sieve Bottleneck

**Root cause:** At norm 6.4e15, `sqrt(N) = 80M`. The base prime sieve produces 4.7M primes up to 80M. Each 262K-norm segment iterates through ALL 4.7M base primes to compute modular residues, even though 99%+ of them mark zero composites in that tiny segment. This is 4.7M modular divisions per segment -- pure overhead.

**Tsuchimura's advantage:** His 37 sieve workers each ran independently on separate CPUs. Even at 100K primes/sec per Java CPU, 37 of them produced 3.7M primes/sec combined. Our 10 rayon cores share cache and contend on the base-prime array (37MB > 16MB L2), yielding only 304K/sec.

**The fix:** Split base primes into small (p <= segment_size) and large (p > segment_size). For large primes, precompute which segments they hit instead of iterating per segment. This eliminates 99% of wasted modular divisions. Expected improvement: **5-10x sieve throughput**, bringing us to **1.5-3M primes/sec** at norm 6.4e15 -- matching Tsuchimura's cluster.

## 4. Extrapolation to sqrt(36)

### What the upper-bound probe requires:

- **Band initialization:** Primes in norm range [(80M-6)^2, (80M)^2], span ~960M norms → ~13.2M Gaussian primes → **43 seconds** at current rate
- **Band memory:** 13.2M primes × 8 associates × ~40 bytes = **4.2 GB** (fits in 24GB)
- **Growth phase:** Tsuchimura's computation grew ~162K distance units, consuming ~356B primes
- **Growth at our rate (304K/s):** 356B / 304K = **1.17M seconds = 13,500 hours**
- **Growth at optimized rate (1.5M/s):** 356B / 1.5M = **237K seconds = 66 hours**
- **Growth at optimized rate (3M/s):** 356B / 3M = **119K seconds = 33 hours**

### From-origin full sweep:

- Total primes to norm 6.4e15: ~88 trillion
- At current rate (degrading from 2.4M to 0.25M): ~4,300 days. **Infeasible.**
- At optimized rate: still ~400 days. **Infeasible.**

### From-origin to moat (if moat is at distance 3M like sqrt(32)):

- Primes to norm 9e12: ~150 billion
- At current rate: ~7 days (already 7.2 hours in, at distance 819K)
- Remaining: ~5-6 more days

## 5. Honest Timeline

### Without sieve optimization (current code):

| Scenario | Time | Feasible? |
|----------|------|-----------|
| From-origin to distance 3M | ~6 more days | Yes (running now) |
| From-origin to distance 10M | ~45 days | Painful but possible |
| Upper-bound probe at 80M | ~13,500 hours | No |
| From-origin to 80M | ~4,300 days | No |

### With sieve optimization (5-10x improvement):

| Scenario | Time | Feasible? |
|----------|------|-----------|
| From-origin to 3M | ~1-2 days | Yes |
| From-origin to 10M | ~5-10 days | Yes |
| Upper-bound at 80M | ~33-66 hours | Yes |
| Binary search (10 probes from 80M downward) | ~1-5 days | Yes |

## 6. The Actual Plan

### Phase 1: Continue from-origin run (already running)
- **ETA to distance 3M:** ~6 days from now
- **Purpose:** If moat is near sqrt(32)'s moat (2.8M), this finds it exactly
- **Cost:** Zero additional engineering -- just wait

### Phase 2: Optimize the sieve (1-2 days of engineering)
- **Task:** Implement large-prime bucket sieve
  - Split base primes at threshold `p = segment_size`
  - Small primes: iterate normally per segment
  - Large primes: precompute segment hits with bucket sort
- **Expected result:** 5-10x throughput improvement at high norms
- **Verification:** Re-run segment_cost_test at 6.4e15, should show >1.5M primes/sec

### Phase 3: Upper-bound probe at 80M (after Phase 2)
- **Task:** Run `upper_bound.probe_with_radius(80_015_782, 200_000)`
- **Expected:** Component grows ~162K distance, then dies
- **Time:** 33-66 hours
- **Result:** Confirms Tsuchimura's bound: moat exists before distance 80M

### Phase 4: Binary search for exact moat location
- **Strategy:** Probe from 80M downward (79M, 78M, ...) until component grows significantly
- **Each probe near moat:** Minutes (band gen + tiny growth)
- **Each probe far below moat:** Hours (long growth)
- **Total:** 1-5 days depending on moat location

### Total realistic timeline: **2-3 weeks**
- 1-2 days: sieve optimization
- 2-4 days: upper-bound confirmation
- 3-7 days: binary search for exact moat
- Or: from-origin run finds it in 6 days if moat is at ~3M

## 7. What Could Go Wrong

1. **Moat is at distance >> 10M:** From-origin run won't reach it in time. Need sieve optimization + upper-bound approach.
2. **Sieve optimization yields < 5x:** Need larger segments, SIMD, or wheel factorization to push further.
3. **Band HashMap at 80M exceeds memory:** 4.2 GB peak. Should fit in 24GB but leaves less room for other overhead.
4. **Connectivity overhead dominates at large band sizes:** 13M-entry HashMap with 10 offset checks per prime could slow connectivity to match sieve. Mitigation: spatial grid instead of HashMap.

## Summary

The blocker is the **segmented sieve throughput at high norms**. At norm 6.4e15, each segment wastes 99% of its time iterating base primes that mark nothing. Fix the sieve with a bucket/large-prime optimization, and sqrt(36) becomes a 2-4 day computation. Without the fix, only a from-origin run hoping the moat is near 3M distance is feasible.
