# Moat Binary Search Summary

Data source: `research/moat-binary-search.json`.

## Purpose
Binary-search the critical step-size boundaries where BFS behavior flips between trapped and boundary-reaching components.

## Boundary 1: `sqrt(20)`
- Exact value: `sqrt(20) = 4.472135955...`
- Search bound: `norm_bound = 10^10`

| k | k^2 | Trapped | Reachable | Max Norm |
| --- | ---: | --- | ---: | ---: |
| 4.47213 | 19.999 | yes | 2,386,129 | 115,548,637 |
| 4.47215 | 20.000 | no | 199,348,954 | 9,999,999,781 |

Result: transition is resolved in the expected narrow interval around `sqrt(20)`.

## Boundary 2: `sqrt(26)`
- Exact value: `sqrt(26) = 5.0990195136...`
- Search bound: `norm_bound = 2*10^10`

| k | k^2 | Trapped | Reachable | Max Norm |
| --- | ---: | --- | ---: | ---: |
| 5.0990 | 25.9998 | yes | 273,791,624 | 17,870,092,549 |
| 5.0991 | 26.0008 | no | 430,749,525 | 19,999,999,913 |

Result: `sqrt(26)` boundary is reproduced by a clean trapped/escape split.

## Interpretation
- `sqrt(20)` marks entry into the first giant component.
- `sqrt(26)` marks transition from that giant but still trapped component to a boundary-reaching component at current scale.
- These transitions are consistent with prior Gaussian moat literature and octant benchmark counts.
