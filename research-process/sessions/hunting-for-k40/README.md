# Where should we look next?

At a jump limit of √40 the tile calculation could test an annulus we named. Choosing it was up to us. The first question was whether the machines had already given us a hint.

**Author · 2026-05-09 · full message**

> alright; shall we maybe do more semi-sparse probes for sqrt(40) moat? lower thatn  980,000,000 MOAT? Some insights from telemetry on where to search?

**Assistant · 2026-05-09 · excerpt**

> Telemetry insight: current full-ingest rows do **not** give a strong “moat nearby” classifier. Runtime and active tile count mostly scale with radius. The only useful heuristic is from archived early-exit spans: `930M`, `960M`, `970M`, `975M` were late/near-full spans, so the fragile zone seems to begin in the high 900M neighborhood.

## One week later, in another session

We omit the intervening probes. [The May ledger](../../../reference/archive/campaign-ledgers/k40-w524288-fine-and-855000001-audit-20260516.md) records the distinction between an earlier candidate and the run below. The inner radius has come down to 855,000,001. The width is 262,144.

**Assistant · 2026-05-16 · excerpt**

> **Main result**
> `W262144 / R_inner=855000001 / R_outer=855262145`
>
> - verdict: `MOAT`
> - `bz_rc=0`
> - `run_rc=0`
> - full ingest: `2,689,814,835 / 2,689,814,835`
> - overflow: `0`
> - emitted overflow: `0`
> - tile samples: `512`
> - tile sample check: `PASS`
> - postflight: `TILE_SAMPLE_AUDIT_PASS`

**Author · 2026-05-16 · excerpt**

> brilliant
>
> 1) make sure to document it all
>
> 2) I want finer probes for hunting for most below 850M - plan it - show me the plan

## What would you check before taking that last step?

First ask which total the number 512 describes. The collector ingested 2,689,814,835 tile reports. A separate checker sampled 512. The sample alone cannot certify a negative. Nor did the earlier timing heuristic predict this particular radius.

Read [§6.1.2](../../../paper/editions/06-results-performance.md) for the search, then try the **separate December measurement** from the repository root.

```sh
python3 -B paper/evidence/tested-source/verify.py --case k40/k40-moat --records-only
```

The December measurement repeats those same radii. This command checks the saved records without running the search. The barrier gives an upper bound. To determine the exact reach, see the independent checks of [a walk and a curve](../../../verification/).

[Verbatim text in JSON](dialogue.json) · [Editorial notes](notes.md) · [More episodes](../../README.md)
