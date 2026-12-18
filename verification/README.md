# Gaussian Moat Verification

Here are four things I would try, in increasing order of patience.

1. [Cross a ring in five jumps](../paper/evidence/four/). Then try getting to the first prime from zero.
2. [Check a walk through 162,856 primes](direct-walk/) with the ordinary C++ checker. Every coordinate is in the repository.
3. [Check that one particular component is cut off](island/). Here the object you get to inspect is a drawing of its boundary.
4. [Visit every site of the annulus](direct-annulus/) or [start again at zero for K = 32](whole32/). Budget time for these two.

The [paper](../paper/) derives the tests. The [December experiments](../paper/evidence/release/) and [origin search](../paper/evidence/source32/) show how they were used. The [Lean files](../formal/) cover the mathematics. The rest of this page describes the checks on individual campaign runs.

You can also [count the primes the impala can get to](source32/CHECKER.md). For $K=34$ try these two cases before looking at a large disk. In the [first example](source32/turn/) we get from one prime to another in the same square via a neighbouring group with five ports. Count one of the local groups twice and the total is out by 249. The norms of a [different pair](source32/wrap/) lie on opposite sides of a power of two. Keep just the low 48 bits and the order is reversed.

## Checking an annulus

The checkers sometimes print “squared norm”. This means squared distance
from zero. At $(2,1)$ they print five, the Gaussian norm of §1.1.

`verification/` is the independent checker surface for current static-annulus
campaign evidence. It reads campaign artifacts, but it must not link against or
import campaign `Grid`, `TileOp`, sieve, compositor, CUDA kernels, or validator
implementations.

The active compact spine is exactly:

| Gate | Accepted evidence |
|---|---|
| Exact Profile | Profile/run metadata is internally coherent, BZ-clean, full-octant, and overflow-clean. |
| Independent Tile Sample | Deterministic emitted tile samples match independent regeneration. |
| SPANNING Cert | Accepted `SPANNING` rows carry an independently checkable coordinate certificate. |
| MOAT Hardening | Current `MOAT` rows are hardened detector/audit evidence only; `MOAT_PROOF_PASS` is reserved for a future negative certificate. |

C++ 5-tile goldens, campaign-run validators, exact bounded UF, and compositor or
MOAT replay remain useful regression/debug tools outside the compact spine.

## Build

```bash
cmake -S verification -B verification/build
cmake --build verification/build --parallel 2
ctest --test-dir verification/build --output-on-failure
```

## Tools

| Tool | Role |
|---|---|
| `bz_exact_check` | Both narrow boundary intervals in Appendix E, including nonsquare `K`. |
| `boundary_semantics_test` | Axis, diagonal, collar, clipping, and geo predicate assertions. |
| `tile_sample_check` | Independent production tile-sample checker. |
| `span_cert_check` | Independent Gaussian-prime coordinate path checker. |
| `source_dead_cert_check` | Independent draft checker for positive source path, negative-guard metadata, listed terminal inventory consistency, and explicit summary-only non-claim inventory contracts. |
| `source_dead_gap_check` | Independent non-claim checker for the K26 gap artifact: mixed coordinate/port target path provenance, terminal inventory summary, continuation artifact hash, chunked bridge-source binding, and repaired BZ schedule digest binding. |
| `postflight_check` | Compact bundle checker for profile coherence, sample audit, and SPANNING cert status. |
| `stats/normalize_sweep_rows.py` | Normalizes profiles and post-flight reports into sweep rows. |
| `stats/summarize_stats.py` | Quick shell summary for `stats_v2` profiles/rows. |
| `exact_global_uf` | Bounded oracle for small/medium annuli; not a campaign gate. |

`tile_sample_check` strengthens confidence in sampled production TileOps. It is
not a global proof of a negative `MOAT` row.

### Check the checker

The smallest case I managed to get wrong fits on a line.

~~~text
(1,1) → (1,2)       (0,3)
~~~

Take K = 1 and draw circles of radii 1 and 3. The three primes in this octant have norms 2, 5 and 9. You can get from the inner band to the outer one in a single jump. A version of the CPU reference program only considered off-axis norms congruent to 1 modulo 4. I had thrown away the first prime. It reported `MOAT`.

~~~sh
verification/build/exact_global_uf --k-sq 1 --r-inner 1 --r-outer 3 --expect SPANNING
verification/build/bz_exact_check --k-sq 1 --r-inner 1 --r-outer 3
~~~

The first command must find three primes, one edge and two components. The second must **fail** with exit code 1. The inner bad zone contains 2, 3 and 4, including the norm of $1+i$. That check used to begin eight below an unsigned upper bound of four. It examined no numbers at all. The two commands answer different questions.

The [regression tests](test_annulus_numbers.py) build 117 tiny graphs by trial division and depth-first search and scan 306 pairs of intervals directly. They include radii smaller than the jump limit for the graph. The boundary test requires $1\leq K\leq r^2$ and $r<R$. The native tools require positive 32-bit values of K, r and R, and the bad-zone candidates must fit in an unsigned 64-bit word. A second [test](test_tile_numbers.py) checks the geometry and the integer fields of sampled reports.

For a path, remove consecutive repetitions before checking. Every jump must have positive length. For a GPU run, also respect the [sieve's operating range](../paper/evidence/lost-crossing/). A CPU example close to zero is no test of the campaign kernels.

### Older source and composition fixtures

`source_prop_oracle` is the executable checker for source-propagation fixtures.
The companion `source-prop-fixture.schema.json` mirrors the fixture shape and
the `composed_band_count_guard` contract: fixtures that claim the 5-10
stitched-band acceptance gate must carry 5 to 10 bands. Smaller adversarial
fixtures may still use `composed_equals_big` without that guard when they are
testing a different failure mode.

## Status Semantics

Profile verdicts are detector output:

- `SPANNING` means `ANY-SPAN`.
- Full-ingest `MOAT` means `ANY-SHELL-MOAT`.

Post-flight statuses are separate:

- `REJECT`
- `RUN_CONTRACT_PASS`
- `TILE_SAMPLE_AUDIT_PASS`
- `SPAN_PROOF_PASS`
- `CLAIM_PROOF_MISSING`
- `SOURCE_DEAD_CERT_DRAFT_PASS` is emitted only by the source-dead draft checker in listed-inventory mode; it validates a positive Gaussian-prime source path to the endpoint, negative guard, non-placeholder metadata, and terminal inventory count/digest/max-norm/tie-set consistency. `SOURCE_DEAD_CERT_SUMMARY_ONLY_NON_CLAIM_PASS` still validates the positive Gaussian-prime source path and negative guard, but requires an explicit `terminal_source_inventory_accumulator` object whose mode is `summary_digest_only_non_claim` and whose own `claim_grade_inventory_accepted` flag is false. Neither status proves a full Tsuchimura-scale run or K26 BZ acceptance.
- `SOURCE_DEAD_GAP_NON_CLAIM_PASS` confirms the K26 diagnostic gap artifact is well formed and binds its mixed target path, terminal inventory summary, optional non-claim accumulator, continuation artifact hash, repaired BZ schedule digest, bridge-safety obligation, coordinate-path obligation, BZ schedule obligation, and terminal-inventory obligation. The checker output reports bridge safety as accepted non-claim evidence while keeping coordinate path, BZ schedule, and claim-grade inventory obligations blocked. It is not a claim-grade source/death certificate.

`MOAT_PROOF_PASS` is reserved for future work. Current negative `MOAT` rows can
pass profile coherence and sample audit, but remain detector/audit evidence
rather than independent global negative proof.

## Sample Policy

Telemetry levels are `none`, `profile`, `audit`, and `full`.

- Accepted/profile post-flight rows should use `audit` or `full`.
- Production sample audits normally use `512` deterministic stratified samples.
- Larger sample counts are stress/checker benchmarks and should be named as
  such.
- Sample manifests record `target_tile_samples`, `sample_count`, class counts,
  quotas, and population-exhaustion flags.

Sample classes are `geo_I`, `geo_O`, `axis`, `diagonal`, `high_pressure`, and
`deterministic_random`.

A tile can be on the axis and meet a collar. It is emitted once, with the name of the class that selected it. Population exhaustion counts every tile on the final list belonging to the class. When the radii are 101 and 11,319 and $K=34$, we see 45 of the 45 axis tiles. Only 43 have `axis` as their selection class. Two were already on the list. See the [rejection tests](test_coverage.py).

## Normalized Rows

Use the stats normalizer when profiles or post-flight reports need to be folded
into sweep tables:

```bash
python3 verification/stats/normalize_sweep_rows.py \
  --profiles /path/to/profile.json \
  --audits /path/to/postflight.report.json \
  --out sweep_rows.jsonl
```

Normalized rows preserve nullable telemetry instead of inventing data. They
include claim geometry, verdict mode, detector/proof/post-flight statuses,
telemetry level, build/device identifiers, tile counts, early-exit flags, BZ and
overflow summaries, analytical distributions, sample/snapshot paths, and timing
fields.

Known limits:

- Candidate-count and Gaussian-prime-count distributions may be null.
- Component census is currently live-frontier telemetry, not full historical
  component anatomy.
- Compositor/MOAT replay is forensic/debug only, not the official post-flight
  spine.
