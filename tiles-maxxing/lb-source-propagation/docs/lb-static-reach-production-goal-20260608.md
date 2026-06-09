# LB Static-Reach Production Goal - 2026-06-08

## Invocation

Use this file as the grounding artifact for the goal loop:

```text
/goal /Users/otonashi/thinking/building/gaussian-moat-cuda/tiles-maxxing/lb-source-propagation/docs/lb-static-reach-production-goal-20260608.md
```

## Objective

Cook LB static-reach / resumable-band logic end to end into a production-grade detector-continuation path, with local implementation waves and live RTX 4090 verification.

This is detector evidence only. All outputs must remain:

```text
proof_status=DIAGNOSTIC_NON_CLAIM
```

## Starting Point

Repository:

```text
/Users/otonashi/thinking/building/gaussian-moat-cuda
```

Branch:

```text
goal/lb-resumable-band-code-alignment
```

Baseline commits:

```text
8523479 lb: reduce static reach incoming memory
8c6c3be lb: compact static reach incoming metadata
5d471b3 lb: carry static reach frontier in compact form
bd1789f lb: make compact separator single-owner
```

Current evidence:

- Clean stitched-only row passed:
  - `CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS`
  - peak RSS: `6.34 GB`
  - total wall: `562s`
  - static-reach fold/materialization bucket: `510s`
- Exact comparator row passed:
  - `CUDA_STATIC_REACH_EQUIVALENCE_PASS`
  - `equivalent=true`
  - `handoff_equal=true`
  - peak RSS: `68.89 GB`
- Caveat: `lb-static-reach-39740056-20260606T143120Z` is evidence, not a final acceptance campaign bundle. Its `status.txt` remained `RUNNING`, one scripted production-width row was incomplete, and the clean stitched-only row was manual.

Pre-provisioned Vast instance, created by explicit user instruction before the goal loop:

```text
offer_id=37375968
instance_id=40159968
label=gaussian-moat-cuda-lb-production-goal
gpu=RTX 4090
gpu_ram=24564 MiB
host_ram_reported_mb=515608
driver=590.48.01
cuda_max_good=13.1
nvcc=12.4
price_total_per_hour=0.5244444444444444
location=Japan, JP
ssh=root@ssh4.vast.ai -p 39968
image=pytorch/pytorch:2.5.1-cuda12.4-cudnn9-devel
provisioned_after_local_commit=022e2e8
accepted_remote_commit=2562f2a
accepted_artifact=tiles-maxxing/cuda-campaign-v2-sqrt-36/artifacts/remote-40159968/lb-static-reach-artifacts/lb-static-reach-2562f2a-2048-20260609T004020Z
destroyed_after_artifact_pull=true
```

If this instance is still active when the goal starts, reuse it and do not rent a second instance. Treat it as pre-paid readiness capacity: remote setup and light smoke checks are allowed, but production remote gates still wait for the local Waves 0-6 gates unless a coordinator explicitly records a reason to run earlier.

## Hard Non-Goals

- No `MOAT_PROOF_PASS`.
- No `SOURCE_DEAD_CERT_PASS`.
- No source/origin proof claims.
- No K34/Tsuchimura claim work.
- No K>36 campaign work.
- No CUDA kernel rewrite unless split telemetry proves CUDA dispatch is the bottleneck.
- No publishing or pushing.
- No committing large remote artifacts.

## Worker Policy

- Before each invariant-changing implementation wave, dispatch `gpt-5.5` xhigh planning/audit workers.
- Execute implementation waves with `gpt-5.5` high workers.
- Give each execution worker one bounded write scope.
- Do not let parallel workers edit the same invariant-heavy file.
- Coordinator owns synthesis, local gates, commits, Vast rental, artifact pull, instance destruction, and final acceptance.

## Correctness Invariants

- Handoff equality is mandatory for equivalence. Verdict equality alone is not enough.
- `geo_O(N-1) == geo_I(N)` under the same grid, TileOp oracle, support envelope, schedule digest, port identity, and boundary policy.
- Only the first global band seeds `INNER_REACHED`.
- Only the final global band seeds `OUTER_REACHED`.
- Interior bands import reach only from handoff.
- Compact separator represents exactly carry atoms, component partition, reach flags, and spanning latch semantics.
- Final carry uses stored incoming norms and exact port/coordinate overshoot predicates.
- Retirement is legal only when no pending seam, unresolved bridge, possible reobserve, or future support adjacency remains.
- Checkpoint/resume follows explicitly referenced blob path/hash/schema/bytes/context and never scans for "latest".
- Overflow counters, interior seed counters, retirement reobserve violations, and retirement pending-edge violations must stay zero.

## Implementation Waves

### Wave 0 - Baseline And Acceptance Harness

Use one `gpt-5.5` high execution worker plus one audit worker.

Build a local LB artifact checker that rejects:

- missing final `status.txt`;
- missing `summary.json` or `summary.md`;
- missing case files;
- manual rows not listed in `cases.jsonl`;
- proof-status drift;
- comparator-disabled equivalence claims;
- verdict equality without handoff equality;
- nonzero overflow, interior seed, or retirement violations;
- ambiguous RSS scope;
- stale or missing branch/commit/command metadata.

Gate:

- checker accepts synthetic complete campaigns;
- checker rejects partial, manual-only, malformed, and failed campaigns;
- current incomplete artifact bundle is explicitly classified as non-acceptance for the right reasons.

### Wave 1 - Split Static-Reach Fold Telemetry

Use one `gpt-5.5` high execution worker plus one read-only audit worker.

Add sub-timers/counters inside compact streaming fold:

- incoming validation/view;
- TileOp decode/index;
- atom insertion/index;
- union operations;
- frontier compaction;
- retirement/shadow checks;
- compact output construction;
- final materialization/handoff hash separately;
- CUDA dispatch separately.

Expose `frontier_compaction_interval_rows` in the CUDA app/config.

Gate:

- focused build passes;
- focused CTest passes;
- CUDA app syntax-only passes locally;
- synthetic telemetry validator passes/rejects correctly;
- `git diff --check` passes.

### Wave 2 - Compact-Native Handoff

Use one `gpt-5.5` high execution worker.

Add compact-direct detector handoff serialization/hash path. Do not materialize `StaticReachSeparator` unless compatibility comparator explicitly needs it.

Gate:

- compact hash equals current public hash on fixtures;
- detector handoff tests pass;
- compact/public exact handoff equality holds locally;
- no public schema migration unless explicitly justified and tested.

### Wave 3 - Atomic Checkpoint / Resume Contract

Use one `gpt-5.5` high execution worker plus one audit worker.

Implement checkpoint metadata that references a single handoff blob by path/hash/schema/byte length/context digest.

Reject missing, stale, wrong hash, wrong schema, wrong K, wrong radius, wrong schedule, or wrong context.

Gate:

- interrupted/resumed local run equals uninterrupted final handoff hash;
- verdict, seed counters, overflow counters, and retirement counters match.

### Wave 4 - Runtime Optimization Of Static-Reach Fold

Use sequential `gpt-5.5` high execution workers with auditors between slices.

First target low-risk runtime:

- compaction cadence sweep;
- adaptive compaction;
- scratch reuse;
- sparse/dirty compaction where safe.

Then target hot structures:

- reduce `std::map` / `std::set` churn in row/face hot paths;
- reduce `unordered_map<AtomId,index>` pressure;
- reuse row-local vectors and scratch buffers;
- avoid repeated norm/index rebuilds;
- consider dense/flat 32-bit DSU indices where bounded.

Gate for every slice:

- 5/10/20 stitched bands equal one big band;
- randomized stitched partitions equal one big band;
- duplicate boundary reach propagation passes;
- final carry exact incoming predicate passes;
- incoming spanning latch passes;
- pending seam/reobserve hostile tests pass;
- zero retirement violations;
- identical compact/public handoff hash on local fixtures.

### Wave 5 - Fold Fusion / Resident Streaming

Use one `gpt-5.5` high execution worker plus one audit worker.

Remove resident `coords` and `tileops` as a long-lived fold boundary where possible. Stream CUDA TileOps into static reach by row/chunk.

Gate:

- final compact handoff equals current resident path;
- resident allocations drop;
- no overflow, interior seed, or retirement violations.

### Wave 6 - Remote Campaign Hardening

Use one `gpt-5.5` high execution worker.

Harden remote script and summary generation so final acceptance bundles are closed and unambiguous:

- final `status.txt`;
- required `summary.json` and `summary.md`;
- `cases.jsonl` includes all acceptance rows;
- every case has argv/stdout/stderr/time/exit files;
- deployed commit and branch recorded;
- `nvidia-smi` and Vast metadata captured;
- one-command artifact checker run after pull.

Gate:

- synthetic complete campaign passes;
- partial/manual-only/malformed/failed campaign fails;
- no manual side row can count as acceptance evidence.

### Wave 7 - Live RTX 4090 Gate

Rent only after Waves 0-6 local gates pass and current-session user authorization gives a budget cap.

Provision:

- RTX 4090;
- CUDA >= 12.1;
- preferably >=128 GB host RAM;
- price <= authorized cap;
- owner/label metadata `gaussian-moat-cuda` if supported.

Run in `tmux` or equivalent durable remote session.

Rows:

1. Sentinel exact comparator:
   - `R=60000000..60008192`
   - `microband_width=4096`
   - `resident_width=4096`
   - full static handoff enabled
   - require `CUDA_STATIC_REACH_EQUIVALENCE_PASS`, `equivalent=true`, `handoff_equal=true`

2. Stitched-only small row:
   - same radius row
   - comparator disabled
   - full static disabled
   - require `CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS`

3. Production stitched-only row:
   - `R=60000000..60032768`
   - `microband_width=8192`
   - `resident_width=4096`
   - require complete final campaign artifact and RSS/runtime telemetry

4. If time/budget remains:
   - `R=80000000..80032768`
   - stitched-only production telemetry

Skip:

- sub-4096 diagnostics unless debugging;
- wide full-static comparator rows on first rental;
- R=200M until production-width R60/R80 runtime is acceptable.

Always:

- pull all artifacts locally;
- run artifact checker;
- destroy instance;
- verify `vastai show instances` is empty.

### Wave 8 - Optional Scale Probe

Only after Wave 7 passes and budget is explicitly re-approved.

Run R=200M stitched-only telemetry.

This is telemetry, not equivalence proof.

Gate:

- complete telemetry artifact;
- peak RSS and runtime consistent with production target;
- zero overflow, interior seed, and retirement violations.

## Local Gates

Run before any paid Vast work:

```bash
cmake --build /tmp/gm-lb-phase1 --target \
  tileop_static_reach_tests \
  tileop_port_stream_tests \
  detector_band_handoff_tests \
  tileop_static_reach_equivalence \
  source_tileop_port_stream_runner \
  source_tileop_port_runner -j

ctest --test-dir /tmp/gm-lb-phase1 \
  -R 'tileop_static_reach|tileop_port_stream|detector_band_handoff|tileop_static_reach_equivalence_smoke' \
  --output-on-failure

bash -n tiles-maxxing/cuda-campaign-v2-sqrt-36/scripts/remote_cuda_static_reach_equivalence_campaign.sh

c++ -std=c++20 -DK_SQ=36 \
  -Itiles-maxxing/cuda-campaign-v2-sqrt-36/include \
  -Itiles-maxxing/cpp-campaign-v2/include \
  -Itiles-maxxing/lb-source-propagation/include \
  -fsyntax-only \
  tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/cuda_static_reach_equivalence.cpp

git diff --check
```

Report honestly that full CUDA build is not available on the Mac mini unless CUDA/nvcc is installed.

## Vast / Remote Rules

- Instance `40159968` was destroyed after artifact pull/check; do not assume it is live.
- Do not rent another instance before checking `vastai show instances`.
- Do not start production remote gates before local Waves 0-6 pass, unless the coordinator records a reason and the run remains within the user's explicit budget.
- Use one instance at a time.
- Prefer >=128 GB host RAM.
- Price cap defaults to the user's explicit cap for the run.
- Stop on first hard mismatch or budget breach.
- Pull artifacts before destroying.
- Destroy after artifacts are pulled and checked.
- Verify no instances remain.

## Final Acceptance

The goal is complete only when:

- code is committed;
- all local gates pass;
- remote 4090 sentinel exact comparator passes;
- remote stitched-only production telemetry rows complete as proper campaign artifacts;
- artifact checker passes;
- all Vast instances are destroyed;
- final report includes commits, artifact paths, memory delta, runtime delta, remaining bottlenecks, and R=200M/R=1B feasibility;
- all claims remain `DIAGNOSTIC_NON_CLAIM`.
```
