#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: test_tileop_port_runner_resume.sh SOURCE_TILEOP_PORT_RUNNER" >&2
  exit 2
fi

runner="$1"
if [[ ! -x "$runner" ]]; then
  echo "runner is not executable: $runner" >&2
  exit 2
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

full_json="$tmp/full.json"
full_live_handoff="$tmp/full.live-handoff.txt"
chunk_json="$tmp/chunk.json"
chunk_live_handoff="$tmp/chunk.live-handoff.txt"
resumed_live_json="$tmp/resumed-live.json"
resumed_live_handoff="$tmp/resumed.live-handoff.txt"
live_reject_err="$tmp/live-reject.err"
live_missing_band_err="$tmp/live-missing-band.err"
live_missing_context_err="$tmp/live-missing-context.err"
wrong_band_handoff="$tmp/wrong-band.live-handoff.txt"
wrong_band_err="$tmp/wrong-band.err"
wrong_source_handoff="$tmp/wrong-source.live-handoff.txt"
wrong_source_err="$tmp/wrong-source.err"
wrong_build_handoff="$tmp/wrong-build.live-handoff.txt"
wrong_build_err="$tmp/wrong-build.err"
wrong_schedule_handoff="$tmp/wrong-schedule.live-handoff.txt"
wrong_schedule_err="$tmp/wrong-schedule.err"
wrong_overflow_handoff="$tmp/wrong-overflow.live-handoff.txt"
wrong_overflow_err="$tmp/wrong-overflow.err"
death_live_handoff="$tmp/death.live-handoff.txt"
death_json="$tmp/death.json"
death_artifact="$tmp/death-artifact.json"
death_summary="$tmp/death-summary.json"
death_false_err="$tmp/death-false.err"

manifest_value() {
  local path="$1"
  local key="$2"
  awk -v key="$key" '$1 == key { print $2; exit }' "$path"
}

"$runner" \
  --r-start 248 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 248,375,512 \
  --seed-inner-flags \
  --live-manifest-out "$full_live_handoff" \
  > "$full_json"

"$runner" \
  --r-start 248 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 248,375,512 \
  --seed-inner-flags \
  --stop-after-bands 1 \
  --live-manifest-out "$chunk_live_handoff" \
  > "$chunk_json"

grep -q '"r_final":375' "$chunk_json"
grep -q '"requested_r_final":512' "$chunk_json"
grep -q '"bands_processed":1' "$chunk_json"
grep -q '"live_manifest_written":true' "$chunk_json"

live_source_mode="$(manifest_value "$chunk_live_handoff" source_mode)"
live_source_id="$(manifest_value "$chunk_live_handoff" source_id)"
live_geometry_id="$(manifest_value "$chunk_live_handoff" geometry_id)"
live_build_id="$(manifest_value "$chunk_live_handoff" build_id)"
live_schedule_digest_algorithm="$(
  manifest_value "$chunk_live_handoff" schedule_digest_algorithm
)"
live_schedule_digest_hex="$(
  manifest_value "$chunk_live_handoff" schedule_digest_hex
)"
live_overflow_summary="$(manifest_value "$chunk_live_handoff" overflow_summary)"
live_context_args=(
  --live-manifest-source-mode "$live_source_mode"
  --live-manifest-source-id "$live_source_id"
  --live-manifest-geometry-id "$live_geometry_id"
  --live-manifest-build-id "$live_build_id"
  --live-manifest-schedule-digest-algorithm "$live_schedule_digest_algorithm"
  --live-manifest-schedule-digest-hex "$live_schedule_digest_hex"
  --live-manifest-overflow-summary "$live_overflow_summary"
)

"$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --live-manifest-in "$chunk_live_handoff" \
  --live-manifest-band-index 0 \
  "${live_context_args[@]}" \
  --live-manifest-out "$resumed_live_handoff" \
  > "$resumed_live_json"

grep -q '"source_mode":"GEO_I_PORT_DIAGNOSTIC"' "$resumed_live_json"
grep -q '"r_final":512' "$resumed_live_json"
grep -q '"accepted":true' "$resumed_live_json"
grep -q '"terminal_source_dead":false' "$resumed_live_json"
grep -q '"has_source_carry":true' "$resumed_live_json"
grep -q '"live_manifest_written":true' "$resumed_live_json"
cmp "$full_live_handoff" "$resumed_live_handoff"

compiled_k_sq="$(
  sed -n 's/.*"k_sq":\([0-9][0-9]*\).*/\1/p' "$full_json"
)"
compiled_carry_width="$(
  awk -v k="$compiled_k_sq" \
    'BEGIN { r = int(sqrt(k)); if (r * r < k) { r += 1 } print r }'
)"

if "$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --seed-inner-flags \
  --live-manifest-in "$chunk_live_handoff" \
  --live-manifest-band-index 0 \
  "${live_context_args[@]}" \
  >/tmp/tileop-live-reject.out \
  2>"$live_reject_err"; then
  echo "runner accepted --seed-inner-flags with --live-manifest-in" >&2
  exit 1
fi
grep -q -- '--seed-inner-flags cannot be combined with --live-manifest-in' \
  "$live_reject_err"

if "$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --live-manifest-in "$chunk_live_handoff" \
  >/tmp/tileop-live-missing-band.out \
  2>"$live_missing_band_err"; then
  echo "runner accepted --live-manifest-in without --live-manifest-band-index" >&2
  exit 1
fi
grep -q -- '--live-manifest-band-index is required with --live-manifest-in' \
  "$live_missing_band_err"

if "$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --live-manifest-in "$chunk_live_handoff" \
  --live-manifest-band-index 0 \
  >/tmp/tileop-live-missing-context.out \
  2>"$live_missing_context_err"; then
  echo "runner accepted --live-manifest-in without expected context fields" >&2
  exit 1
fi
grep -q -- '--live-manifest-source-mode is required with --live-manifest-in' \
  "$live_missing_context_err"

cp "$chunk_live_handoff" "$wrong_band_handoff"
perl -0pi -e 's/^band_index [0-9]+$/band_index 99/m' "$wrong_band_handoff"
if "$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --live-manifest-in "$wrong_band_handoff" \
  --live-manifest-band-index 0 \
  "${live_context_args[@]}" \
  >/tmp/tileop-live-wrong-band.out \
  2>"$wrong_band_err"; then
  echo "runner accepted wrong-band live handoff" >&2
  exit 1
fi
grep -q 'invalid --live-manifest-in: wrong band_index' "$wrong_band_err"

cp "$chunk_live_handoff" "$wrong_source_handoff"
perl -0pi -e 's/^source_id .+$/source_id other_source/m' \
  "$wrong_source_handoff"
if "$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --live-manifest-in "$wrong_source_handoff" \
  --live-manifest-band-index 0 \
  "${live_context_args[@]}" \
  >/tmp/tileop-live-wrong-source.out \
  2>"$wrong_source_err"; then
  echo "runner accepted wrong-source live handoff" >&2
  exit 1
fi
grep -q 'invalid --live-manifest-in: wrong source_id' "$wrong_source_err"

cp "$chunk_live_handoff" "$wrong_build_handoff"
perl -0pi -e 's/^build_id .+$/build_id other_build/m' "$wrong_build_handoff"
if "$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --live-manifest-in "$wrong_build_handoff" \
  --live-manifest-band-index 0 \
  "${live_context_args[@]}" \
  >/tmp/tileop-live-wrong-build.out \
  2>"$wrong_build_err"; then
  echo "runner accepted wrong-build live handoff" >&2
  exit 1
fi
grep -q 'invalid --live-manifest-in: wrong build_id' "$wrong_build_err"

cp "$chunk_live_handoff" "$wrong_schedule_handoff"
perl -0pi -e 's/^schedule_digest_hex .+$/schedule_digest_hex 1111111111111111111111111111111111111111111111111111111111111111/m' \
  "$wrong_schedule_handoff"
if "$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --live-manifest-in "$wrong_schedule_handoff" \
  --live-manifest-band-index 0 \
  "${live_context_args[@]}" \
  >/tmp/tileop-live-wrong-schedule.out \
  2>"$wrong_schedule_err"; then
  echo "runner accepted wrong-schedule live handoff" >&2
  exit 1
fi
grep -q 'invalid --live-manifest-in: wrong schedule_digest_hex' \
  "$wrong_schedule_err"

cp "$chunk_live_handoff" "$wrong_overflow_handoff"
perl -0pi -e 's/^overflow_summary .+$/overflow_summary overflowed/m' \
  "$wrong_overflow_handoff"
if "$runner" \
  --r-start 375 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 375,512 \
  --live-manifest-in "$wrong_overflow_handoff" \
  --live-manifest-band-index 0 \
  "${live_context_args[@]}" \
  >/tmp/tileop-live-wrong-overflow.out \
  2>"$wrong_overflow_err"; then
  echo "runner accepted wrong-overflow live handoff" >&2
  exit 1
fi
grep -q 'invalid --live-manifest-in: wrong overflow_summary' \
  "$wrong_overflow_err"

if "$runner" \
  --r-start 248 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 248,375,512 \
  --seed-inner-flags \
  --death-out "$tmp/not-dead.json" \
  >/tmp/tileop-death-false.out \
  2>"$death_false_err"; then
  echo "runner accepted --death-out for a live source" >&2
  exit 1
fi
grep -q -- '--death-out requires terminal_source_dead=true' \
  "$death_false_err"

cat > "$death_live_handoff" <<EOF_MANIFEST
LB_SOURCE_LIVE_HANDOFF_V1
k_sq $compiled_k_sq
cut_radius 248
carry_width $compiled_carry_width
band_index 1
source_mode SYNTHETIC_LIVE_TEST
source_id tileop_port_materialized_source_v1
geometry_id gaussian_octant_tileop_port_v1
oracle_id tileop_port_graph_v1
build_id local_campaign_build
support_envelope_id gaussian_octant_tileop_port_support_v1
boundary_ownership_policy closed_tile_boundaries_s_plus_1_v1
port_overhang_policy coordinate_carry_bridge_then_port_overhang_diagnostic_v1
schedule_digest_algorithm sha256:tileop_port_diagnostic_schedule_v1
schedule_digest_hex 0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
overflow_summary none
carry_atoms 1
carry_atom 1 1
components 1
component 1 1 1
END
EOF_MANIFEST

"$runner" \
  --r-start 248 \
  --r-final 512 \
  --band-width 128 \
  --schedule-radii 248,512 \
  --live-manifest-in "$death_live_handoff" \
  --live-manifest-band-index 1 \
  --live-manifest-source-mode SYNTHETIC_LIVE_TEST \
  --live-manifest-source-id tileop_port_materialized_source_v1 \
  --live-manifest-geometry-id gaussian_octant_tileop_port_v1 \
  --live-manifest-build-id local_campaign_build \
  --live-manifest-schedule-digest-algorithm \
    sha256:tileop_port_diagnostic_schedule_v1 \
  --live-manifest-schedule-digest-hex \
    0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef \
  --live-manifest-overflow-summary none \
  --last-band-summary-out "$death_summary" \
  --death-out "$death_artifact" \
  > "$death_json"

grep -q '"terminal_source_dead":true' "$death_json"
grep -q '"death_written":true' "$death_json"
grep -q '"last_band_summary_written":true' "$death_json"
grep -q '"schema":"lb_source_tileop_port_death_diagnostic_v1"' \
  "$death_artifact"
grep -q '"proof_status":"DIAGNOSTIC_NON_CLAIM"' "$death_artifact"
grep -q '"previous_live_handoff_sha256":"' "$death_artifact"
grep -q '"active_band_summary_sha256":"' "$death_artifact"
grep -q '"terminal_source_dead":true' "$death_artifact"
grep -q '"schema":"lb_source_last_band_reachability_summary_v1"' \
  "$death_summary"
if grep -Eq 'SOURCE_DEAD_CERT_PASS|MOAT_PROOF_PASS|SPAN_PROOF_PASS' \
  "$death_json" "$death_artifact" "$death_summary"; then
  echo "live/death diagnostics emitted a claim PASS token" >&2
  exit 1
fi

echo "tileop port runner resume self-test PASS"
