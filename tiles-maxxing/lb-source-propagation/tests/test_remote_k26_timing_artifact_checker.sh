#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: test_remote_k26_timing_artifact_checker.sh CHECKER" >&2
  exit 2
fi

checker="$1"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

cat > "$tmp/environment.txt" <<'ENV'
timestamp_utc=2026-05-23T12:00:00Z
hostname=fixture
repo=/workspace/gaussian-moat-cuda
sidecar_build_dir=/tmp/gm-lbsp-remote-k26
verification_build_dir=/tmp/gm-lbsp-remote-k26-verify
commit=fixture
branch=ttc/lb-source-propagation
deployed_local_head=abc1234
deployed_local_branch=ttc/lb-source-propagation
k_sq=26
chunk_bands=1
timeout_seconds=1200
max_runtime_seconds=14000
tileop_threads=0
nvidia_smi=unavailable
ENV

cat > "$tmp/remote-k26-timing-probe-status.txt" <<'STATUS'
REMOTE_K26_TIMING_PROBE_PASS
Scope: bounded non-claim K26 source/origin timing probe using the chunked bundle
harness. Expected bundle blockers are timing evidence only.
Non-claim: this is not SOURCE_DEAD_CERT and not a moat result.
STATUS

cat > "$tmp/status.txt" <<'STATUS'
K26_FULL_RUN_BUNDLE_BLOCKED_SOURCE_DEAD_CERT_SUMMARY_ONLY_NON_CLAIM
STATUS

cat > "$tmp/harness-status-summary.txt" <<'STATUS'
harness_exit_code=3
K26_FULL_RUN_BUNDLE_BLOCKED_SOURCE_DEAD_CERT_SUMMARY_ONLY_NON_CLAIM
STATUS

cat > "$tmp/cmake-configure.log" <<'LOG'
-- Configuring done
LOG
cat > "$tmp/cmake-build.log" <<'LOG'
[100%] Built target source_tileop_port_runner
LOG
cat > "$tmp/verification-cmake-configure.log" <<'LOG'
-- Configuring done
LOG
cat > "$tmp/verification-cmake-build.log" <<'LOG'
[ 50%] Built target source_dead_gap_check
[100%] Built target source_dead_cert_check
LOG
cat > "$tmp/k26-bundle-harness.log" <<'LOG'
fixture harness stdout
LOG
cat > "$tmp/k26-bundle-harness.err" <<'LOG'
fixture harness stderr
LOG

cat > "$tmp/k26-full-run-args.txt" <<'ARGS'
--build-dir /tmp/gm-lbsp-remote-k26 --out-dir /workspace/lb-source-k26-timing-probe --continuation-chunk-bands 1 --resume-existing --timeout-seconds 1200 --max-runtime-seconds 14000 --tileop-threads 0 --source-dead-gap-checker /tmp/gm-lbsp-remote-k26-verify/source_dead_gap_check --source-dead-checker /tmp/gm-lbsp-remote-k26-verify/source_dead_cert_check
ARGS

cat > "$tmp/k26-continuation-progress.jsonl" <<'JSONL'
{"schema":"lb_source_tileop_port_progress_v1","accepted":true,"band_index":0,"r_start":8192,"r_outer":16384,"total_ms":1000,"has_source_carry":true,"terminal_source_dead":false}
JSONL
cat > "$tmp/k26-continuation-chunks.jsonl" <<'JSONL'
{"schema":"lb_source_k26_continuation_chunk_v1","chunk_index":0}
JSONL
cat > "$tmp/k26-runtime-budget-check.manual.log" <<'JSON'
{"status":"K26_RUNTIME_BUDGET_PASS","proof_status":"RUNTIME_BUDGET_DIAGNOSTIC_NON_CLAIM","claim_grade":false}
JSON
cat > "$tmp/k26-runtime-budget-check.manual.meta" <<'META'
manual_runtime_budget_exit_code=0
META

cat > "$tmp/k26-source-dead-gap.json" <<'JSON'
{"schema":"lb_source_k26_source_dead_gap_v1","claim_label":"SOURCE_ORIGIN_K26","proof_status":"DIAGNOSTIC_NON_CLAIM"}
JSON
cat > "$tmp/k26-source-dead-cert.json" <<'JSON'
{"schema":"lb_source_dead_cert_draft_v1","proof_status":"SUMMARY_ONLY_NON_CLAIM"}
JSON

"$checker" "$tmp" > "$tmp/pass.log"
grep -q "REMOTE_K26_TIMING_ARTIFACTS_PASS" "$tmp/pass.log"

cat > "$tmp/deployed_source.txt" <<'SRC'
deployed_local_head=abc1234
deployed_local_branch=ttc/lb-source-propagation
SRC
: > "$tmp/deployed_source_status.txt"
: > "$tmp/deployed_source_diff.patch"
: > "$tmp/deployed_source_untracked.sha256"
"$checker" "$tmp" --expect-head abc1234 \
  --expect-branch ttc/lb-source-propagation > "$tmp/provenance-pass.log"
grep -q "REMOTE_K26_TIMING_ARTIFACTS_PASS" "$tmp/provenance-pass.log"

dirty_tracked="$tmp/dirty-tracked"
mkdir "$dirty_tracked"
cp "$tmp"/* "$dirty_tracked"/ 2>/dev/null || true
cat > "$dirty_tracked/deployed_source_status.txt" <<'STATUS'
 M tiles-maxxing/lb-source-propagation/scripts/check_remote_k26_timing_artifacts.sh
STATUS
cat > "$dirty_tracked/deployed_source_diff.patch" <<'PATCH'
diff --git a/file b/file
index 0000000..1111111 100644
--- a/file
+++ b/file
@@ -1 +1 @@
-old
+new
PATCH
"$checker" "$dirty_tracked" --expect-head abc1234 \
  --expect-branch ttc/lb-source-propagation > "$tmp/dirty-tracked-pass.log"
grep -q "REMOTE_K26_TIMING_ARTIFACTS_PASS" "$tmp/dirty-tracked-pass.log"

dirty_untracked="$tmp/dirty-untracked"
mkdir "$dirty_untracked"
cp "$tmp"/* "$dirty_untracked"/ 2>/dev/null || true
cat > "$dirty_untracked/deployed_source_status.txt" <<'STATUS'
?? verification/fixtures/source_prop/new-fixture.json
STATUS
cat > "$dirty_untracked/deployed_source_untracked.sha256" <<'HASHES'
0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef  verification/fixtures/source_prop/new-fixture.json
HASHES
"$checker" "$dirty_untracked" --expect-head abc1234 \
  --expect-branch ttc/lb-source-propagation > "$tmp/dirty-untracked-pass.log"
grep -q "REMOTE_K26_TIMING_ARTIFACTS_PASS" "$tmp/dirty-untracked-pass.log"

bad_missing_status="$tmp/bad-missing-status"
mkdir "$bad_missing_status"
cp "$tmp"/* "$bad_missing_status"/ 2>/dev/null || true
rm "$bad_missing_status/deployed_source_status.txt"
if "$checker" "$bad_missing_status" --expect-head abc1234 \
    --expect-branch ttc/lb-source-propagation \
    > "$tmp/bad-missing-status.log" 2>&1; then
  echo "checker accepted provenance without deployed_source_status.txt" >&2
  exit 1
fi
grep -q "deployed_source_status.txt" "$tmp/bad-missing-status.log"

bad_missing_diff="$tmp/bad-missing-diff"
mkdir "$bad_missing_diff"
cp "$dirty_tracked"/* "$bad_missing_diff"/ 2>/dev/null || true
rm "$bad_missing_diff/deployed_source_diff.patch"
if "$checker" "$bad_missing_diff" --expect-head abc1234 \
    --expect-branch ttc/lb-source-propagation \
    > "$tmp/bad-missing-diff.log" 2>&1; then
  echo "checker accepted tracked dirty provenance without deployed_source_diff.patch" >&2
  exit 1
fi
grep -q "deployed_source_diff.patch" "$tmp/bad-missing-diff.log"

bad_empty_diff="$tmp/bad-empty-diff"
mkdir "$bad_empty_diff"
cp "$dirty_tracked"/* "$bad_empty_diff"/ 2>/dev/null || true
: > "$bad_empty_diff/deployed_source_diff.patch"
if "$checker" "$bad_empty_diff" --expect-head abc1234 \
    --expect-branch ttc/lb-source-propagation \
    > "$tmp/bad-empty-diff.log" 2>&1; then
  echo "checker accepted tracked dirty provenance with empty deployed_source_diff.patch" >&2
  exit 1
fi
grep -q "tracked-source diff" "$tmp/bad-empty-diff.log"

bad_missing_untracked="$tmp/bad-missing-untracked"
mkdir "$bad_missing_untracked"
cp "$dirty_untracked"/* "$bad_missing_untracked"/ 2>/dev/null || true
rm "$bad_missing_untracked/deployed_source_untracked.sha256"
if "$checker" "$bad_missing_untracked" --expect-head abc1234 \
    --expect-branch ttc/lb-source-propagation \
    > "$tmp/bad-missing-untracked.log" 2>&1; then
  echo "checker accepted untracked dirty provenance without deployed_source_untracked.sha256" >&2
  exit 1
fi
grep -q "deployed_source_untracked.sha256" "$tmp/bad-missing-untracked.log"

bad_empty_untracked="$tmp/bad-empty-untracked"
mkdir "$bad_empty_untracked"
cp "$dirty_untracked"/* "$bad_empty_untracked"/ 2>/dev/null || true
: > "$bad_empty_untracked/deployed_source_untracked.sha256"
if "$checker" "$bad_empty_untracked" --expect-head abc1234 \
    --expect-branch ttc/lb-source-propagation \
    > "$tmp/bad-empty-untracked.log" 2>&1; then
  echo "checker accepted untracked dirty provenance with empty deployed_source_untracked.sha256" >&2
  exit 1
fi
grep -q "untracked-source hash manifest" "$tmp/bad-empty-untracked.log"

bad_untracked_omits_path="$tmp/bad-untracked-omits-path"
mkdir "$bad_untracked_omits_path"
cp "$dirty_untracked"/* "$bad_untracked_omits_path"/ 2>/dev/null || true
cat > "$bad_untracked_omits_path/deployed_source_untracked.sha256" <<'HASHES'
0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef  unrelated/path.json
HASHES
if "$checker" "$bad_untracked_omits_path" --expect-head abc1234 \
    --expect-branch ttc/lb-source-propagation \
    > "$tmp/bad-untracked-omits-path.log" 2>&1; then
  echo "checker accepted untracked dirty provenance with missing path hash" >&2
  exit 1
fi
grep -q "lacks hash manifest entry" "$tmp/bad-untracked-omits-path.log"

bad_missing_args="$tmp/bad-missing-args"
mkdir "$bad_missing_args"
cp "$tmp"/* "$bad_missing_args"/ 2>/dev/null || true
rm "$bad_missing_args/k26-full-run-args.txt"
if "$checker" "$bad_missing_args" > "$tmp/bad-missing-args.log" 2>&1; then
  echo "checker accepted timing artifacts without k26-full-run-args.txt" >&2
  exit 1
fi
grep -q "k26-full-run-args.txt" "$tmp/bad-missing-args.log"

bad_env_head="$tmp/bad-env-head"
mkdir "$bad_env_head"
cp "$tmp"/* "$bad_env_head"/ 2>/dev/null || true
perl -0pi -e 's/deployed_local_head=abc1234/deployed_local_head=wronghead/' \
  "$bad_env_head/environment.txt"
if "$checker" "$bad_env_head" --expect-head abc1234 \
    --expect-branch ttc/lb-source-propagation \
    > "$tmp/bad-env-head.log" 2>&1; then
  echo "checker accepted mismatched environment deployed head" >&2
  exit 1
fi
grep -q "environment deployed source head" "$tmp/bad-env-head.log"

bad="$tmp/bad"
mkdir "$bad"
cp "$tmp"/* "$bad"/ 2>/dev/null || true
perl -0pi -e 's/--source-dead-checker [^ ]+//' "$bad/k26-full-run-args.txt"
if "$checker" "$bad" > "$tmp/bad.log" 2>&1; then
  echo "checker accepted timing artifacts without source-dead checker wiring" >&2
  exit 1
fi
grep -q "bundle cert checker argument" "$tmp/bad.log"

bad_runtime="$tmp/bad-runtime"
mkdir "$bad_runtime"
cp "$tmp"/* "$bad_runtime"/ 2>/dev/null || true
rm "$bad_runtime/k26-runtime-budget-check.manual.log"
if "$checker" "$bad_runtime" > "$tmp/bad-runtime.log" 2>&1; then
  echo "checker accepted progress without manual runtime-budget diagnostics" >&2
  exit 1
fi
grep -q "k26-runtime-budget-check.manual.log" "$tmp/bad-runtime.log"

bad_claim="$tmp/bad-claim"
mkdir "$bad_claim"
cp "$tmp"/* "$bad_claim"/ 2>/dev/null || true
echo "SOURCE_DEAD_CERT_PASS" >> "$bad_claim/status.txt"
if "$checker" "$bad_claim" > "$tmp/bad-claim.log" 2>&1; then
  echo "checker accepted a claim-pass token in non-claim timing artifacts" >&2
  exit 1
fi
grep -q "claim-pass token" "$tmp/bad-claim.log"

single_chunk="$tmp/single-chunk"
mkdir "$single_chunk"
cp "$tmp"/* "$single_chunk"/ 2>/dev/null || true
cat > "$single_chunk/k26-continuation-chunks.jsonl" <<'JSONL'
{"schema":"lb_source_k26_continuation_chunk_v1","chunk_index":45,"chunk_id":"045"}
JSONL
"$checker" "$single_chunk" --expect-single-chunk 45 \
  > "$tmp/single-chunk-pass.log"
grep -q "REMOTE_K26_TIMING_ARTIFACTS_PASS" "$tmp/single-chunk-pass.log"

bad_single_extra="$tmp/bad-single-extra"
mkdir "$bad_single_extra"
cp "$single_chunk"/* "$bad_single_extra"/ 2>/dev/null || true
cat >> "$bad_single_extra/k26-continuation-chunks.jsonl" <<'JSONL'
{"schema":"lb_source_k26_continuation_chunk_v1","chunk_index":46,"chunk_id":"046"}
JSONL
if "$checker" "$bad_single_extra" --expect-single-chunk 45 \
    > "$tmp/bad-single-extra.log" 2>&1; then
  echo "checker accepted extra chunk row with --expect-single-chunk" >&2
  exit 1
fi
grep -q "expected exactly one K26 chunk row 045" \
  "$tmp/bad-single-extra.log"

bad_single_wrong="$tmp/bad-single-wrong"
mkdir "$bad_single_wrong"
cp "$single_chunk"/* "$bad_single_wrong"/ 2>/dev/null || true
cat > "$bad_single_wrong/k26-continuation-chunks.jsonl" <<'JSONL'
{"schema":"lb_source_k26_continuation_chunk_v1","chunk_index":46,"chunk_id":"046"}
JSONL
if "$checker" "$bad_single_wrong" --expect-single-chunk 45 \
    > "$tmp/bad-single-wrong.log" 2>&1; then
  echo "checker accepted wrong chunk row with --expect-single-chunk" >&2
  exit 1
fi
grep -q "expected only K26 chunk 045" "$tmp/bad-single-wrong.log"

if "$checker" "$single_chunk" --expect-single-chunk nope \
    > "$tmp/bad-single-option.log" 2>&1; then
  echo "checker accepted nonnumeric --expect-single-chunk" >&2
  exit 1
fi
grep -q -- "--expect-single-chunk must be a nonnegative integer" \
  "$tmp/bad-single-option.log"

echo "remote K26 timing artifact checker self-test PASS"
