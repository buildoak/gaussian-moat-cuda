#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: test_lb_static_reach_campaign_checker.sh CHECKER" >&2
  exit 2
fi

checker="$1"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
sentinel_case="phase0_r60000000_w8192_split4096_full_static"
small_stitched_case="phase0_r60000000_w8192_split4096_stitched_only"
production_stitched_case="phase0_r60000000_w32768_split8192_stitched_only"

write_complete_campaign() {
  local out="$1"
  mkdir -p "$out/cases"
  cat > "$out/status.txt" <<'TXT'
LB_STATIC_REACH_CAMPAIGN_ACCEPTED_DIAGNOSTIC_NON_CLAIM
TXT
  cat > "$out/environment.txt" <<'TXT'
timestamp_utc=2026-06-08T00:00:00Z
branch=goal/lb-resumable-band-code-alignment
commit=abc1234
command=remote_cuda_static_reach_equivalence_campaign.sh --production
proof_status=DIAGNOSTIC_NON_CLAIM
cuda_arch=89
TXT
  cat > "$out/deployed_source.txt" <<'TXT'
deployed_local_head=abc1234
deployed_local_branch=goal/lb-resumable-band-code-alignment
command=remote_cuda_static_reach_equivalence_campaign.sh --production
TXT
  cat > "$out/host_metadata.txt" <<'TXT'
timestamp_utc=2026-06-08T00:00:00Z
hostname=test-host
nvidia_smi_begin
GPU 0: NVIDIA GeForce RTX 4090
nvidia_smi_end
vast_metadata_begin
VAST_CONTAINERLABEL=test
vast_metadata_end
TXT
  cat > "$out/summary.md" <<'MD'
# LB Static-Reach Campaign

Proof status: `DIAGNOSTIC_NON_CLAIM`
MD
  mkdir -p "$out/logs"
  python3 - "$out" <<'PY'
import json
import pathlib
import sys

out = pathlib.Path(sys.argv[1])
cases = [
    {
        "label": "phase0_r60000000_w8192_split4096_full_static",
        "r_start": 60000000,
        "r_final": 60008192,
        "microband_width": 4096,
        "status": "CUDA_STATIC_REACH_EQUIVALENCE_PASS",
        "comparator_enabled": True,
        "full_static_enabled": True,
        "rss_scope": "whole_equivalence_process",
        "equivalent": True,
        "verdict_equal": True,
        "handoff_equal": True,
    },
    {
        "label": "phase0_r60000000_w8192_split4096_stitched_only",
        "r_start": 60000000,
        "r_final": 60008192,
        "microband_width": 4096,
        "status": "CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS",
        "comparator_enabled": False,
        "full_static_enabled": False,
        "rss_scope": "whole_stitched_only_process",
        "equivalent": False,
        "verdict_equal": False,
        "handoff_equal": False,
    },
    {
        "label": "phase0_r60000000_w32768_split8192_stitched_only",
        "r_start": 60000000,
        "r_final": 60032768,
        "microband_width": 8192,
        "status": "CUDA_STATIC_REACH_STITCHED_TELEMETRY_PASS",
        "comparator_enabled": False,
        "full_static_enabled": False,
        "rss_scope": "whole_stitched_only_process",
        "equivalent": False,
        "verdict_equal": False,
        "handoff_equal": False,
    },
]
summary = {
    "schema": "lb_static_reach_campaign_summary_v1",
    "proof_status": "DIAGNOSTIC_NON_CLAIM",
    "status": "LB_STATIC_REACH_CAMPAIGN_ACCEPTED_DIAGNOSTIC_NON_CLAIM",
    "case_labels": [case["label"] for case in cases],
}
(out / "summary.json").write_text(json.dumps(summary, separators=(",", ":")) + "\n")
log_lines = []
jsonl_lines = []
for index, case in enumerate(cases):
    label = case["label"]
    log_lines.append(
        f"[2026-06-08T00:00:0{index}Z] CASE {label} "
        f"proof_status=DIAGNOSTIC_NON_CLAIM r_start={case['r_start']} "
        f"r_final={case['r_final']} microband_width={case['microband_width']} "
        f"artifacts=cases/{label}.*"
    )
    log_lines.append(
        f"[2026-06-08T00:00:0{index}Z] END_CASE {label} exit=0 wall_seconds=1"
    )
    row = {
        "schema": "cuda_static_reach_equivalence_campaign_case_v2",
        "proof_status": "DIAGNOSTIC_NON_CLAIM",
        "label": label,
        "r_start": case["r_start"],
        "r_final": case["r_final"],
        "microband_width": case["microband_width"],
        "static_reach_resident_width": 4096,
        "exit_code": 0,
        "stdout": f"cases/{label}.stdout.json",
        "stderr": f"cases/{label}.stderr.log",
        "time": f"cases/{label}.time.txt",
        "argv": f"cases/{label}.argv.txt",
        "exit_code_file": f"cases/{label}.exit_code.txt",
    }
    jsonl_lines.append(json.dumps(row, separators=(",", ":")))
    (out / "cases" / f"{label}.argv.txt").write_text(
        "cuda_static_reach_equivalence "
        f"--r-start {case['r_start']} --r-final {case['r_final']} "
        f"--microband-width {case['microband_width']}\n"
    )
    (out / "cases" / f"{label}.stderr.log").write_text("")
    (out / "cases" / f"{label}.time.txt").write_text(
        "wall_seconds=1\npeak_rss_kb=1234\n"
    )
    (out / "cases" / f"{label}.exit_code.txt").write_text("0\n")
    payload = {
        "schema": "cuda_static_reach_equivalence_v1",
        "phase0_schema": "cuda_static_reach_equivalence_phase0_telemetry_v1",
        "runner_id": "cuda_static_reach_equivalence_v1",
        "proof_status": "DIAGNOSTIC_NON_CLAIM",
        "status": case["status"],
        "r_start": case["r_start"],
        "r_final": case["r_final"],
        "microband_width": case["microband_width"],
        "static_reach_resident_width": 4096,
        "comparator_enabled": case["comparator_enabled"],
        "full_static_enabled": case["full_static_enabled"],
        "rss_scope": case["rss_scope"],
        "rss_peak_semantics": "process_lifetime_ru_maxrss",
        "peak_rss_bytes": 123456,
        "frontier_compaction_interval_rows": 512,
        "static_reach_split_telemetry_ms": {
            "incoming_validation_view": 0,
            "tileop_decode_index": 0,
            "atom_insertion_index": 0,
            "union_operations": 0,
            "frontier_compaction": 0,
            "retirement_shadow_checks": 0,
            "compact_output_construction": 0,
        },
        "interior_inner_seed_ports": 0,
        "interior_outer_seed_ports": 0,
        "retirement_reobserve_violations": 0,
        "retirement_pending_edge_violations": 0,
        "overflow_counters": {
            "full_k1": 0,
            "stitched_k1": 0,
            "full_static_k1": 0,
        },
        "verdict_equal": case["verdict_equal"],
        "handoff_equal": case["handoff_equal"],
        "equivalent": case["equivalent"],
        "timings_ms": {
            "pre_handoff_total": 1,
            "total": 2,
            "cuda_dispatch": 0,
        },
    }
    (out / "cases" / f"{label}.stdout.json").write_text(
        json.dumps(payload, separators=(",", ":")) + "\n"
    )
(out / "logs" / "campaign.log").write_text("\n".join(log_lines) + "\n")
(out / "cases.jsonl").write_text("\n".join(jsonl_lines) + "\n")
PY
}

expect_reject() {
  local dir="$1"
  local pattern="$2"
  local label="$3"
  if "$checker" "$dir" > "$tmp/$label.log" 2>&1; then
    echo "checker accepted rejected fixture: $label" >&2
    exit 1
  fi
  grep -q "$pattern" "$tmp/$label.log"
}

complete="$tmp/generated-complete"
write_complete_campaign "$complete"
"$checker" "$complete" > "$tmp/complete.log"
grep -q "LB_STATIC_REACH_CAMPAIGN_ACCEPTANCE_PASS" "$tmp/complete.log"

partial="$tmp/generated-partial"
write_complete_campaign "$partial"
rm "$partial/status.txt" "$partial/summary.json" "$partial/host_metadata.txt" \
  "$partial/cases/$sentinel_case.exit_code.txt"
expect_reject "$partial" "missing final status.txt" "partial"
grep -q "missing summary.json" "$tmp/partial.log"
grep -q "missing host metadata" "$tmp/partial.log"
grep -q "missing $sentinel_case exit_code_file" "$tmp/partial.log"

manual="$tmp/generated-manual-only"
write_complete_campaign "$manual"
rm "$manual/cases.jsonl"
cp "$manual/cases/$sentinel_case.stdout.json" "$manual/cases/manual_side_row.stdout.json"
expect_reject "$manual" "manual case artifacts not listed in cases.jsonl" "manual"
grep -q "missing cases.jsonl" "$tmp/manual.log"

malformed="$tmp/generated-malformed"
write_complete_campaign "$malformed"
perl -0pi -e 's/"proof_status":"DIAGNOSTIC_NON_CLAIM"/"proof_status":"MOAT_PROOF_PASS"/' \
  "$malformed/cases/$sentinel_case.stdout.json"
expect_reject "$malformed" "proof-status drift" "malformed"
grep -q "claim-pass token" "$tmp/malformed.log"

failed="$tmp/generated-failed"
write_complete_campaign "$failed"
perl -0pi -e 's/"exit_code":0/"exit_code":7/' "$failed/cases.jsonl"
cat > "$failed/cases/$sentinel_case.exit_code.txt" <<'TXT'
7
TXT
expect_reject "$failed" "nonzero exit_code" "failed"
grep -q "nonzero exit code file" "$tmp/failed.log"

disabled="$tmp/generated-comparator-disabled"
write_complete_campaign "$disabled"
perl -0pi -e 's/"comparator_enabled":true/"comparator_enabled":false/' \
  "$disabled/cases/$sentinel_case.stdout.json"
expect_reject "$disabled" "comparator-disabled equivalence claim" "comparator"

verdict_only="$tmp/generated-verdict-only"
write_complete_campaign "$verdict_only"
perl -0pi -e 's/"handoff_equal":true/"handoff_equal":false/' \
  "$verdict_only/cases/$sentinel_case.stdout.json"
expect_reject "$verdict_only" "verdict equality without handoff equality" "verdict"

bad_counters="$tmp/generated-bad-counters"
write_complete_campaign "$bad_counters"
perl -0pi -e 's/"interior_inner_seed_ports":0/"interior_inner_seed_ports":1/; s/"retirement_pending_edge_violations":0/"retirement_pending_edge_violations":2/; s/"stitched_k1":0/"stitched_k1":3/' \
  "$bad_counters/cases/$sentinel_case.stdout.json"
expect_reject "$bad_counters" "nonzero interior_inner_seed_ports" "counters"
grep -q "nonzero overflow counter stitched_k1" "$tmp/counters.log"
grep -q "nonzero retirement_pending_edge_violations" "$tmp/counters.log"

bad_rss="$tmp/generated-bad-rss"
write_complete_campaign "$bad_rss"
perl -0pi -e 's/"rss_scope":"whole_equivalence_process"/"rss_scope":"peak maybe"/' \
  "$bad_rss/cases/$sentinel_case.stdout.json"
expect_reject "$bad_rss" "ambiguous RSS scope" "rss"

missing_split="$tmp/generated-missing-split"
write_complete_campaign "$missing_split"
perl -0pi -e 's/,"frontier_compaction_interval_rows":512,"static_reach_split_telemetry_ms":\{[^}]+\}//' \
  "$missing_split/cases/$sentinel_case.stdout.json"
expect_reject "$missing_split" "missing positive frontier_compaction_interval_rows" "missing-split"
grep -q "missing static_reach_split_telemetry_ms" "$tmp/missing-split.log"

negative_interval="$tmp/generated-negative-interval"
write_complete_campaign "$negative_interval"
perl -0pi -e 's/"frontier_compaction_interval_rows":512/"frontier_compaction_interval_rows":-1/' \
  "$negative_interval/cases/$sentinel_case.stdout.json"
expect_reject "$negative_interval" "missing positive frontier_compaction_interval_rows" "negative-interval"

stale="$tmp/generated-stale"
write_complete_campaign "$stale"
perl -0pi -e 's/commit=abc1234/commit=unknown/' "$stale/environment.txt"
expect_reject "$stale" "missing or stale commit metadata" "stale"

started_without_end="$tmp/generated-started-without-end"
write_complete_campaign "$started_without_end"
cat > "$started_without_end/logs/campaign.log" <<TXT
[2026-06-08T00:00:00Z] CASE $sentinel_case proof_status=DIAGNOSTIC_NON_CLAIM r_start=60000000 r_final=60008192 microband_width=4096 artifacts=cases/$sentinel_case.*
TXT
expect_reject "$started_without_end" "campaign log has started case without END_CASE" "started-without-end"

summary_mismatch="$tmp/generated-summary-mismatch"
write_complete_campaign "$summary_mismatch"
perl -0pi -e "s/$sentinel_case/other/" \
  "$summary_mismatch/summary.json"
expect_reject "$summary_mismatch" "summary/cases mismatch" "summary-mismatch"

missing_required_row="$tmp/generated-missing-required-row"
write_complete_campaign "$missing_required_row"
perl -ni -e "print unless /$small_stitched_case/" "$missing_required_row/cases.jsonl"
expect_reject "$missing_required_row" "missing required campaign case: $small_stitched_case" \
  "missing-row"

wrong_geometry="$tmp/generated-wrong-geometry"
write_complete_campaign "$wrong_geometry"
perl -0pi -e "s/\"label\":\"$production_stitched_case\",\"r_start\":60000000,\"r_final\":60032768/\"label\":\"$production_stitched_case\",\"r_start\":60000000,\"r_final\":60032769/" \
  "$wrong_geometry/cases.jsonl"
expect_reject "$wrong_geometry" "cases.jsonl:$production_stitched_case has wrong r_final" \
  "wrong-geometry"

wrong_resident_width="$tmp/generated-wrong-resident-width"
write_complete_campaign "$wrong_resident_width"
perl -0pi -e 's/"static_reach_resident_width":4096/"static_reach_resident_width":8192/' \
  "$wrong_resident_width/cases/$production_stitched_case.stdout.json"
expect_reject "$wrong_resident_width" "case stdout $production_stitched_case has wrong static_reach_resident_width" \
  "wrong-resident-width"

bad_summary_schema="$tmp/generated-bad-summary-schema"
write_complete_campaign "$bad_summary_schema"
perl -0pi -e 's/lb_static_reach_campaign_summary_v1/unknown_summary_schema/' \
  "$bad_summary_schema/summary.json"
expect_reject "$bad_summary_schema" "summary.json has unaccepted schema" "summary-schema"

missing_vast_metadata="$tmp/generated-missing-vast-metadata"
write_complete_campaign "$missing_vast_metadata"
perl -0pi -e 's/vast_metadata_begin\nVAST_CONTAINERLABEL=test\nvast_metadata_end\n//' \
  "$missing_vast_metadata/host_metadata.txt"
expect_reject "$missing_vast_metadata" "host_metadata.txt missing Vast metadata capture" \
  "vast-metadata"

missing_nvidia_metadata="$tmp/generated-missing-nvidia-metadata"
write_complete_campaign "$missing_nvidia_metadata"
perl -0pi -e 's/nvidia_smi_begin\nGPU 0: NVIDIA GeForce RTX 4090\nnvidia_smi_end\n/nvidia_smi=unavailable\n/' \
  "$missing_nvidia_metadata/host_metadata.txt"
expect_reject "$missing_nvidia_metadata" \
  "host_metadata.txt missing successful nvidia-smi capture" "nvidia-metadata"

wrong_gpu="$tmp/generated-wrong-gpu"
write_complete_campaign "$wrong_gpu"
perl -0pi -e 's/RTX 4090/RTX 3090/' "$wrong_gpu/host_metadata.txt"
expect_reject "$wrong_gpu" "host_metadata.txt missing RTX 4090 evidence" "wrong-gpu"

wrong_cuda_arch="$tmp/generated-wrong-cuda-arch"
write_complete_campaign "$wrong_cuda_arch"
perl -0pi -e 's/cuda_arch=89/cuda_arch=80/' "$wrong_cuda_arch/environment.txt"
expect_reject "$wrong_cuda_arch" "environment.txt cuda_arch is not 89" "wrong-cuda-arch"

path_escape="$tmp/generated-path-escape"
write_complete_campaign "$path_escape"
perl -0pi -e "s#cases/$sentinel_case.stdout.json#../outside.stdout.json#" \
  "$path_escape/cases.jsonl"
expect_reject "$path_escape" "path escapes artifact root" "path-escape"

existing="tiles-maxxing/cuda-campaign-v2-sqrt-36/artifacts/lb-static-reach-39740056-20260606T143120Z"
if [[ -d "$existing" ]]; then
  expect_reject "$existing" "final status is not accepted" "existing"
  grep -q "missing summary.json" "$tmp/existing.log"
  grep -q "missing summary.md" "$tmp/existing.log"
  grep -q "manual case artifacts not listed in cases.jsonl: manual_r60000000_w8192_split4096_stitched_only" \
    "$tmp/existing.log"
  grep -q "missing or stale branch metadata" "$tmp/existing.log"
  grep -q "missing or stale commit metadata" "$tmp/existing.log"
fi

echo "LB static-reach campaign checker self-test PASS"
