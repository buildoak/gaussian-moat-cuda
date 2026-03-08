# Gaussian Moat Reproduction Report (sqrt(26) confirmed, sqrt(36) pending)

## Executive Summary
- `sqrt(26)` reproduction: confirmed in octant mode at `norm_bound = 2*10^10`.
- `sqrt(36)` reproduction: not confirmed; current runs show boundary-reaching behavior up to `k=5.99`.
- Critical transitions were observed at:
  - `sqrt(20)`: trapped small component -> giant component.
  - `sqrt(26)`: giant trapped component -> boundary-reaching component.
- Practical conclusion: reproducing `sqrt(36)` requires segmented traversal and norm bounds far above `2*10^10`.

## Methodology
- Representation: `OctantBitmap` with D4 symmetry canonicalization (`a >= b >= 0`).
- Prime pipeline:
  - Segmented rational sieve (`rayon` parallelized).
  - Gaussian prime generation (split/inert handling with Cornacchia path).
- Connectivity:
  - `CpuBfs::flood_fill_octant` from `(1,1)`.
  - Offsets satisfy `dx^2 + dy^2 <= k^2`.
  - Expansion over all unique D4 images; recanonicalize into octant state.
- Trap detection:
  - `trapped = (max_norm_reached < 0.9 * norm_bound)`.

## Hardware and Software
- Hardware: Apple M4 Pro.
- OS: macOS 15.4.1.
- Rust: `1.93.1` (`rustc 1.93.1 (01f6ddf75 2026-02-11)`).
- Build mode: `cargo --release`.
- Sieve parallelism: Rayon.

## Results

### Sieve and Generation Scale

| Norm Bound | Rational Primes | Gaussian Primes (octant) | Sieve Time | Generate Time | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| `10^6` | 78,498 | 39,282 | ~1ms | ~20ms | ~21ms |
| `10^7` | 664,579 | 332,407 | ~4ms | ~195ms | ~200ms |
| `10^8` | 5,761,455 | 2,881,124 | ~24ms | ~1.82s | ~1.85s |
| `10^9` | 50,847,534 | 25,425,200 | ~273ms | ~18.2s | ~18.5s |
| `10^10` | 455,052,511 | 227,528,084 | ~3.6s | ~267s | ~271s |
| `2*10^10` | ~870,000,000 | 441,108,479 | ~7s | ~530s | ~537s |

### BFS Moat Results (Octant)

| k | k^2 | Norm Bound | Reachable (octant) | Max Norm | Levels | BFS Time | Trapped |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 2.0 | 4 | `10^4` | 92 | test-verified | - | instant | yes |
| 3.0 | 9 | `10^5` | 380 | test-verified | - | instant | yes |
| 3.5 | 12.25 | `2*10^6` | 31,221 | ~1,049,297 | 536 | 13ms | yes |
| 4.0 | 16 | `10^8` | 347,638 | 18,598,609 | 2,822 | 200ms | yes |
| 4.3 | 18.49 | `10^10` | 2,386,129 | 115,548,637 | 5,342 | 1.9s | yes |
| 4.4721 | 19.999 | `10^10` | 2,386,129 | 115,548,637 | 5,342 | 1.9s | yes |
| 5.09 | 25.908 | `2*10^10` | 273,791,624 | 17,870,092,549 | 58,909 | 274s | yes |
| 5.099 | 25.999 | `2*10^10` | 273,791,624 | 17,870,092,549 | 58,909 | 277s | yes |
| 5.1 | 26.01 | `2*10^10` | 430,749,525 | 19,999,999,913 | - | - | no |
| 5.2 | 27.04 | `2*10^10` | 430,749,525 | 19,999,999,913 | - | - | no |
| 5.99 | 35.88 | `2*10^10` | 439,825,517 | 19,999,999,913 | - | - | no |

## Phase Transition Analysis

### Around `sqrt(20)`
- Exact threshold: `4.472135955...`
- At `10^10`, transition interval:
  - `k=4.47213`: trapped, `2,386,129` reachable.
  - `k=4.47215`: not trapped, `199,348,954` reachable.
- Interpretation: connectivity jumps into a giant component at `sqrt(20)`.

### Around `sqrt(26)`
- Exact threshold: `5.0990195136...`
- At `2*10^10`, transition interval:
  - `k=5.0990`: trapped, `273,791,624` reachable.
  - `k=5.0991`: not trapped, `430,749,525` reachable.
- Interpretation: this reproduces the expected `sqrt(26)` moat boundary.

## Zebengberg Cross-Validation

| k | Our octant count | Reference | Match |
| --- | ---: | ---: | --- |
| 2.0 | 92 | 92 | exact |
| 3.0 | 380 | 380 | exact |
| 3.5 | 31,221 | 31,221 | exact |
| 4.0 | 347,638 | 347,638 | exact |
| 4.3 | 2,386,129 | 2,386,129 | exact |

This validation anchors the implementation at the same known checkpoints used in prior analyses.

## Comparison with Prior Work
- Our `sqrt(26)` boundary behavior aligns with classical Gaussian moat findings: below `sqrt(26)` a finite connected component persists; above it a much larger component appears.
- Tsuchimura (2005) estimate of roughly `5000x` additional compute for `sqrt(36)` is consistent with our observed scaling wall at `2*10^10`.
- Current outcomes do not contradict prior `sqrt(36)` moat claims; they indicate insufficient search depth with whole-bitmap memory layout.

## What Is Needed for `sqrt(36)` and `sqrt(38)`
- Algorithmic changes:
  - segmented/strip prime generation,
  - segmented BFS/frontier propagation,
  - checkpointed frontier/state for long jobs.
- Memory target:
  - move from `O(N)` bitmap residency toward `O(sqrt(N))` working sets.
- Scale estimates (inference from observed runtime + Tsuchimura factor):
  - `sqrt(36)`: likely requires norm around `~10^14`.
  - `sqrt(38)`: likely above `10^15` class regime, potentially requiring distributed execution.

## Recommendations
1. Implement segmented octant storage and strip-wise BFS before any further threshold claims above `sqrt(26)`.
2. Add resumable job orchestration with persistent frontier checkpoints and deterministic batch IDs.
3. Keep gate tests split between small deterministic CI gates (`k=2`, `k=3`) and ignored long-run reproduction gates (`k=3.5`, `k=4`, `sqrt(26)`, `sqrt(36)` placeholder).
4. Use machine-readable boundary traces (`research/moat-binary-search.json`) as the source of truth for docs.

## Final Status
- `sqrt(26)`: reproduced.
- `sqrt(36)`: not reproduced at current scale; segmented architecture required.
