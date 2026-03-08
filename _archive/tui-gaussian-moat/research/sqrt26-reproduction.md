# sqrt(26) Reproduction

## Summary
- Result: `sqrt(26)` moat behavior is reproduced in octant mode.
- Confirmation bound: `norm_bound = 2*10^10`.
- Boundary behavior:
  - `k = 5.0990` (`k^2 = 25.9998`) is trapped.
  - `k = 5.0991` (`k^2 = 26.0008`) escapes (hits norm boundary).
- Trapped component below `sqrt(26)`: `273,791,624` reachable octant primes, `max_norm = 17,870,092,549`.

## Methodology
- Prime generation:
  - Rational primes by segmented sieve.
  - Gaussian primes generated into `OctantBitmap` canonical coordinates `(a,b)` with `a >= b >= 0`.
- Connectivity solver:
  - `CpuBfs::flood_fill_octant` using Euclidean step cutoff `dx^2 + dy^2 <= k^2`.
  - Neighbor expansion applies all unique D4 images of each canonical prime and canonicalizes neighbors back into octant space.
  - Start node is `1+i` (`(1,1)`, norm `2`).
- Trapped criterion:
  - `trapped = max_norm_reached < 0.9 * norm_bound`.
- Runtime mode:
  - CPU release build with Rayon-parallel sieve.

## Sieve Scale Context

| Norm Bound | Rational Primes | Gaussian Primes (octant) | Sieve Time | Generate Time | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| `10^6` | 78,498 | 39,282 | ~1ms | ~20ms | ~21ms |
| `10^7` | 664,579 | 332,407 | ~4ms | ~195ms | ~200ms |
| `10^8` | 5,761,455 | 2,881,124 | ~24ms | ~1.82s | ~1.85s |
| `10^9` | 50,847,534 | 25,425,200 | ~273ms | ~18.2s | ~18.5s |
| `10^10` | 455,052,511 | 227,528,084 | ~3.6s | ~267s | ~271s |
| `2*10^10` | ~870,000,000 | 441,108,479 | ~7s | ~530s | ~537s |

## BFS Results (Octant)

### Trapped Components (Confirmed Moats)

| k | k^2 | Norm Bound | Reachable (octant) | Max Norm | Levels | BFS Time |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2.0 | 4 | `10^4` | 92 | from tests | - | instant |
| 3.0 | 9 | `10^5` | 380 | from tests | - | instant |
| 3.5 | 12.25 | `2*10^6` | 31,221 | ~1,049,297 | 536 | 13ms |
| 4.0 | 16 | `10^8` | 347,638 | 18,598,609 | 2,822 | 200ms |
| 4.3 | 18.49 | `10^10` | 2,386,129 | 115,548,637 | 5,342 | 1.9s |
| 4.4721 | 19.999 | `10^10` | 2,386,129 | 115,548,637 | 5,342 | 1.9s |
| 5.09 | 25.908 | `2*10^10` | 273,791,624 | 17,870,092,549 | 58,909 | 274s |
| 5.099 | 25.999 | `2*10^10` | 273,791,624 | 17,870,092,549 | 58,909 | 277s |

### Not Trapped at `2*10^10`

| k | k^2 | Norm Bound | Reachable (octant) | Notes |
| --- | ---: | ---: | ---: | --- |
| 5.1 | 26.01 | `2*10^10` | 430,749,525 | hits boundary |
| 5.2 | 27.04 | `2*10^10` | 430,749,525 | same component |
| 5.99 | 35.88 | `2*10^10` | 439,825,517 | hits boundary, near-total |

## Phase Transition Analysis

### Transition 1: `sqrt(20) = 4.472135955...`
- At `norm_bound = 10^10`:
  - `k = 4.47213` remains trapped at `2,386,129` reachable.
  - `k = 4.47215` escapes to a much larger boundary-reaching component (`199,348,954` reachable).
- Interpretation: first large connectivity jump starts at `sqrt(20)`.

### Transition 2: `sqrt(26) = 5.0990195136...`
- At `norm_bound = 2*10^10`:
  - `k = 5.0990` remains trapped (`273,791,624`, `max_norm = 17,870,092,549`).
  - `k = 5.0991` escapes (`430,749,525`, boundary reached).
- Interpretation: `sqrt(26)` is the next critical threshold, consistent with historical moat claims.

## Binary Search Boundary Results

| Boundary | k (below) | Trapped | Reachable | k (above) | Trapped | Reachable | Norm Bound |
| --- | ---: | --- | ---: | ---: | --- | ---: | ---: |
| `sqrt(20)` | 4.47213 | yes | 2,386,129 | 4.47215 | no | 199,348,954 | `10^10` |
| `sqrt(26)` | 5.0990 | yes | 273,791,624 | 5.0991 | no | 430,749,525 | `2*10^10` |

Machine-readable trace: `research/moat-binary-search.json`.

## Zebengberg Cross-Validation

| k | Our octant count | Zebengberg reference | Match |
| --- | ---: | ---: | --- |
| 2.0 | 92 | 92 | EXACT |
| 3.0 | 380 | 380 | EXACT |
| 3.5 | 31,221 | 31,221 | EXACT |
| 4.0 | 347,638 | 347,638 | EXACT |
| 4.3 | 2,386,129 | 2,386,129 | EXACT |

## Conclusion
`sqrt(26)` moat reproduction is successful at `norm_bound = 2*10^10` using octant BFS with D4 symmetry. The trapped/escape split between `k=5.0990` and `k=5.0991` is clean and numerically stable in the measured runs.
