# What crosses a cut?

[History](README.md) · May and June 2026

Imagine the last two contacts left on a fence. Neither has seen the inner circle or the outer circle. Can we throw both away?

On the far side of the fence we may discover that the first contact leads to the start and the second leads to the finish. If we forgot that those two were connected on our side, we have lost the crossing.

Try [two contacts and two circles](../paper/evidence/interface/). The example allows arbitrary undirected graphs.

```sh
python3 -B paper/evidence/interface/check.py
```

Expect 64 possible beginnings, 64 continuations and 11 distinct patterns of answers. Even here a fixed-length message needs four bits. This counting argument allows graphs that the Gaussian primes may never produce.

## After one column

```sh
python3 -B paper/evidence/frontier/check.py
```

Look near the end for 1,175 entries and 714 classes, including **710 neutral** ones. The [first-column experiment](../paper/evidence/frontier/) uses the saved reports. At widths 15,782 and 15,790 the two lists agree, right down to the marks. The final answers differ. Moving the outer circle changed the primes that some entries refer to. We need to know the geometry that produced the list.

## After one band

The column argument in [§4](../paper/editions/04-correctness.md) concerns one fixed annulus. To divide a search into radial bands we have to specify what each band passes to the next. The historical implementation lives under `tiles-maxxing/lb-source-propagation/`.

* `25e3bf7` records restart progress. `038a5ad` adds `include/lb_source/detector_band_handoff.h`. The next calculation needs the surviving contacts, their partition into connected groups and the two reachability marks, together with the geometry and rules identifying those contacts. `6fbc8fb` ties the checkpoint to the saved handoff.
* `d7c1402` addresses where to put the marks. Cutting the ring in two gives no prime a new right to start or end the journey. The marks refer to the original collars. A crossing already found must survive even when that group leaves the frontier.
* `16092fe` records a comparison in `docs/lb-static-reach-production-report-20260609.md`. The June test started at radius 60 million, with jumps of at most six.

```sh
python3 -B paper/evidence/bands/check.py
```

Expect 6,125,167 tiles in one annulus and 6,359,560 in two bands. Both recorded a crossing and the same final digest. This [comparison](../paper/evidence/bands/) checks the saved digests and the accounting. Recomputing the digests from the connections requires the original handoffs or a new run.

## What if the start has to be reachable from zero?

An extra mark per component now has to trace back to a justified source. `39473e8` began the separate experiment. `0b45ff7` linked coordinate primes to ports. `7b86abb` repaired the treatment of incoming port identities. `370de09` and `ef4953c` give `process_band_live` and `LiveHandoffV1` in `include/lb_source/source_propagation.h`. Read [the handoff conditions](../methodology/source-propagation-band-stitching.md) before interpreting a result.

To see what the terminal checker at `8712965` was actually testing, read its positive fixture.

```sh
rev=$(python3 legacy/resolve.py 8712965) &&
git show "$rev:verification/fixtures/source_prop/terminal-proof-ledger-valid.json" |
python3 -B -c 'import json,sys
d = json.load(sys.stdin)
print(d["claim_status"], d["geometry"]["terminal_radius"], d["bz_schedule"]["accepted_for_claim"])'
```

Expect `SOURCE_TERMINAL_PROOF_LEDGER_DRAFT 20 False`. The word “valid” in the filename refers to a bounded test of the ledger. The checker is `verification/src/source_terminal_proof_ledger_check.cpp`.

The June K = 26 trial recorded at `871826a` had a different stopping rule. Chunk 045 reached radius 385,024 with source contacts still alive. The projected runtime exceeded the budget. The record in `docs/k26-remote-smoke-20260609.md` accepts that chunk as a diagnostic. It gives no terminal bound. For a census with a checked starting disk see [what we kept for counting](counting.md).

[Next · Make a result someone else can check](repetition.md)
