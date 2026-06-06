# LB Static-Reach Eviction Goal

Updated: 2026-06-03.

## Goal

Implement support-aware aggressive eviction for the LB/static-reach Layer 1
detector continuation path, cutting resident RAM while preserving exact
stitched-vs-big-band detector handoff equivalence.

The implementation target is the support-aware frontier quotient:

```text
Q_t =
  canonical partition over still-live frontier atoms/ports
  + reach flags per component
  + sticky SPANNING latch
```

Evict a DSU/root component only when it has no remaining way to affect future
work: no frontier atoms, no pending face seam, no unresolved bridge, no possible
same stable-id reobserve, no possible support adjacency to unseen work, and all
monotone detector labels/events have been folded into root summary.

## Mode

`resumable-band`.

This is Layer 1 detector continuation work. It remains
`DIAGNOSTIC_NON_CLAIM` and must not promote source/origin proof status.

## Impact Area

Expected owned surfaces:

- `tiles-maxxing/lb-source-propagation/include/lb_source/tileop_static_reach.h`
- `tiles-maxxing/lb-source-propagation/src/tileop_static_reach.cpp`
- `tiles-maxxing/lb-source-propagation/tests/test_tileop_static_reach.cpp`
- `tiles-maxxing/lb-source-propagation/include/lb_source/tileop_port_stream.h`
- `tiles-maxxing/lb-source-propagation/src/tileop_port_stream.cpp`
- `tiles-maxxing/lb-source-propagation/tests/test_tileop_port_stream.cpp`
- `tiles-maxxing/lb-source-propagation/include/lb_source/detector_band_handoff.h`
- `tiles-maxxing/lb-source-propagation/src/detector_band_handoff.cpp`
- `tiles-maxxing/lb-source-propagation/tests/test_detector_band_handoff.cpp`
- `tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/cuda_static_reach_equivalence.cpp`
- `tiles-maxxing/cuda-campaign-v2-sqrt-36/scripts/remote_cuda_static_reach_equivalence_campaign.sh`

Touch CUDA host telemetry only if needed. Do not rewrite CUDA kernels unless a
measured gate proves it is necessary.

## Non-Goals

- No source/origin proof promotion.
- No `MOAT_PROOF_PASS` or source-death certificate claim.
- No whole-band historical inventory as hot state.
- No broad campaign rewrite.
- No paid Vast execution before the pre-remote gates below pass, unless the
  user explicitly overrides that order in the current session.

## Implementation Phases

1. Add adversarial stitched-vs-big tests before enabling eviction:
   - 5 stitched bands equals one big band.
   - 10 stitched bands equals one big band.
   - 20 stitched bands equals one big band.
   - deterministic randomized 2..25 band partitions equal one big band.
   - retired spanning latch case.
   - neutral bridge later becoming relevant.
   - same stable-id port reobserve.
   - face seam split across resident stripes.
   - port overhang case.
2. Add support/frontier metadata with eviction disabled.
3. Add shadow eviction: mark roots as evictable but retain them; fail if a
   shadow-evicted root later receives an edge, bridge, seam, or reobserve.
4. Enable conservative root retirement and DSU compaction.
5. Tighten port support intervals after conservative retirement passes.
6. Wire CUDA host telemetry and 4090 remote gate.

## Local / Cheap Gate

The Mac mini cannot be treated as the meaningful CUDA acceptance environment,
but cheap correctness gates should run wherever the branch can build:

```bash
cmake -S tiles-maxxing/lb-source-propagation -B /tmp/gm-lb-evict -DK_SQ=36
cmake --build /tmp/gm-lb-evict --target tileop_static_reach_tests tileop_port_stream_tests detector_band_handoff_tests tileop_static_reach_equivalence -j
ctest --test-dir /tmp/gm-lb-evict -R 'tileop_static_reach|tileop_port_stream|detector_band_handoff|tileop_static_reach_equivalence_smoke' --output-on-failure
git diff --check
```

If the old full `check_phase1_local_gates.sh` is stale against this branch,
do not use it as the sole acceptance gate. Either patch the diff-scope guard or
run the focused gates above and report the limitation.

## Remote 4090 Gate

After the cheap/stitch/shadow gates pass, rent one Vast RTX 4090 only with
current-session authorization and a stated cap. Prefer 128 GB host RAM for RAM
telemetry; 64 GB host RAM is acceptable only for smoke tests.

Remote command shape:

```bash
tiles-maxxing/cuda-campaign-v2-sqrt-36/scripts/remote_cuda_static_reach_equivalence_campaign.sh \
  --repo /workspace/gaussian-moat-cuda \
  --out-dir /workspace/cuda-static-reach-eviction \
  --include-full-static-production \
  --static-reach-resident-width 4096 \
  --timeout-seconds 7200
```

Pass requires:

- `CUDA_STATIC_REACH_EQUIVALENCE_CAMPAIGN_PASS`
- every row reports `CUDA_STATIC_REACH_EQUIVALENCE_PASS`
- `handoff_equal=true` where the full-static comparator is enabled
- verdict equality, reach flag equality, and canonical handoff equality
- zero overflow
- zero interior seed ports
- `retirement_reobserve_violations=0`
- `retirement_pending_edge_violations=0`
- peak RSS below the current streaming baselines:
  - `R=60M`: below `39.3 GB`
  - `R=80M`: below `55.1 GB`

Target win: peak RSS no more than 75 percent of those baselines.

## Vast Policy

Recommended rental posture:

- one RTX 4090 instance
- on-demand, verified, rentable, not already rented
- CUDA >= 12.1
- host RAM >= 128 GB for acceptance telemetry
- max price target: `<= $0.85/h`
- hard stop if no acceptable 128 GB offer exists below the cap, unless the user
  explicitly accepts a 64 GB smoke instance or a higher price
- record owner as `gaussian-moat-cuda`
- run remote jobs under `tmux`
- pull artifacts before cleanup
- do not destroy the instance unless it is attributed to this workstream and
  cleanup was authorized

## Artifact Path

Local pulled remote artifacts should go under an ignored path:

```text
tiles-maxxing/cuda-campaign-v2-sqrt-36/artifacts/lb-static-reach-eviction-YYYYMMDD-HHMMSS/
```

Durable narrative/telemetry updates, if accepted, belong under `reference/`.

## Stop Rules

Stop and report immediately on:

- stitched-vs-big handoff mismatch
- verdict equality without handoff equality
- late edge into shadow-retired or retired state
- same stable-id reobserve after retirement
- unresolved face seam or bridge obligation
- nonzero overflow
- accidental source/origin proof-status creep
- Vast offer above cap
- remote artifact missing branch, commit, command, or proof-status metadata

## Report Shape

```text
Done:
Mode:
Changed:
Evidence:
Artifacts:
Vast:
Blocked:
Next:
```

## Goal Invocation Text

```text
/goal cook it end to end using /Users/otonashi/thinking/building/gaussian-moat-cuda/tiles-maxxing/lb-source-propagation/docs/lb-static-reach-eviction-goal-20260603.md as the grounding contract. Implement the support-aware LB/static-reach eviction goal through cheap stitched-vs-big gates, shadow eviction, conservative retirement, telemetry, and the authorized 4090 gate. Preserve resumable-band DIAGNOSTIC_NON_CLAIM semantics and stop on any gate mismatch or Vast cap violation.
```
