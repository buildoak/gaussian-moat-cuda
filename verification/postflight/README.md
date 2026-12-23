# What did the run establish?

From the repository root, [configure the verification build](../README.md#check-our-annular-walks) and compare these two small bundles.

```sh
cmake --build build/verify --target postflight_check tile_sample_check
build/verify/postflight_check verification/postflight/fixtures/span-proof-pass.json
build/verify/postflight_check verification/postflight/fixtures/moat-claim-proof-missing.json
```

Both commands exit successfully. Read the top-level `status` field. The first gives `SPAN_PROOF_PASS` because the supplied coordinates establish a crossing. The second gives `CLAIM_PROOF_MISSING` because the sample leaves other tiles unchecked. To save the JSON report, add `--report` followed by a fresh output path.

| Status | Interpretation |
|---|---|
| `RUN_CONTRACT_PASS` | The bundle is internally consistent. No sample audit or claim proof was accepted. |
| `TILE_SAMPLE_AUDIT_PASS` | The bundle records a passing comparison of sampled tiles with independent calculations. |
| `SPAN_PROOF_PASS` | The checker verified the inline crossing certificate. |
| `CLAIM_PROOF_MISSING` | The recorded checks passed, but the requested proof is missing. |
| `REJECT` | A run, artifact, boundary, overflow, sample or certificate check failed. Read `errors`. |

The output vocabulary also includes `MOAT_PROOF_PASS` for future use. The checker never awards it. For an independent upper bound see the [CPU annulus searches](../direct-annulus/README.md).

## What goes in the bundle?

The [bundle schema](../schemas/postflight-bundle.schema.json) describes the row and its supporting records. The row carries the claim identifier, $K$, both radii, width and region. A `SPANNING` row uses `ANY-SPAN`. A `MOAT` row uses `ANY-SHELL-MOAT` and must cover the entire run with no early exit.

The [checker](src/postflight_check.cpp) compares the row with the profile and any supplied standard output. It checks full-octant geometry, both boundary intervals, overflow counts, build identifiers, artifact metadata and the level of detail recorded. For a crossing it checks the supplied coordinates with [independent arithmetic](../include/independent_moat.hpp).

The row class is `accepted`, `profile`, `sweep` or `audit`. Telemetry levels are `none`, `profile`, `audit` and `full`. A production audit normally compares 512 deterministic samples across `geo_I`, `geo_O`, `axis`, `diagonal`, `high_pressure` and `deterministic_random`. The manifest gives the quotas, actual counts and any classes that ran out of tiles.

## Check files from a new run

With Python 3.10 or later, replace the example input paths with those of the same run. The [wrapper](postflight_orchestrate.py) invokes the independent tile checker on the supplied samples before building the bundle.

```sh
out=$(mktemp -d)
python3 -B verification/postflight/postflight_orchestrate.py \
  --tile-sample-check build/verify/tile_sample_check \
  --postflight-check build/verify/postflight_check \
  --profiles RUN/profiles/R80015782_span.profile.json \
  --sample-manifest RUN/samples/span.manifest.json \
  --samples RUN/samples/span.tiles.jsonl \
  --span-cert RUN/certs/span.span-cert.json \
  --out-dir "$out" \
  --fail-on-reject
```

Use `--log` for the run’s JSON output and `--bz-log` for a separate boundary check. Omit `--span-cert` for a negative run. Set `--claim-proof-required` to require the report to identify a missing proof. `--fail-on-reject` gives a nonzero exit on `REJECT`. A missing proof still requires checking the reported status.

The output directory contains one `*.postflight.bundle.json` and `*.postflight.report.json` per profile, plus `postflight-summary.json`. Unless given `--no-normalize`, the wrapper also uses [the normalizer](../stats/normalize_sweep_rows.py) to write `sweep_rows.normalized.jsonl`. Missing distributions stay null. The component census describes the live frontier only.
