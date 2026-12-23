# What happens on the other side?

Our search put an upper bound on how far a walk starting at zero could get. It left open a question about what lay beyond. This is the December exchange that brought the question back into the manuscript.

<!-- quote -->

<!-- quote -->

In the omitted part of that reply the assistant brought up an earlier computation. A walk had been found just beyond the reach of zero. A separate enumeration of its component, with reflection across the axis, gave **215,967,229** primes. The following exchange concerns what to do with that result.

<!-- quote -->

<!-- quote -->

## Why count the axis?

Try adding the two reflected populations. There are 107,983,662 primes in the half we enumerated and 95 on the axis. Those 95 belong to both halves. Subtract them once and the answer is 215,967,229.

That arithmetic assumes the census has done its job. A second calculation checks the boundary for a possible escape. It establishes separation under the stated checks and tells us nothing by itself about the population. The startling feature of the [drawing and calculation in §6.6](../../../paper/editions/06-results-performance.md) is how far *inside* the circle of the last reachable prime the island extends.

From the root, run `python3 -B paper/evidence/supplement/verify.py --walks` to check the walk and compare the recorded diagram inputs. Then [follow the boundary check and census separately](../../../verification/island/).
