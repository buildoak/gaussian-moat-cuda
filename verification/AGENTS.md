# Choose the claim first

Use the repository root for these commands. Read [the verification guide](README.md) for inputs, costs and expected results. Keep checkers independent of the search implementations. Read their files without importing or linking their sieve, grid, tile or composition code.

## John Tinsman’s endpoint

For R40 start with **both** the [walk](compare-paths/README.md) and the [enclosing curve](compare-curves/README.md). The walk reaches `(825296609, 125815370)` from the origin component. The curve supplies the matching upper bound. The separate `far40` walk starts in an annulus. Its endpoint cannot answer this question.

Start offline with Python 3.10 or later.

```sh
python3 -B verification/compare-paths/check_receipts.py
python3 -B verification/compare-curves/check.py --receipt-only
python3 -B verification/compare-curves/pairs.py
```

Expect six matching endpoints, six matching upper records and eight blocked jumps. Say **saved receipts** in the report. These commands read no original certificates.

For a replay, use the [original inputs](README.md#original-inputs). Follow the [walk instructions](compare-paths/README.md) for reachability from $1+i$ and the [curve instructions](compare-curves/README.md) for exclusion of escape and farther primes. Each has a build, small tests and a first case. Stop on a missing file, hash mismatch or failed test. A new deposit needs separate pins. Save fresh results outside the checkout.

Record the deposit, archives read, $K$, endpoint, norm and exit status for each program. Claim exact reach only when both replays agree on that case. For $K=40$ a walk replay must check all 62 pieces. Use `pairs.py` without arguments for the saved factors. Pass a trace only after a complete six-case curve replay. A $K=40$ trace contains six of the eight pairs.

## Other claims

* [Annular crossing](README.md#check-our-annular-walks) — check the supplied coordinates with `span_cert_check`. State both radii and the starting collar. A walk from zero needs its own evidence.
* [CPU upper bound](README.md#check-the-cpu-upper-bounds) — distinguish checking the recorded result, rejoining the pieces and repeating the full search. Joins rely on the recorded interiors. A partial search cannot exclude a crossing.
* [Measured run](../paper/evidence/AGENTS.md) — identify the build and row. State whether you checked a sample, a witness, an inventory or an entire region. Never infer a global negative from a sample.
