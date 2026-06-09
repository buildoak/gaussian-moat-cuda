# LB Static-Reach Production Report - 2026-06-09

## Status

```text
proof_status=DIAGNOSTIC_NON_CLAIM
accepted_status=LB_STATIC_REACH_CAMPAIGN_ACCEPTANCE_PASS
```

The Wave 7 RTX 4090 acceptance gate passed at commit `2562f2a`.

Accepted local artifact:

```text
tiles-maxxing/cuda-campaign-v2-sqrt-36/artifacts/remote-40159968/lb-static-reach-artifacts/lb-static-reach-2562f2a-2048-20260609T004020Z
```

Checker output:

```text
tiles-maxxing/cuda-campaign-v2-sqrt-36/artifacts/remote-40159968/lb-static-reach-artifacts/lb-static-reach-2562f2a-2048-20260609T004020Z/checker.json
```

The earlier aborted remote attempt is also preserved locally:

```text
tiles-maxxing/cuda-campaign-v2-sqrt-36/artifacts/remote-40159968/lb-static-reach-artifacts/lb-static-reach-ed1af88-2048-20260609T003307Z
```

## Commits

- `2562f2a` - stop static-reach campaign after failed case.
- `ed1af88` - align goal Vast reuse rule.
- `105b19b` - refresh production goal Vast instance.
- `022e2e8` - dedup root incoming links by epoch.
- `99ba4a6` - avoid hashed live root rebuild.
- `d02572f` - fuse static reach live frontier counting.
- `7e2970e` - test static reach compaction cadence invariance.

## Local Gates

Passed before the accepted remote run:

```text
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

Focused artifact checker self-test also passed:

```text
LB static-reach campaign checker self-test PASS
```

## Remote Gate

Vast instance:

```text
instance_id=40159968
gpu=RTX 4090
driver=590.48.01
nvcc=12.4
host_ram=515.6 GB reported
price=$0.5244/h
```

The full remote artifact tree was pulled before teardown. The instance was then destroyed, and `vastai show instances --raw` returned:

```text
[]
```

## Accepted Rows

### Sentinel Exact Comparator

```text
case=phase0_r60000000_w8192_split4096_full_static
status=CUDA_STATIC_REACH_EQUIVALENCE_PASS
equivalent=true
verdict_equal=true
handoff_equal=true
retirement_reobserve_violations=0
retirement_pending_edge_violations=0
total_ms=640939
peak_rss_bytes=68908048384
```

### Same-Radius Stitched-Only

```text
case=phase0_r60000000_w8192_split4096_stitched_only
status=CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS
comparator_enabled=false
full_static_enabled=false
retirement_reobserve_violations=0
retirement_pending_edge_violations=0
total_ms=295741
peak_rss_bytes=8067874816
```

### Production-Width Stitched-Only

```text
case=phase0_r60000000_w32768_split8192_stitched_only
status=CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS
comparator_enabled=false
full_static_enabled=false
retirement_reobserve_violations=0
retirement_pending_edge_violations=0
total_ms=1191594
peak_rss_bytes=9217245184
max_live_frontier_atoms=40397757
max_root_incoming_links=1153369
max_dsu_nodes=40397757
frontier_compactions=272
```

Production segment timing:

```text
segment0_ms=306425
segment1_ms=298437
segment2_ms=300722
segment3_ms=284123
```

## Delta

The prior 2048-cadence production attempt timed out at 3600 seconds. Its partial row had:

```text
segment0_ms=343558
segment1_ms=642336
resident4_elapsed_ms=962755
resident5=incomplete_before_timeout
```

The accepted row completed all four production segments in `1191.6s`. The key runtime change is that later residents no longer explode; segment 1 dropped from `642.3s` partial to `298.4s`, and segments 2/3 stayed near `300s`.

Peak RSS for stitched-only production is now `9.22 GB`. Exact comparator RSS remains dominated by full/static comparator materialization at `68.91 GB`; this is acceptance evidence, not the production memory target.

## Remaining Bottlenecks

Production-width stitched-only timing is still CPU/static-reach dominated:

```text
materialization_ms=983466
cuda_dispatch_ms=200079
frontier_compaction_ms=60722
retirement_shadow_checks_ms=280732
atom_insertion_index_ms=92159
```

Next optimization targets:

- resident/static-reach materialization and retirement checks;
- scratch/vector reuse around resident folds;
- adaptive compaction cadence after more telemetry;
- row-local incoming lookup and port-atom accounting churn.

Do not spend on R80/R200M until the next local runtime slice is evaluated, unless the goal changes.

## R=200M / R=1B Feasibility

For fixed production width, work should scale roughly with radius because tile count scales with circumference. Using the accepted R=60M production row as a coarse baseline:

```text
R=200M scale ~= 3.33x
estimated_time ~= 66 min for one 32768-wide stitched-only telemetry row
estimated_peak_rss ~= 25-35 GB
```

R=200M looks feasible on a 4090 host with at least 128 GB RAM, but it is too expensive to run before the next local optimization slice.

```text
R=1B scale ~= 16.67x
estimated_time ~= 5.5 h for one 32768-wide stitched-only telemetry row
estimated_peak_rss ~= 120-170 GB
```

R=1B is not a good next 4090 target with current logic. It likely needs either a high-RAM host and a long run budget or further endgame reductions in resident materialization, retirement checks, and frontier state.

