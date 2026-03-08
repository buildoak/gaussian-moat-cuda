# sqrt(36) Reproduction Attempt

## Summary
- Status: `sqrt(36)` moat is not reproduced with the current whole-bitmap octant pipeline.
- Current maximum verified scale: `norm_bound = 2*10^10`.
- At `k = 5.99` (`k^2 = 35.88`), BFS reaches `439,825,517` octant primes (about `99.7%` of octant primes at this bound) and still hits the boundary.
- Conclusion: no finite moat evidence for `k < 6` at this scale.

## Key Evidence at `2*10^10`

| k | k^2 | Reachable (octant) | Trapped | Notes |
| --- | ---: | ---: | --- | --- |
| 5.1 | 26.01 | 430,749,525 | no | boundary reached |
| 5.2 | 27.04 | 430,749,525 | no | same giant component |
| 5.99 | 35.88 | 439,825,517 | no | near-total occupancy, boundary reached |

Octant total at `2*10^10`: `441,108,479`.
Coverage at `k=5.99`: `439,825,517 / 441,108,479 = 99.709%`.

## Why `sqrt(36)` Is Out of Reach Here
- Literature context: Tsuchimura (2005) estimates roughly `5000x` more compute than the `sqrt(26)` search region.
- If `sqrt(26)` required up to `~2*10^10`, naive scaling suggests an effective target around `~10^14` for `sqrt(36)` exploration.
- Whole-bitmap limitation:
  - Practical ceiling is around `~5*10^10` for this implementation.
  - Memory for octant bitmap is already multi-GB scale near that ceiling (about `~3GB` class footprint).

## Required Next Architecture: Segmented / Strip BFS
A feasible `sqrt(36)` campaign requires a segmented approach:
- Process space in strips/sectors instead of one global bitmap.
- Keep only active frontier + local strip data in memory.
- Target memory complexity near `O(sqrt(N))` instead of `O(N)` bitmap occupancy.
- Persist frontier checkpoints to disk between strip passes.

## Working Estimate for Future Runs
- Estimated minimum norm target for meaningful `sqrt(36)` attempt: `~10^14`.
- Compute stack needed:
  - segmented Gaussian prime generation,
  - segmented connectivity traversal,
  - resumable batch orchestration,
  - cluster/distributed runtime or very long single-node runs.

## Conclusion
The current study reproduces `sqrt(26)` but does not reproduce `sqrt(36)`. Results at `2*10^10` strongly indicate that `sqrt(36)` requires a fundamentally different (segmented) algorithmic strategy and much larger norm bounds.
