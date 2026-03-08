# Gaussian Prime Moat Explorer — Optimization Log

**Date:** 2026-02-28
**Engine:** R. Jenkins coordinator + GSD workers (Codex 5.3 xhigh, Claude Opus)
**Baseline:** Segmented BFS with StripSieve, validated sqrt(26) at norm 2×10¹⁰

---

## Summary

Single-session optimization sprint. Took the Gaussian prime moat explorer from multi-hour runs to **6 minutes** for sqrt(26) validation at norm 2×10¹⁰ (20 billion). All optimizations validated against known reference values.

### Final sqrt(26) Result

| Case | k | Status | Origin Size | Max Norm | Wall Clock |
|------|---|--------|-------------|----------|------------|
| Trapped | 5.0990 | **TRAPPED** ✓ | 273,791,623 | 17,870,092,549 | **365s (6.1 min)** |
| Escaped | 5.0991 | **ESCAPED** ✓ | 430,749,524 | 19,999,999,913 | **442s (7.4 min)** |

Confirms sqrt(26) = 5.0990195... boundary between trapped and escaped components.

---

## Optimization Timeline

### Round 1: DonutSieve (wheel factorization)
- **What:** 32/100 coprime Z[i] residue classes, compressed bitmap
- **Result:** No throughput gain alone (compress/expand overhead)
- **Value:** Foundation for Round 2

### Round 2: DonutBlockSieve (fused wheel + Eratosthenes)
- **What:** Eratosthenes crossing-off in compressed donut space
- **Result:** **112x sieve speedup** at norm 1e7 (157ms → 1.4ms)
- **Impact:** Sieve was only ~3% of end-to-end at large norms, so limited total impact

### Round 3: Hoshen-Kopelman raster-scan BFS
- **What:** Replaced BFS queue with single-pass raster scan labeling
- **Result:** **0x speedup** — the queue was never the bottleneck
- **Value:** Cleaner code, proved D4 expansion is the real cost

### Round 4: Quick-win trio
Three targeted optimizations applied to BFS inner loop:

1. **Parity filter:** Gaussian primes with norm > 2 have a+b odd. Half the neighbor offsets eliminated. ~1.85x.
2. **Stack d4_images:** Replaced Vec allocation with `[(i64,i64); 8]` stack array. ~1.3x.
3. **HashMap → 2D array:** Replaced `HashMap<(u64,u64), usize>` with flat `Vec<u32>` grid. O(1) lookups. **~5x.**

**Combined: 9x within-strip BFS speedup.**

### Round 5: Five parallel optimizations (mixed results)

| Optimization | Speedup | Verdict |
|---|---|---|
| Octant-local neighbor table | 1.22x | Moderate — D4 isn't the only inner loop cost |
| Afforest component skipping | 1.27x | Strip-local detection limits skip rate to 74% |
| Rayon parallel edge discovery | 1.31x | Only edge scan parallelized |
| Row-aligned memory layout | 1.08x | Marginal cache improvement |
| Early termination | 60-74% strip savings (when trapped) | ~5% for sqrt(26) |

### Round 6: Cross-strip boundary fix (THE BREAKTHROUGH)
- **What:** The cross-strip boundary matching was O(B × Z × 64) — pairwise D4 images with f64 distance. Used NONE of the quick-win optimizations. Replaced with grid-based spatial lookup using precomputed offsets.
- **Result:** **6.5x speedup on the full sqrt(26) run** (39.5 min → 6.1 min)
- **Lesson:** Always profile end-to-end. The within-strip code was 9x faster but cross-strip was untouched.

---

## Scaling Data

### Validation Ladder (k=5.099, DonutBlockSieve + quick-win trio + boundary fix)

| Norm | Time | Primes | Origin Size | Trapped? |
|------|------|--------|-------------|----------|
| 1e6 | 0.009s | 39,263 | 39,244 | no |
| 1e7 | 0.105s | 332,406 | 331,779 | no |
| 1e8 | 2.73s | 2,881,124 | 2,858,044 | no |
| 1e9 | 24.05s | 25,425,200 | 24,683,359 | no |
| 2e10 | 365s | 439,786,476 | 273,791,623 | **yes** |

### Scaling Exponent
- 1e8 → 1e9: exponent 0.94 (sublinear after boundary fix)
- 1e9 → 2e10: exponent ~0.95

---

## Architecture

```
optimized/
├── src/compute/
│   ├── donut_block_sieve.rs    — 112x sieve (production)
│   ├── donut_sieve.rs          — wheel-only sieve (superseded)
│   ├── segmented_sieve.rs      — StripSieve baseline
│   ├── rational_sieve.rs       — 1D Eratosthenes
│   ├── gaussian_gen.rs         — Cornacchia + Tonelli-Shanks
│   ├── bitmap.rs               — OctantBitmap with D4
│   ├── union_find.rs           — path-halving + union-by-rank
│   ├── early_term_bfs.rs       — production BFS with early termination ★
│   ├── hk_segmented.rs         — HK baseline
│   ├── hk_octant.rs            — HK + octant-local neighbors
│   ├── bfs_segmented.rs        — original queue-based BFS
│   ├── afforest_bfs.rs         — Afforest two-pass
│   ├── parallel_bfs.rs         — Rayon parallel edges
│   ├── aligned_bfs.rs          — row-aligned memory
│   └── octant_neighbors.rs     — precomputed neighbor table
├── examples/
│   ├── sqrt26_full.rs          — production sqrt(26) runner
│   ├── validation_ladder.rs    — correctness + scaling ladder
│   └── *_bench.rs              — various benchmarks
├── tests/
│   └── *_validation.rs         — bit-for-bit correctness tests
├── benches/
│   └── *.rs                    — Criterion benchmarks
└── results/
    └── sqrt26_validation_2026-02-28.txt
```

**Production path:** DonutBlockSieve → early_term_bfs.rs (includes HK + quick-win trio + boundary fix + early termination)

---

## Audit Findings (2026-02-28)

### High Priority
- 7 BFS implementations should consolidate to 2 (production + oracle)
- Cross-parity origin edge case (theoretical, not triggered at current params)
- Buffer reuse: per-strip Vec allocations should use clear() + reuse

### Future Optimizations for sqrt(36)
- **Bitmap shift-AND bulk ops:** 10-50x theoretical, requires rectangular layout. 5-7 days.
- **Global Afforest:** Per-strip detection limits skip rate. Global pass could reach 97%.
- **Concurrent union-find:** Enables true Rayon parallelism.
- **Projected sqrt(36) feasibility:** With bitmap shift-AND + Afforest global, estimated days not months.

---

## Key Lessons

1. **Profile end-to-end, not just hot functions.** The 9x within-strip gain was masked by untouched cross-strip code.
2. **Data structure choice dominates.** HashMap → flat array was 5x. The "right algorithm" (HK) with the wrong data structure (HashMap) was 0x.
3. **Algorithmic cleverness has limits.** Afforest, octant-local, and Rayon each gave ~1.3x. The simple fixes (parity filter, stack allocation, flat array) gave 9x combined.
4. **Validate incrementally.** The validation ladder (1e6 → 1e7 → 1e8 → 1e9) caught issues fast without wasting hours.
