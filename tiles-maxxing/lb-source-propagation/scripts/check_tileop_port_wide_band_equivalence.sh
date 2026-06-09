#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage:
  check_tileop_port_wide_band_equivalence.sh SOURCE_TILEOP_PORT_RUNNER
      [--r-start R] [--segments N] [--segment-width W]
      [--max-atoms N] [--tileop-threads N] [--out-dir DIR]

Compare one wide TileOp-port source-propagation band against the same radial
range split into equal explicit schedule bands. The gate requires:
  - both runs accepted,
  - both runs keep live source carry,
  - equivalent final live handoffs, allowing band_index to differ because it
    records the segmentation that emitted the handoff,
  - key live frontier/carry JSON fields match.

Defaults are K26-oriented and power-of-two aligned:
  --r-start        8192
  --segments       6
  --segment-width  8192
  total width      49152

The runner must already be built with the intended K_SQ.
USAGE
}

if [[ $# -lt 1 ]]; then
  usage >&2
  exit 2
fi

runner="$1"
shift

r_start="8192"
segments="6"
segment_width="8192"
max_atoms="50000000"
tileop_threads="0"
out_dir=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --r-start)
      r_start="$2"
      shift 2
      ;;
    --segments)
      segments="$2"
      shift 2
      ;;
    --segment-width)
      segment_width="$2"
      shift 2
      ;;
    --max-atoms)
      max_atoms="$2"
      shift 2
      ;;
    --tileop-threads)
      tileop_threads="$2"
      shift 2
      ;;
    --out-dir)
      out_dir="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

for value_name in r_start segments segment_width max_atoms tileop_threads; do
  value="${!value_name}"
  if [[ ! "$value" =~ ^[0-9]+$ ]]; then
    echo "--${value_name//_/-} must be a nonnegative integer: $value" >&2
    exit 2
  fi
done
if [[ "$segments" == "0" || "$segment_width" == "0" || "$max_atoms" == "0" ]]; then
  echo "--segments, --segment-width, and --max-atoms must be positive" >&2
  exit 2
fi
if [[ ! -x "$runner" ]]; then
  echo "runner is not executable: $runner" >&2
  exit 2
fi

r_final="$((r_start + segments * segment_width))"
wide_schedule="${r_start},${r_final}"
multi_schedule="$r_start"
for ((i = 1; i <= segments; ++i)); do
  multi_schedule+=",$((r_start + i * segment_width))"
done

if [[ -z "$out_dir" ]]; then
  out_dir="$(mktemp -d "${TMPDIR:-/tmp}/gm-lbsp-wide-equivalence.XXXXXX")"
else
  mkdir -p "$out_dir"
fi

wide_json="$out_dir/wide.json"
wide_live_handoff="$out_dir/wide.live-handoff.txt"
wide_progress="$out_dir/wide-progress.jsonl"
multi_json="$out_dir/multi.json"
multi_live_handoff="$out_dir/multi.live-handoff.txt"
multi_progress="$out_dir/multi-progress.jsonl"

common_args=(
  --r-start "$r_start"
  --r-final "$r_final"
  --seed-inner-flags
  --max-atoms "$max_atoms"
  --tileop-threads "$tileop_threads"
)

"$runner" \
  "${common_args[@]}" \
  --band-width "$((segments * segment_width))" \
  --schedule-radii "$wide_schedule" \
  --live-manifest-out "$wide_live_handoff" \
  --progress-out "$wide_progress" \
  > "$wide_json"

"$runner" \
  "${common_args[@]}" \
  --band-width "$segment_width" \
  --schedule-radii "$multi_schedule" \
  --live-manifest-out "$multi_live_handoff" \
  --progress-out "$multi_progress" \
  > "$multi_json"

python3 - "$wide_json" "$multi_json" "$wide_live_handoff" "$multi_live_handoff" <<'PY'
import json
import sys

wide_path, multi_path, wide_live_path, multi_live_path = sys.argv[1:5]
with open(wide_path, "r", encoding="utf-8") as f:
    wide = json.load(f)
with open(multi_path, "r", encoding="utf-8") as f:
    multi = json.load(f)

def require_phase0(path, obj):
    expected_string = {
        "phase0_schema": "lb_diagnostic_phase0_v1",
        "runner_id": "source_tileop_port_runner_v1",
    }
    for key, expected in expected_string.items():
        if obj.get(key) != expected:
            raise SystemExit(
                f"{path}: {key} mismatch: {obj.get(key)!r} != {expected!r}"
            )
    integer_keys = [
        "rss_bytes",
        "peak_rss_bytes",
        "max_resident_tiles",
        "max_resident_tileops",
        "max_resident_port_atoms",
        "max_resident_edges",
        "max_live_frontier_atoms",
        "max_resident_components",
        "graph_ms",
        "process_ms",
        "handoff_ms",
        "total_ms",
    ]
    for key in integer_keys:
        value = obj.get(key)
        if not isinstance(value, int) or value < 0:
            raise SystemExit(f"{path}: missing/nonnegative integer {key}")

require_phase0(wide_path, wide)
require_phase0(multi_path, multi)

for label, obj in (("wide", wide), ("multi", multi)):
    if not obj.get("accepted"):
        raise SystemExit(f"{label} run was not accepted: {obj.get('reject_diagnostic')}")
    if obj.get("terminal_source_dead"):
        raise SystemExit(f"{label} run reached terminal source death; expected live carry")
    if not obj.get("has_source_carry"):
        raise SystemExit(f"{label} run has no live source carry")
    if not obj.get("live_manifest_written"):
        raise SystemExit(f"{label} run did not write live handoff")

keys = [
    "k_sq",
    "r_start",
    "r_final",
    "requested_r_final",
    "tileop_overflows",
    "source_carry_atoms",
    "source_frontier_mode",
    "source_frontier_count",
    "source_frontier_digest_algorithm",
    "source_frontier_digest_hex",
    "max_source_frontier_norm_sq",
    "max_source_frontier_norm_atom_ids",
]
for key in keys:
    if wide.get(key) != multi.get(key):
        raise SystemExit(
            f"field mismatch for {key}: wide={wide.get(key)!r} multi={multi.get(key)!r}"
        )

if wide.get("bands_processed") != 1:
    raise SystemExit(f"wide bands_processed mismatch: {wide.get('bands_processed')}")
expected_multi_bands = multi.get("schedule_boundary_count", 0) - 1
if multi.get("bands_processed") != expected_multi_bands:
    raise SystemExit(
        "multi bands_processed mismatch: "
        f"{multi.get('bands_processed')} vs schedule {expected_multi_bands}"
    )

print(
    "JSON_EQUIVALENCE_PASS "
    f"k_sq={wide['k_sq']} r_start={wide['r_start']} r_final={wide['r_final']} "
    f"wide_bands={wide['bands_processed']} multi_bands={multi['bands_processed']} "
    f"source_carry_atoms={wide['source_carry_atoms']} "
    f"source_frontier_count={wide['source_frontier_count']}"
)

def parse_live(path):
    with open(path, "r", encoding="utf-8") as f:
        tokens = f.read().split()
    i = 0
    def expect(token):
        nonlocal i
        if i >= len(tokens) or tokens[i] != token:
            raise SystemExit(f"{path}: expected {token!r} at token {i}")
        i += 1
    def take():
        nonlocal i
        if i >= len(tokens):
            raise SystemExit(f"{path}: truncated manifest")
        value = tokens[i]
        i += 1
        return value
    expect("LB_SOURCE_LIVE_HANDOFF_V1")
    out = {}
    for key in (
        "k_sq", "cut_radius", "carry_width", "band_index", "source_mode",
        "source_id", "geometry_id", "oracle_id", "build_id",
        "support_envelope_id", "boundary_ownership_policy",
        "port_overhang_policy", "schedule_digest_algorithm",
        "schedule_digest_hex", "overflow_summary",
    ):
        expect(key)
        out[key] = take()
    expect("carry_atoms")
    carry_count = int(take())
    carry = []
    for _ in range(carry_count):
        expect("carry_atom")
        carry.append((int(take()), int(take())))
    expect("components")
    component_count = int(take())
    components = []
    for _ in range(component_count):
        expect("component")
        source_bit = int(take())
        n = int(take())
        atoms = [int(take()) for _ in range(n)]
        components.append((source_bit, atoms))
    expect("END")
    if i != len(tokens):
        raise SystemExit(f"{path}: trailing tokens")
    out["carry_atoms"] = carry
    out["components"] = components
    return out

wide_live = parse_live(wide_live_path)
multi_live = parse_live(multi_live_path)
for key in (
    "k_sq", "cut_radius", "carry_width", "source_mode", "source_id",
    "geometry_id", "oracle_id", "build_id", "support_envelope_id",
    "boundary_ownership_policy", "port_overhang_policy",
    "overflow_summary",
):
    if wide_live[key] != multi_live[key]:
        raise SystemExit(
            f"handoff field mismatch {key}: "
            f"wide={wide_live[key]!r} multi={multi_live[key]!r}"
        )
if wide_live["carry_atoms"] != multi_live["carry_atoms"]:
    raise SystemExit("carry atom set differs between wide and multi")
if wide_live["components"] != multi_live["components"]:
    raise SystemExit("component partition/source bits differ between wide and multi")
print(
    "HANDOFF_EQUIVALENCE_PASS "
    f"wide_band_index={wide_live['band_index']} "
    f"multi_band_index={multi_live['band_index']}"
)
PY

{
  echo "timestamp_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "runner=$runner"
  echo "r_start=$r_start"
  echo "r_final=$r_final"
  echo "segments=$segments"
  echo "segment_width=$segment_width"
  echo "wide_schedule=$wide_schedule"
  echo "multi_schedule=$multi_schedule"
  echo "wide_live_handoff_sha256=$(shasum -a 256 "$wide_live_handoff" | awk '{print $1}')"
  echo "multi_live_handoff_sha256=$(shasum -a 256 "$multi_live_handoff" | awk '{print $1}')"
} > "$out_dir/status.txt"

echo "TILEOP_PORT_WIDE_BAND_EQUIVALENCE_PASS out_dir=$out_dir"
