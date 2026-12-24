# Where should we look next?

At a jump limit of √40 the tile calculation could test an annulus we named. Choosing it was up to us. The first question was whether the machines had already given us a hint.

<!-- quote -->

<!-- quote -->

## One week later, in another session

We omit the intervening probes. [The May ledger](../../../reference/archive/campaign-ledgers/k40-w524288-fine-and-855000001-audit-20260516.md) records the distinction between an earlier candidate and the run below. The inner radius has come down to 855,000,001. The width is 262,144.

<!-- quote -->

<!-- quote -->

## What would you check before taking that last step?

First ask which total the number 512 describes. The collector ingested 2,689,814,835 tile reports. A separate checker sampled 512. The sample alone cannot certify a negative. Nor did the earlier timing heuristic predict this particular radius.

Read [§6.1.2](../../../paper/editions/06-results-performance.md) for the search, then try the **separate December measurement** from the repository root.

```sh
python3 -B paper/evidence/tested-source/verify.py --case k40/k40-moat --records-only
```

The December measurement repeats those same radii. This command checks the saved records without running the search. The barrier gives an upper bound. To determine the exact reach, see the independent checks of [a walk and a curve](../../../verification/).
