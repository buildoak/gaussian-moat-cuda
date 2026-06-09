#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: test_vast_sidecar_smoke_guard.sh GUARD" >&2
  exit 2
fi

guard="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"

cat > "$tmp/bin/vastai" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
echo "$*" >> "$VAST_MOCK_LOG"
if [[ "$1" == "search" && "$2" == "offers" ]]; then
  if [[ "${VAST_MOCK_NO_OFFERS:-0}" == "1" ]]; then
    echo '[]'
  elif [[ "${VAST_MOCK_CAPPED_EMPTY_BROAD_OFFERS:-0}" == "1" && "$*" == *"dph<="* ]]; then
    echo '[]'
  elif [[ "${VAST_MOCK_CAPPED_EMPTY_BROAD_OFFERS:-0}" == "1" ]]; then
    echo '[{"id":34567,"dph_total":0.43,"host_id":999},{"id":45678,"dph_total":0.51,"host_id":111}]'
  else
    echo '[{"id":12345,"dph_total":0.29,"host_id":777},{"id":23456,"dph_total":0.31,"host_id":888}]'
  fi
  exit 0
fi
if [[ "$1" == "create" && "$2" == "instance" ]]; then
  if [[ "${VAST_MOCK_CREATE_FALSE_FIRST:-0}" == "1" && "$3" == "12345" ]]; then
    echo "{'success': False, 'new_contract': 90001, 'instance_api_key': 'secret-a'}"
  elif [[ "$3" == "12345" ]]; then
    echo "{'success': True, 'new_contract': 90001, 'instance_api_key': 'secret-a'}"
  elif [[ "$3" == "23456" ]]; then
    echo "{'success': True, 'new_contract': 90002, 'instance_api_key': 'secret-b'}"
  else
    echo "unexpected offer id: $3" >&2
    exit 98
  fi
  exit 0
fi
if [[ "$1" == "show" && "$2" == "instances" ]]; then
  if [[ "${VAST_MOCK_LIVE_OVER_CAP:-0}" == "1" ]]; then
    echo '[{"id":90001,"dph_total":0.43,"cur_state":"loading","intended_status":"running","actual_status":null},{"id":90002,"dph_total":0.31,"cur_state":"loading","intended_status":"running","actual_status":null}]'
  elif [[ "${VAST_MOCK_LIVE_TOTAL_HOUR_OVER_CAP:-0}" == "1" ]]; then
    echo '[{"id":90001,"totalHour":0.43,"cur_state":"loading","intended_status":"running","actual_status":null},{"id":90002,"dph_total":0.31,"cur_state":"loading","intended_status":"running","actual_status":null}]'
  elif [[ "${VAST_MOCK_SSH_READY:-0}" == "1" ]]; then
    echo '[{"id":90001,"dph_total":0.29,"cur_state":"running","intended_status":"running","actual_status":null,"ssh_host":"ssh.example.test","ssh_port":2222},{"id":90002,"dph_total":0.31,"cur_state":"loading","intended_status":"running","actual_status":null}]'
  else
    echo '[{"id":90001,"dph_total":0.29,"cur_state":"loading","intended_status":"running","actual_status":null},{"id":90002,"dph_total":0.31,"cur_state":"loading","intended_status":"running","actual_status":null}]'
  fi
  exit 0
fi
if [[ "$1" == "destroy" && "$2" == "instance" ]]; then
  echo "destroying instance $3."
  exit 0
fi
echo "unexpected vastai call: $*" >&2
exit 97
SH
chmod +x "$tmp/bin/vastai"

cat > "$tmp/bin/ssh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
echo "$*" >> "$SSH_MOCK_LOG"
echo "SSH_READY"
echo "mock-host"
SH
chmod +x "$tmp/bin/ssh"
export SSH_MOCK_LOG="$tmp/ssh.log"

export VAST_MOCK_LOG="$tmp/vast.log"
PATH="$tmp/bin:$PATH" "$guard" \
  --run-remote-smoke \
  --destroy-on-exit \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --image local/test:cuda \
  --direct-ssh \
  > "$tmp/dry-run.log"

grep -q 'QUALIFYING_OFFER id=12345 host_id=777 dph=0.29' "$tmp/dry-run.log"
grep -q 'vastai create instance 12345 --image local/test:cuda --disk 40 --ssh --direct' \
  "$tmp/dry-run.log"
grep -q 'ONE_SHOT_REMOTE_SMOKE:' "$tmp/dry-run.log"
grep -q -- '--run-remote-smoke' "$tmp/dry-run.log"
grep -q -- '--destroy-on-exit' "$tmp/dry-run.log"
grep -q -- '--image local/test:cuda' "$tmp/dry-run.log"
grep -q -- '--direct-ssh' "$tmp/dry-run.log"
grep -q -- '--max-create-attempts 1' "$tmp/dry-run.log"
grep -q -- '--wait-ssh-seconds 600' "$tmp/dry-run.log"
grep -q 'ACCEPTANCE_CHECK:' "$tmp/dry-run.log"
grep -q 'DRY_RUN_ONLY' "$tmp/dry-run.log"
grep -q '^search offers ' "$VAST_MOCK_LOG"
if grep -q '^create instance ' "$VAST_MOCK_LOG"; then
  echo "dry-run unexpectedly created a Vast instance" >&2
  exit 1
fi

: > "$VAST_MOCK_LOG"
mkdir -p "$tmp/resume-seed"
echo "old-provenance" > "$tmp/resume-seed/deployed_source.txt"
echo "seed live handoff" > "$tmp/resume-seed/k26-continuation-chunk-004.live-handoff.txt"
PATH="$tmp/bin:$PATH" "$guard" \
  --run-k26-timing-probe \
  --destroy-on-exit \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --k26-timeout-seconds 1200 \
  --k26-max-runtime-seconds 18000 \
  --k26-tileop-threads 6 \
  --k26-resume-seed-dir "$tmp/resume-seed" \
  --k26-resume-live-handoff k26-continuation-chunk-004.live-handoff.txt \
  > "$tmp/dry-run-k26-timing.log"
grep -q 'QUALIFYING_OFFER id=12345 host_id=777 dph=0.29' \
  "$tmp/dry-run-k26-timing.log"
grep -q 'K26_RETRY_ROBUSTNESS ssh_timeout_destroy=on post_run_auto_destroy=off' \
  "$tmp/dry-run-k26-timing.log"
grep -q 'K26_FAILURE_LEDGER_RECOMMENDED tiles-maxxing/lb-source-propagation/artifacts/k26-vast-failure-ledger.tsv' \
  "$tmp/dry-run-k26-timing.log"
grep -q 'REMOTE_K26_TIMING_PROBE:' "$tmp/dry-run-k26-timing.log"
grep -q -- '--run-k26-timing-probe' "$tmp/dry-run-k26-timing.log"
grep -q -- '--chunk-bands 1' "$tmp/dry-run-k26-timing.log"
grep -q -- '--k26-timing-chunk-bands 1' "$tmp/dry-run-k26-timing.log"
grep -q -- '--timeout-seconds 1200' "$tmp/dry-run-k26-timing.log"
grep -q -- '--max-runtime-seconds 18000' "$tmp/dry-run-k26-timing.log"
grep -q -- '--k26-timeout-seconds 1200' "$tmp/dry-run-k26-timing.log"
grep -q -- '--k26-max-runtime-seconds 18000' "$tmp/dry-run-k26-timing.log"
grep -q -- '--tileop-threads 6' "$tmp/dry-run-k26-timing.log"
grep -q -- '--k26-tileop-threads 6' "$tmp/dry-run-k26-timing.log"
grep -q -- '--destroy-on-ssh-timeout' "$tmp/dry-run-k26-timing.log"
grep -q -- '--max-create-attempts 3' "$tmp/dry-run-k26-timing.log"
grep -q -- '--failure-ledger tiles-maxxing/lb-source-propagation/artifacts/k26-vast-failure-ledger.tsv' \
  "$tmp/dry-run-k26-timing.log"
if grep 'ONE_SHOT_REMOTE_K26_TIMING_PROBE:' -A1 "$tmp/dry-run-k26-timing.log" |
    grep -q -- '--destroy-on-exit'; then
  echo "K26 timing one-shot should not use post-run --destroy-on-exit" >&2
  exit 1
fi
grep -q -- '--deployed-head ' "$tmp/dry-run-k26-timing.log"
grep -q -- '--deployed-branch ' "$tmp/dry-run-k26-timing.log"
grep -q -- "--k26-resume-seed-dir $tmp/resume-seed" \
  "$tmp/dry-run-k26-timing.log"
grep -q -- '--k26-resume-live-handoff k26-continuation-chunk-004.live-handoff.txt' \
  "$tmp/dry-run-k26-timing.log"
grep -q -- '--resume-live-handoff /workspace/lb-source-k26-timing-probe/k26-continuation-chunk-004.live-handoff.txt' \
  "$tmp/dry-run-k26-timing.log"
grep -q "tar -czf - -C $tmp/resume-seed ." \
  "$tmp/dry-run-k26-timing.log"
grep -q 'resume_seed_deployed_source.txt' "$tmp/dry-run-k26-timing.log"
grep -q 'resume_seed_artifacts.sha256' "$tmp/dry-run-k26-timing.log"
grep -q 'deployed_source_status.txt' "$tmp/dry-run-k26-timing.log"
grep -q 'deployed_source_diff.patch' "$tmp/dry-run-k26-timing.log"
grep -q 'deployed_source_untracked.sha256' "$tmp/dry-run-k26-timing.log"
seed_line="$(grep -n "tar -czf - -C $tmp/resume-seed ." \
  "$tmp/dry-run-k26-timing.log" | cut -d: -f1)"
fresh_provenance_line="$(grep -n 'deployed_source.txt' \
  "$tmp/dry-run-k26-timing.log" | tail -n 1 | cut -d: -f1)"
if (( seed_line >= fresh_provenance_line )); then
  echo "K26 resume seed should be uploaded before fresh deployed_source.txt is written" >&2
  exit 1
fi
grep -q 'DRY_RUN_ONLY' "$tmp/dry-run-k26-timing.log"
if grep -q '^create instance ' "$VAST_MOCK_LOG"; then
  echo "K26 timing dry-run unexpectedly created a Vast instance" >&2
  exit 1
fi

: > "$VAST_MOCK_LOG"
if PATH="$tmp/bin:$PATH" "$guard" \
    --run-k26-timing-probe \
    --destroy-on-exit \
    --max-dph 0.37 \
    --max-budget 1.50 \
    --k-sq 26 \
    --k26-resume-seed-dir "$tmp/resume-seed" \
    --k26-resume-live-handoff k26-continuation-chunk-999.live-handoff.txt \
    > "$tmp/missing-resume-live-handoff.log" 2>&1; then
  echo "guard accepted missing K26 resume live handoff" >&2
  exit 1
fi
grep -q -- '--k26-resume-live-handoff not found under seed dir' \
  "$tmp/missing-resume-live-handoff.log"
if grep -q '^search offers ' "$VAST_MOCK_LOG"; then
  echo "missing resume live handoff validation unexpectedly searched Vast offers" >&2
  exit 1
fi

: > "$VAST_MOCK_LOG"
if PATH="$tmp/bin:$PATH" "$guard" \
    --run-k26-timing-probe \
    --destroy-on-exit \
    --max-dph 0.37 \
    --max-budget 1.50 \
    --k-sq 26 \
    --pull-dir "$tmp/resume-seed/pull" \
    --k26-resume-seed-dir "$tmp/resume-seed" \
    > "$tmp/seed-pull-overlap.log" 2>&1; then
  echo "guard accepted overlapping K26 resume seed and pull dirs" >&2
  exit 1
fi
grep -q -- '--pull-dir must not be equal to or under --k26-resume-seed-dir' \
  "$tmp/seed-pull-overlap.log"
if grep -q '^search offers ' "$VAST_MOCK_LOG"; then
  echo "overlap validation unexpectedly searched Vast offers" >&2
  exit 1
fi

: > "$VAST_MOCK_LOG"
mkdir -p "$tmp/non-git-source"
(
  cd "$tmp/non-git-source"
  PATH="$tmp/bin:$PATH" "$guard" \
    --max-dph 0.37 \
    --max-budget 1.50 \
    --k-sq 26 \
    > "$tmp/non-git-dry-run.log"
)
grep -q 'LOCAL_SOURCE branch=unknown head=unknown k_sq=26' \
  "$tmp/non-git-dry-run.log"
grep -q 'DRY_RUN_ONLY' "$tmp/non-git-dry-run.log"

: > "$VAST_MOCK_LOG"
PATH="$tmp/bin:$PATH" "$guard" \
  --exclude-offer-id 12345 \
  --exclude-host-id 777 \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  > "$tmp/excluded.log"
grep -q 'QUALIFYING_OFFER id=23456 host_id=888 dph=0.31' "$tmp/excluded.log"
grep -q 'EXCLUDED_OFFER_IDS 12345' "$tmp/excluded.log"
grep -q 'EXCLUDED_HOST_IDS 777' "$tmp/excluded.log"
grep -q -- '--exclude-offer-id 12345' "$tmp/excluded.log"
grep -q -- '--exclude-host-id 777' "$tmp/excluded.log"

: > "$VAST_MOCK_LOG"
if PATH="$tmp/bin:$PATH" VAST_MOCK_NO_OFFERS=1 "$guard" \
    --max-dph 0.37 \
    --max-budget 1.50 \
    --k-sq 26 \
    > "$tmp/no-offer.log" 2>&1; then
  echo "guard accepted an empty offer list" >&2
  exit 1
fi
grep -q 'NO_QUALIFYING_OFFER' "$tmp/no-offer.log"
grep -q '^search offers ' "$VAST_MOCK_LOG"

: > "$VAST_MOCK_LOG"
rm -f "$tmp/no-offer-market.tsv"
if PATH="$tmp/bin:$PATH" VAST_MOCK_CAPPED_EMPTY_BROAD_OFFERS=1 "$guard" \
    --failure-ledger "$tmp/no-offer-market.tsv" \
    --max-dph 0.37 \
    --max-budget 1.50 \
    --k-sq 26 \
    > "$tmp/no-offer-market.log" 2>&1; then
  echo "guard accepted an over-cap market as qualifying" >&2
  exit 1
fi
grep -q 'NO_QUALIFYING_OFFER_MARKET nearest_offer_id=34567 nearest_host_id=999 nearest_dph=0.4300 nearest_over_cap_by=0.0600' \
  "$tmp/no-offer-market.log"
grep -q 'nearest_offer_id=34567 nearest_host_id=999 nearest_dph=0.4300 nearest_over_cap_by=0.0600' \
  "$tmp/no-offer-market.tsv"
grep -q 'reason=no_qualifying_offer offer_id=unknown host_id=unknown instance_id=unknown' \
  "$tmp/no-offer-market.tsv"

: > "$VAST_MOCK_LOG"
rm -f "$tmp/no-offer-failures.tsv"
if PATH="$tmp/bin:$PATH" VAST_MOCK_NO_OFFERS=1 "$guard" \
    --failure-ledger "$tmp/no-offer-failures.tsv" \
    --max-dph 0.37 \
    --max-budget 1.50 \
    --k-sq 26 \
    > "$tmp/no-offer-ledger.log" 2>&1; then
  echo "guard accepted an empty offer list with failure ledger" >&2
  exit 1
fi
grep -q 'reason=no_qualifying_offer offer_id=unknown host_id=unknown instance_id=unknown' \
  "$tmp/no-offer-failures.tsv"
PATH="$tmp/bin:$PATH" "$guard" \
  --failure-ledger "$tmp/no-offer-failures.tsv" \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  > "$tmp/no-offer-ledger-reused.log"
grep -q 'QUALIFYING_OFFER id=12345 host_id=777 dph=0.29' \
  "$tmp/no-offer-ledger-reused.log"
grep -q "FAILURE_LEDGER $tmp/no-offer-failures.tsv" \
  "$tmp/no-offer-ledger-reused.log"

: > "$VAST_MOCK_LOG"
cat > "$tmp/failures.tsv" <<'EOF'
timestamp_utc=2026-05-23T00:00:00Z reason=ssh_timeout offer_id=12345 host_id=777 instance_id=90001 branch=test head=test
EOF
PATH="$tmp/bin:$PATH" "$guard" \
  --failure-ledger "$tmp/failures.tsv" \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  > "$tmp/ledger-excluded.log"
grep -q 'QUALIFYING_OFFER id=23456 host_id=888 dph=0.31' "$tmp/ledger-excluded.log"
grep -q "FAILURE_LEDGER $tmp/failures.tsv" "$tmp/ledger-excluded.log"
grep -q 'EXCLUDED_OFFER_IDS 12345' "$tmp/ledger-excluded.log"
grep -q 'EXCLUDED_HOST_IDS 777' "$tmp/ledger-excluded.log"

: > "$VAST_MOCK_LOG"
set +e
PATH="$tmp/bin:$PATH" "$guard" \
  --execute \
  --run-remote-smoke \
  --destroy-on-exit \
  --max-create-attempts 2 \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --wait-ssh-seconds 1 \
  --ssh-poll-seconds 1 \
  > "$tmp/retry.log" 2>&1
retry_status="$?"
set -e
if [[ "$retry_status" != "5" ]]; then
  echo "expected retry run to exit with SSH timeout status 5, got $retry_status" >&2
  cat "$tmp/retry.log" >&2
  exit 1
fi
grep -q 'RETRYING_AFTER_SSH_TIMEOUT offer_id=12345 next_attempt=2' "$tmp/retry.log"
grep -q 'EXCLUDED_OFFER_IDS 12345' "$tmp/retry.log"
grep -q 'EXCLUDED_HOST_IDS 777' "$tmp/retry.log"
grep -q '^create instance 12345 ' "$VAST_MOCK_LOG"
grep -q '^create instance 23456 ' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90001 -y' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90002 -y' "$VAST_MOCK_LOG"

: > "$VAST_MOCK_LOG"
set +e
rm -f "$tmp/k26-retry-failures.tsv"
PATH="$tmp/bin:$PATH" "$guard" \
  --execute \
  --run-k26-timing-probe \
  --destroy-on-ssh-timeout \
  --failure-ledger "$tmp/k26-retry-failures.tsv" \
  --max-create-attempts 2 \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --wait-ssh-seconds 1 \
  --ssh-poll-seconds 1 \
  > "$tmp/k26-retry-destroy-unready-only.log" 2>&1
k26_retry_status="$?"
set -e
if [[ "$k26_retry_status" != "5" ]]; then
  echo "expected K26 destroy-on-ssh-timeout retry to exit with SSH timeout status 5, got $k26_retry_status" >&2
  cat "$tmp/k26-retry-destroy-unready-only.log" >&2
  exit 1
fi
grep -q 'RETRYING_AFTER_SSH_TIMEOUT offer_id=12345 next_attempt=2' \
  "$tmp/k26-retry-destroy-unready-only.log"
grep -q 'DESTROYING_UNREADY_INSTANCE id=90001' \
  "$tmp/k26-retry-destroy-unready-only.log"
grep -q 'DESTROYING_UNREADY_INSTANCE id=90002' \
  "$tmp/k26-retry-destroy-unready-only.log"
grep -q 'reason=ssh_timeout offer_id=12345 host_id=777 instance_id=90001' \
  "$tmp/k26-retry-failures.tsv"
grep -q 'reason=ssh_timeout offer_id=23456 host_id=888 instance_id=90002' \
  "$tmp/k26-retry-failures.tsv"
grep -q '^create instance 12345 ' "$VAST_MOCK_LOG"
grep -q '^create instance 23456 ' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90001 -y' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90002 -y' "$VAST_MOCK_LOG"

: > "$VAST_MOCK_LOG"
: > "$SSH_MOCK_LOG"
PATH="$tmp/bin:$PATH" VAST_MOCK_SSH_READY=1 "$guard" \
  --execute \
  --destroy-on-exit \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --wait-ssh-seconds 1 \
  --ssh-poll-seconds 1 \
  > "$tmp/ssh-ready-empty-field.log" 2>&1
grep -q 'SSH_PROBE id=90001 state=running intended=running actual=unknown host=ssh.example.test port=2222' \
  "$tmp/ssh-ready-empty-field.log"
grep -q 'SSH_READY id=90001 host=ssh.example.test port=2222' \
  "$tmp/ssh-ready-empty-field.log"
grep -q 'Instance creation requested.' "$tmp/ssh-ready-empty-field.log"
grep -q -- '-p 2222 root@ssh.example.test' "$SSH_MOCK_LOG"
grep -q '^destroy instance 90001 -y' "$VAST_MOCK_LOG"

: > "$VAST_MOCK_LOG"
: > "$SSH_MOCK_LOG"
PATH="$tmp/bin:$PATH" VAST_MOCK_SSH_READY=1 "$guard" \
  --execute \
  --destroy-on-ssh-timeout \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --wait-ssh-seconds 1 \
  --ssh-poll-seconds 1 \
  > "$tmp/ssh-ready-destroy-on-timeout-only.log" 2>&1
grep -q 'SSH_READY id=90001 host=ssh.example.test port=2222' \
  "$tmp/ssh-ready-destroy-on-timeout-only.log"
grep -q 'Instance creation requested.' \
  "$tmp/ssh-ready-destroy-on-timeout-only.log"
grep -q -- '-p 2222 root@ssh.example.test' "$SSH_MOCK_LOG"
if grep -q '^destroy instance 90001 -y' "$VAST_MOCK_LOG"; then
  echo "--destroy-on-ssh-timeout destroyed an SSH-ready instance" >&2
  exit 1
fi

: > "$VAST_MOCK_LOG"
live_over_cap_status=0
rm -f "$tmp/live-over-cap-failures.tsv"
PATH="$tmp/bin:$PATH" VAST_MOCK_LIVE_OVER_CAP=1 "$guard" \
  --execute \
  --run-remote-smoke \
  --destroy-on-exit \
  --failure-ledger "$tmp/live-over-cap-failures.tsv" \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --wait-ssh-seconds 1 \
  --ssh-poll-seconds 1 \
  > "$tmp/live-over-cap.log" 2>&1 || live_over_cap_status="$?"
if [[ "${live_over_cap_status:-}" != "6" ]]; then
  echo "expected live over-cap run to exit with status 6, got ${live_over_cap_status:-0}" >&2
  cat "$tmp/live-over-cap.log" >&2
  exit 1
fi
grep -q 'QUALIFYING_OFFER id=12345 host_id=777 dph=0.29' "$tmp/live-over-cap.log"
grep -q 'LIVE_PRICE_OVER_CAP id=90001 field=dph_total live_dph=0.4300 max_dph=0.3700' "$tmp/live-over-cap.log"
grep -q 'DESTROYING_LIVE_PRICE_REJECTED_INSTANCE id=90001' "$tmp/live-over-cap.log"
grep -q 'reason=live_price_over_cap offer_id=12345 host_id=777 instance_id=90001' \
  "$tmp/live-over-cap-failures.tsv"
grep -q 'live_price_field=dph_total live_dph=0.43 max_dph=0.37' \
  "$tmp/live-over-cap-failures.tsv"
grep -q '^create instance 12345 ' "$VAST_MOCK_LOG"
grep -q '^show instances --raw' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90001 -y' "$VAST_MOCK_LOG"
if grep -q '^ssh ' "$VAST_MOCK_LOG"; then
  echo "live over-cap run unexpectedly reached SSH/deploy" >&2
  exit 1
fi
if grep -q '^create instance 23456 ' "$VAST_MOCK_LOG"; then
  echo "live over-cap run unexpectedly retried another offer" >&2
  exit 1
fi

: > "$VAST_MOCK_LOG"
live_over_cap_retry_status=0
rm -f "$tmp/live-over-cap-retry-failures.tsv"
PATH="$tmp/bin:$PATH" VAST_MOCK_LIVE_OVER_CAP=1 "$guard" \
  --execute \
  --run-remote-smoke \
  --destroy-on-exit \
  --failure-ledger "$tmp/live-over-cap-retry-failures.tsv" \
  --max-create-attempts 2 \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --wait-ssh-seconds 1 \
  --ssh-poll-seconds 1 \
  > "$tmp/live-over-cap-retry.log" 2>&1 || live_over_cap_retry_status="$?"
if [[ "${live_over_cap_retry_status:-}" != "5" ]]; then
  echo "expected live over-cap retry run to end with SSH timeout status 5, got ${live_over_cap_retry_status:-0}" >&2
  cat "$tmp/live-over-cap-retry.log" >&2
  exit 1
fi
grep -q 'RETRYING_AFTER_LIVE_PRICE_REJECT offer_id=12345 next_attempt=2 host_id=777' \
  "$tmp/live-over-cap-retry.log"
grep -q 'EXCLUDED_OFFER_IDS 12345' "$tmp/live-over-cap-retry.log"
grep -q 'EXCLUDED_HOST_IDS 777' "$tmp/live-over-cap-retry.log"
grep -q 'reason=live_price_over_cap offer_id=12345 host_id=777 instance_id=90001' \
  "$tmp/live-over-cap-retry-failures.tsv"
grep -q 'reason=ssh_timeout offer_id=23456 host_id=888 instance_id=90002' \
  "$tmp/live-over-cap-retry-failures.tsv"
grep -q '^create instance 12345 ' "$VAST_MOCK_LOG"
grep -q '^create instance 23456 ' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90001 -y' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90002 -y' "$VAST_MOCK_LOG"

: > "$VAST_MOCK_LOG"
live_over_cap_no_destroy_status=0
rm -f "$tmp/live-over-cap-no-destroy-failures.tsv"
PATH="$tmp/bin:$PATH" VAST_MOCK_LIVE_TOTAL_HOUR_OVER_CAP=1 "$guard" \
  --execute \
  --run-remote-smoke \
  --failure-ledger "$tmp/live-over-cap-no-destroy-failures.tsv" \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --wait-ssh-seconds 1 \
  --ssh-poll-seconds 1 \
  > "$tmp/live-over-cap-no-destroy.log" 2>&1 || live_over_cap_no_destroy_status="$?"
if [[ "${live_over_cap_no_destroy_status:-}" != "6" ]]; then
  echo "expected live over-cap no-destroy run to exit with status 6, got ${live_over_cap_no_destroy_status:-0}" >&2
  cat "$tmp/live-over-cap-no-destroy.log" >&2
  exit 1
fi
grep -q 'LIVE_PRICE_OVER_CAP id=90001 field=totalHour live_dph=0.4300 max_dph=0.3700' \
  "$tmp/live-over-cap-no-destroy.log"
grep -q 'DESTROYING_LIVE_PRICE_REJECTED_INSTANCE id=90001' \
  "$tmp/live-over-cap-no-destroy.log"
grep -q 'reason=live_price_over_cap offer_id=12345 host_id=777 instance_id=90001' \
  "$tmp/live-over-cap-no-destroy-failures.tsv"
grep -q 'live_price_field=totalHour live_dph=0.43 max_dph=0.37' \
  "$tmp/live-over-cap-no-destroy-failures.tsv"
grep -q '^create instance 12345 ' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90001 -y' "$VAST_MOCK_LOG"
if grep -q '^ssh ' "$VAST_MOCK_LOG"; then
  echo "live over-cap no-destroy run unexpectedly reached SSH/deploy" >&2
  exit 1
fi

: > "$VAST_MOCK_LOG"
create_failure_status=0
rm -f "$tmp/create-failures.tsv"
PATH="$tmp/bin:$PATH" VAST_MOCK_CREATE_FALSE_FIRST=1 "$guard" \
  --execute \
  --run-remote-smoke \
  --destroy-on-exit \
  --failure-ledger "$tmp/create-failures.tsv" \
  --max-create-attempts 2 \
  --max-dph 0.37 \
  --max-budget 1.50 \
  --k-sq 26 \
  --wait-ssh-seconds 1 \
  --ssh-poll-seconds 1 \
  > "$tmp/create-failure-retry.log" 2>&1 || create_failure_status="$?"
if [[ "${create_failure_status:-}" != "5" ]]; then
  echo "expected create-failure retry run to end with SSH timeout status 5, got ${create_failure_status:-0}" >&2
  cat "$tmp/create-failure-retry.log" >&2
  exit 1
fi
grep -q 'CREATE_REPORTED_FAILURE id=90001 offer_id=12345' "$tmp/create-failure-retry.log"
grep -q 'RETRYING_AFTER_CREATE_FAILURE offer_id=12345 next_attempt=2' "$tmp/create-failure-retry.log"
grep -q 'EXCLUDED_OFFER_IDS 12345' "$tmp/create-failure-retry.log"
grep -q 'EXCLUDED_HOST_IDS 777' "$tmp/create-failure-retry.log"
grep -q 'reason=create_reported_failure offer_id=12345 host_id=777 instance_id=90001' "$tmp/create-failures.tsv"
grep -q 'reason=ssh_timeout offer_id=23456 host_id=888 instance_id=90002' "$tmp/create-failures.tsv"
grep -q '^create instance 12345 ' "$VAST_MOCK_LOG"
grep -q '^create instance 23456 ' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90001 -y' "$VAST_MOCK_LOG"
grep -q '^destroy instance 90002 -y' "$VAST_MOCK_LOG"

echo "vast sidecar smoke guard self-test PASS"
