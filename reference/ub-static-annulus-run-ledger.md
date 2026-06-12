# UB Static-Annulus Run Ledger

Updated: 2026-06-12.

This is the decision table for Gaussian Moat UB/static-annulus paper
consolidation. The sortable source table is:

```text
reference/ub-static-annulus-run-ledger.tsv
```

The ledger is intentionally row/family based. Large exploratory sweeps remain
in their source `summary.tsv` files; the ledger records the boundary rows,
accepted rows, rejected rows, and scout families that matter for deciding paper
claims and next probes.

## Claim Semantics

Every row here is static-annulus detector evidence unless explicitly rejected:

- `ANY-SPAN`: some component connects `geo_I` to `geo_O` inside the tested
  static annulus.
- `ANY-SHELL-MOAT`: full-ingest detector saw no `geo_I` to `geo_O` component in
  the tested static annulus.
- `CLAIM_PROOF_MISSING`: no independent negative certificate exists for a
  `MOAT` row.

Do not read any row here as an origin-component proof, Tsuchimura-style global
upper bound, or source/origin certificate.

## Tier Legend

| Tier | Meaning |
|---|---|
| `main_discovery` | Scientifically central result, especially lower K36 moat island. May still need paper-grade rerun/certs. |
| `accepted_hardening` | Current compact-spine postflight row suitable for detector/audit citation. |
| `accepted_calibration` | Clean postflight calibration row, useful for sanity and tables. |
| `accepted_optional_confirm` | Clean postflight confirmation row. |
| `diagnostic` | Useful detector evidence with caveats, usually external BZ or missing current postflight/certs. |
| `diagnostic_family` | Collapsed family of many rows; source table holds full expansion. |
| `diagnostic_quarantine` | Useful, but blocked from accepted status by current canon, usually BZ override/no-override conflict. |
| `attached_candidate` | Historical row with tracked manifest or legacy evidence; needs current rerun. |
| `diagnostic_superseded` | Useful provenance replaced by stronger later run. |
| `scout_family` | Directional exploration. Timeout is not a verdict. |
| `rejected` / `rejected_family` | Known invalid, failed, BZ-rejected, or capacity-failed evidence. |

## What We Have

### K26

Located K26 evidence includes:

- fixed Tsuchimura endpoint bracket:
  `R_inner=1,015,639`, `W=22,682 SPANNING -> W=22,683 MOAT`;
- fixed `R_inner=950,000` exact transition:
  `W=65,643 SPANNING -> W=65,644 MOAT`;
- fixed `R_inner=1,000,000` unpinned bracket:
  `W=24,576 SPANNING -> W=28,672 MOAT`;
- radial hard-negative/audited MOAT rows;
- K26 rows inside the 25-row K26/K32/K34/K36 telemetry calibration set.

K26 rows are diagnostic. They generally rely on external BZ evidence and do not
have current compact postflight plus span-cert coverage.

### K32

Located K32 evidence includes:

- endpoint mini bracket:
  `W=49,152 SPANNING -> W=57,344 MOAT`;
- refined anchor bracket:
  `W=50,112 SPANNING -> W=50,176 MOAT`;
- Tsuchimura-style `W=100k` bracket:
  offset `0 SPANNING -> +128 MOAT`;
- wide-width `W=150k/200k/250k` brackets:
  offset `0 SPANNING -> +16 MOAT`;
- deep inward span and outward moat calibration rows.

K32 rows are diagnostic/audited detector evidence, not origin proof.

### K34

Located K34 evidence includes:

- four attached centered MOAT candidates:
  centers `30M`, `40M`, `50M`, `80M`;
- exact-bound ladder through wide widths, mostly `SPANNING`;
- key audited boundaries:
  - `W=200k`: `-128 SPANNING -> +128 MOAT`;
  - `W=300k`: `0 SPANNING -> +7680 MOAT`;
  - `W=400k`: `0 SPANNING -> +15360 MOAT`;
- radial-hunt superseded MOAT row.

K34 centered candidates have live manifests but no current 512-sample
postflight artifacts. The key audits are useful detector evidence and still need
span certs/postflight if promoted.

### K36

K36 has two different roles:

1. **Main discovery:** lower static K36 moat island around `72.739M`.
2. **Clean hardening surface:** current K36 `R_inner=80,000,000` postflight
   matrix.

Lower-island row family:

```text
72,739,496 SPANNING
72,739,560..72,740,648 MOAT
72,740,712 SPANNING
W = 32,768
```

The lower island is the strongest scientific result, but the bracketing
SPANNING rows need span certificates and a current postflight rerun before
submission-grade citation.

Clean K36 `80M` matrix:

```text
W=15,782 SPANNING -> SPAN_PROOF_PASS
W=15,790 MOAT -> TILE_SAMPLE_AUDIT_PASS
W=17,000/18,000/19,000/20,000/32,768 MOAT -> TILE_SAMPLE_AUDIT_PASS
```

These rows are the cleanest current detector/audit table, though their profile
commit identity is recorded as `unknown` in the available artifacts.

### K37-K39

K37/K38/K39 lower-island scout rows preserve the K36 lower-island pattern:

```text
per K: 4 MOAT rows and 3 SPANNING rows at W=32,768
```

They are diagnostic because non-square K rows use runtime BZ override with
external BZ evidence.

### K40

K40 evidence is extensive but currently tiered below K36:

- W32768 high bracket:
  `979,000,000 SPANNING -> 979,500,000 MOAT`;
- W49152 bracket:
  `937,500,000 SPANNING -> 940,625,000 MOAT`;
- W262144 long/audit rows:
  `860,000,000 SPANNING -> 870,000,000 MOAT`,
  plus `855,000,001 MOAT` audit;
- W524288 dense scout spans through large ranges; `840M` timeout was killed by
  a late `SPANNING`;
- W720896/W786432 pressure rows are scout-only.

The K40 W262144 audit rows have postflight `TILE_SAMPLE_AUDIT_PASS`, but the
normalized rows show `bz_clean=false` and `bz_override_used=true`. Under current
canon they are `diagnostic_quarantine` until BZ binding is resolved or rerun.

## Missing K Values

No explicit UB/static-annulus result bundles were located for:

```text
K27, K28, K29, K30, K31, K33, K35
```

## Current Rerun Queue

The tracked rerun manifests in `verification/manifests/` are:

```text
verification/manifests/k36-lower-span-73339843-w32768.json
verification/manifests/k36-lower-moat-73359375-w32768.json
verification/manifests/k34-centered-moat-c30000000-w16384.json
verification/manifests/k34-centered-moat-c40000000-w8192.json
verification/manifests/k34-centered-moat-c50000000-w4096.json
verification/manifests/k34-centered-moat-c80000000-w2048.json
```

All six are attached/provenance rows. None currently has the full live
512-sample profile/sample/postflight coverage required by the compact spine.

## Suggested Next UB Probes

Priority 1:

- Rerun the final K36 lower-island bracket rows:
  - `K=36, R=72,739,496, W=32,768` with span cert;
  - representative MOAT row(s) in `72,739,560..72,740,648`;
  - `K=36, R=72,740,712, W=32,768` with span cert.

Gate:

```text
BZ clean, no override, overflow 0, full ingest for MOAT, 512 sample audit,
SPAN_PROOF_PASS for bracketing SPANNING rows, postflight report/bundle.
```

Priority 2:

- Resolve K40 W262144 BZ status:
  - either rerun `R=855,000,001` or `R=870,000,000` without BZ override;
  - or formalize and bind external BZ logs into postflight.

Priority 3:

- Promote K34/K36 attached manifests only if needed for the paper:
  run the six `verification/manifests/*` rows through current audit/postflight.

Priority 4:

- Add span certs for any K26/K32/K34/K40 `SPANNING` boundary row promoted into
  the main paper table.

## Source Surfaces Checked

- `results/**/summary.tsv`
- `results/**/sampled-audits/summary.tsv`
- `results/**/README.md`
- `reference/cuda-band-results-ledger.md`
- `reference/current-verification-spine.md`
- `reference/attached-static-annulus-moats.md`
- `reference/archive/campaign-ledgers/*.md`
- `reference/archive/implemented-plans/*.md`
- `verification/manifests/*.json`
- `/local/home/thinking/local-workspace/data/local-workspace/research-assets/gaussian-moat-cuda/**`
- `/local/home/thinking/local-workspace/data/vast/**`

Full row expansion remains in the source `summary.tsv` and normalized JSONL
files. This ledger is the paper/probe decision layer.
