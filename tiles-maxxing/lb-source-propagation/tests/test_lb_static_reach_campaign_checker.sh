#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: test_lb_static_reach_campaign_checker.sh CHECKER" >&2
  exit 2
fi

checker="$1"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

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
TXT
  cat > "$out/deployed_source.txt" <<'TXT'
deployed_local_head=abc1234
deployed_local_branch=goal/lb-resumable-band-code-alignment
command=remote_cuda_static_reach_equivalence_campaign.sh --production
TXT
  cat > "$out/summary.json" <<'JSON'
{"schema":"lb_static_reach_campaign_summary_v1","proof_status":"DIAGNOSTIC_NON_CLAIM","status":"LB_STATIC_REACH_CAMPAIGN_ACCEPTED_DIAGNOSTIC_NON_CLAIM","case_labels":["equiv"]}
JSON
  cat > "$out/summary.md" <<'MD'
# LB Static-Reach Campaign

Proof status: `DIAGNOSTIC_NON_CLAIM`
MD
  mkdir -p "$out/logs"
  cat > "$out/logs/campaign.log" <<'LOG'
[2026-06-08T00:00:00Z] CASE equiv proof_status=DIAGNOSTIC_NON_CLAIM r_start=60000000 r_final=60008192 microband_width=4096 artifacts=cases/equiv.*
[2026-06-08T00:00:01Z] END_CASE equiv exit=0 wall_seconds=1
LOG
  cat > "$out/cases.jsonl" <<'JSONL'
{"schema":"cuda_static_reach_equivalence_campaign_case_v2","proof_status":"DIAGNOSTIC_NON_CLAIM","label":"equiv","exit_code":0,"stdout":"cases/equiv.stdout.json","stderr":"cases/equiv.stderr.log","time":"cases/equiv.time.txt","argv":"cases/equiv.argv.txt","exit_code_file":"cases/equiv.exit_code.txt"}
JSONL
  cat > "$out/cases/equiv.argv.txt" <<'TXT'
cuda_static_reach_equivalence --r-start 60000000 --r-final 60008192 --microband-width 4096
TXT
  : > "$out/cases/equiv.stderr.log"
  cat > "$out/cases/equiv.time.txt" <<'TXT'
wall_seconds=1
peak_rss_kb=1234
TXT
  cat > "$out/cases/equiv.exit_code.txt" <<'TXT'
0
TXT
  cat > "$out/cases/equiv.stdout.json" <<'JSON'
{"schema":"cuda_static_reach_equivalence_v1","phase0_schema":"cuda_static_reach_equivalence_phase0_telemetry_v1","runner_id":"cuda_static_reach_equivalence_v1","proof_status":"DIAGNOSTIC_NON_CLAIM","status":"CUDA_STATIC_REACH_EQUIVALENCE_PASS","comparator_enabled":true,"full_static_enabled":true,"rss_scope":"whole_equivalence_process","rss_peak_semantics":"process_lifetime_ru_maxrss","peak_rss_bytes":123456,"frontier_compaction_interval_rows":512,"static_reach_split_telemetry_ms":{"incoming_validation_view":0,"tileop_decode_index":0,"atom_insertion_index":0,"union_operations":0,"frontier_compaction":0,"retirement_shadow_checks":0,"compact_output_construction":0},"interior_inner_seed_ports":0,"interior_outer_seed_ports":0,"retirement_reobserve_violations":0,"retirement_pending_edge_violations":0,"overflow_counters":{"full_k1":0,"stitched_k1":0,"full_static_k1":0},"verdict_equal":true,"handoff_equal":true,"equivalent":true,"timings_ms":{"pre_handoff_total":1,"total":2,"cuda_dispatch":0}}
JSON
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
rm "$partial/status.txt" "$partial/summary.json" "$partial/cases/equiv.exit_code.txt"
expect_reject "$partial" "missing final status.txt" "partial"
grep -q "missing summary.json" "$tmp/partial.log"
grep -q "missing equiv exit_code_file" "$tmp/partial.log"

manual="$tmp/generated-manual-only"
write_complete_campaign "$manual"
rm "$manual/cases.jsonl"
cp "$manual/cases/equiv.stdout.json" "$manual/cases/manual_side_row.stdout.json"
expect_reject "$manual" "manual case artifacts not listed in cases.jsonl" "manual"
grep -q "missing cases.jsonl" "$tmp/manual.log"

malformed="$tmp/generated-malformed"
write_complete_campaign "$malformed"
perl -0pi -e 's/"proof_status":"DIAGNOSTIC_NON_CLAIM"/"proof_status":"MOAT_PROOF_PASS"/' \
  "$malformed/cases/equiv.stdout.json"
expect_reject "$malformed" "proof-status drift" "malformed"
grep -q "claim-pass token" "$tmp/malformed.log"

failed="$tmp/generated-failed"
write_complete_campaign "$failed"
perl -0pi -e 's/"exit_code":0/"exit_code":7/' "$failed/cases.jsonl"
cat > "$failed/cases/equiv.exit_code.txt" <<'TXT'
7
TXT
expect_reject "$failed" "nonzero exit_code" "failed"
grep -q "nonzero exit code file" "$tmp/failed.log"

disabled="$tmp/generated-comparator-disabled"
write_complete_campaign "$disabled"
perl -0pi -e 's/"comparator_enabled":true/"comparator_enabled":false/' \
  "$disabled/cases/equiv.stdout.json"
expect_reject "$disabled" "comparator-disabled equivalence claim" "comparator"

verdict_only="$tmp/generated-verdict-only"
write_complete_campaign "$verdict_only"
perl -0pi -e 's/"handoff_equal":true/"handoff_equal":false/' \
  "$verdict_only/cases/equiv.stdout.json"
expect_reject "$verdict_only" "verdict equality without handoff equality" "verdict"

bad_counters="$tmp/generated-bad-counters"
write_complete_campaign "$bad_counters"
perl -0pi -e 's/"interior_inner_seed_ports":0/"interior_inner_seed_ports":1/; s/"retirement_pending_edge_violations":0/"retirement_pending_edge_violations":2/; s/"stitched_k1":0/"stitched_k1":3/' \
  "$bad_counters/cases/equiv.stdout.json"
expect_reject "$bad_counters" "nonzero interior_inner_seed_ports" "counters"
grep -q "nonzero overflow counter stitched_k1" "$tmp/counters.log"
grep -q "nonzero retirement_pending_edge_violations" "$tmp/counters.log"

bad_rss="$tmp/generated-bad-rss"
write_complete_campaign "$bad_rss"
perl -0pi -e 's/"rss_scope":"whole_equivalence_process"/"rss_scope":"peak maybe"/' \
  "$bad_rss/cases/equiv.stdout.json"
expect_reject "$bad_rss" "ambiguous RSS scope" "rss"

missing_split="$tmp/generated-missing-split"
write_complete_campaign "$missing_split"
perl -0pi -e 's/,"frontier_compaction_interval_rows":512,"static_reach_split_telemetry_ms":\{[^}]+\}//' \
  "$missing_split/cases/equiv.stdout.json"
expect_reject "$missing_split" "missing positive frontier_compaction_interval_rows" "missing-split"
grep -q "missing static_reach_split_telemetry_ms" "$tmp/missing-split.log"

negative_interval="$tmp/generated-negative-interval"
write_complete_campaign "$negative_interval"
perl -0pi -e 's/"frontier_compaction_interval_rows":512/"frontier_compaction_interval_rows":-1/' \
  "$negative_interval/cases/equiv.stdout.json"
expect_reject "$negative_interval" "missing positive frontier_compaction_interval_rows" "negative-interval"

stale="$tmp/generated-stale"
write_complete_campaign "$stale"
perl -0pi -e 's/commit=abc1234/commit=unknown/' "$stale/environment.txt"
expect_reject "$stale" "missing or stale commit metadata" "stale"

started_without_end="$tmp/generated-started-without-end"
write_complete_campaign "$started_without_end"
cat > "$started_without_end/logs/campaign.log" <<'LOG'
[2026-06-08T00:00:00Z] CASE equiv proof_status=DIAGNOSTIC_NON_CLAIM r_start=60000000 r_final=60008192 microband_width=4096 artifacts=cases/equiv.*
LOG
expect_reject "$started_without_end" "campaign log has started case without END_CASE" "started-without-end"

summary_mismatch="$tmp/generated-summary-mismatch"
write_complete_campaign "$summary_mismatch"
perl -0pi -e 's/"case_labels":\["equiv"\]/"case_labels":["other"]/' \
  "$summary_mismatch/summary.json"
expect_reject "$summary_mismatch" "summary/cases mismatch" "summary-mismatch"

path_escape="$tmp/generated-path-escape"
write_complete_campaign "$path_escape"
perl -0pi -e 's#cases/equiv.stdout.json#../outside.stdout.json#' \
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
