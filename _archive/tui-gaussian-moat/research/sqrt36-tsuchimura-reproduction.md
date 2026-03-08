---
date: 2026-02-27
engine: coordinator
status: partial
---

# sqrt(36) Tsuchimura Reproduction Report

## Summary

Faithful Rust port of zebengberg's SegmentedMoat C++ class, running the Tsuchimura
segmented strip algorithm for Gaussian moat determination. All cross-validation
gates pass with exact matches. sqrt(36) run is in progress.

## Cross-Validation Results

All results match the known values exactly:

| k (step size) | Expected | Actual | Status |
|---|---|---|---|
| 2.0 | 92 | 92 | MATCH |
| 3.0 | 380 | 380 | MATCH |
| 3.5 | 31,221 | 31,221 | MATCH |
| 4.0 | 347,638 | 347,638 | MATCH |
| 4.3 | 2,386,129 | 2,386,129 | MATCH (zebengberg known) |
| 4.472 (sqrt(20)) | - | 273,791,623 | TRAPPED, 105s |

## sqrt(36) Run (k=5.99)

### Configuration
- step_size = 5.99 (just below sqrt(36) = 6.0)
- block_size = 10^9 (default)
- jump_size = 5.991 (with 0.001 tolerance)
- nearest_neighbors: 72 offset vectors (same-parity, within k)

### Live Progress (updated during run)

Status: **IN PROGRESS** -- component 0 is still propagating.

| Time (min) | Strips | Component Size | Farthest Real Part | Rate (primes/strip) |
|---|---|---|---|---|
| 10 | 6 | 285M | 100,012 | 52M |
| 24 | 25 | 1.26B | 217,278 | 50M |
| 42 | 109 | 5.34B | 462,743 | 48M |
| 59 | 265 | 12.58B | 724,329 | 46M |
| 80 | 357 | 16.76B | 841,253 | 45M |
| 90 | 405 | 18.91B | 896,208 | 45M |
| 100 | 452 | 21.01B | 946,920 | 45M |

Memory usage: ~2.1 GB (constant), CPU: 100% single-core.

### Interpretation

The origin component at k=5.99 is extremely large (21+ billion primes at 100 min)
and still growing linearly. The growth rate is stable at ~45M primes per strip,
~13 seconds per strip. The computation will likely run for several more hours.

The Tsuchimura paper (2005) reported finding the moat at sqrt(36) using many CPU-hours.
Our single-threaded Rust implementation is competitive but the computation at k=5.99
is genuinely enormous. The process PID is 89989 and will continue running until
termination or manual interruption.

## Algorithm Details

### Strip Geometry
- Trapezoidal strips: dx * dy = block_size, dy = x + dx
- First strip: dx=31622, dy=31622 (square, since x=0)
- Later strips: dx shrinks as x grows (maintaining block_size product)
- Overlap: ceil(jump_size - 1) = 5 lattice points

### Memory Usage
- ~1.3 GB peak (sieve array for current strip + boundary data)
- O(sqrt(N)) boundary storage, as designed

### Performance
- ~13 seconds per strip (sieve + DFS)
- Sieve dominates: crossOffMultiples iterating over all sieving primes
- DFS is fast once sieve is complete

## Files

- `src/compute/block_sieve.rs` -- BlockSieve port (Gaussian prime sieve for rectangular regions)
- `src/compute/segmented_moat.rs` -- SegmentedMoat port (core algorithm)
- `research/tsuchimura-port-spec.md` -- C++ algorithm specification
- `research/tsuchimura-port-audit.md` -- Correctness audit

## Test Suite

86 tests pass, 0 failures, 5 ignored (long-running). All existing tests preserved.
New tests: 5 segmented moat tests + 6 block sieve tests.
