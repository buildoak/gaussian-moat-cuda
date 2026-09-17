#!/usr/bin/env bash
# Fresh-host setup only; no credentials or provider lifecycle actions.
set -euo pipefail
# Noninteractive SSH may omit the pinned image's CUDA/NVIDIA tool directories.
export PATH="/usr/local/cuda/bin:/usr/local/nvidia/bin:${PATH:-/usr/bin:/bin}"
if [[ $# != 5 ]]; then
  echo 'usage: bash runpod_bootstrap.sh SOURCE_SHA SOURCE_ARCHIVE_SHA JSON_ARCHIVE_SHA CAMPAIGN_DEADLINE_UTC SEAL_DEADLINE_UTC' >&2
  exit 2
fi
source_sha=$1
source_archive_sha=$2
json_archive_sha=$3
campaign_deadline=$4
seal_deadline=$5
[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]]
[[ $source_sha =~ ^[0-9a-f]{40}$ ]]
[[ $source_archive_sha =~ ^[0-9a-f]{64}$ && $json_archive_sha =~ ^[0-9a-f]{64}$ ]]
# Include package/Python setup in the shared clock, not a fresh bootstrap hour.
if [[ ${RUNPOD_BOOTSTRAP_BOUNDED:-0} != 1 ]]; then
  setup_remaining=$(( $(date -u -d "$campaign_deadline" +%s) - 2280 - $(date -u +%s) - 5 ))
  (( setup_remaining > 0 )) || { echo 'Shared minute-10 bootstrap deadline exhausted' >&2; exit 1; }
  exec timeout --signal=TERM --kill-after=5s "${setup_remaining}s" \
    env RUNPOD_BOOTSTRAP_BOUNDED=1 bash "$0" "$@"
fi
test -d /workspace
test ! -e /workspace/source
test ! -L /workspace/source
test ! -e /workspace/json-source
test ! -L /workspace/json-source
printf '%s  %s\n' "$source_archive_sha" /workspace/source.tar.gz "$json_archive_sha" /workspace/json-source.tar.gz \
  6b52a47358deea1c5e173278bf46b2b489747a59ae31f2a4362ed5c6c1c269f7 /workspace/uv.tar.gz \
  | sha256sum --check --strict -
command -v nvcc
missing=0
for tool in g++ cmake git curl tmux rsync; do
  command -v "$tool" >/dev/null || missing=1
done
test -x /usr/bin/time || missing=1
if [[ $missing == 1 ]]; then
  timeout --signal=TERM --kill-after=5s 180s apt-get update
  timeout --signal=TERM --kill-after=5s 180s env DEBIAN_FRONTEND=noninteractive \
    apt-get install -y --no-install-recommends build-essential cmake git curl ca-certificates time tmux rsync
fi
tar --no-same-owner -xzf /workspace/source.tar.gz -C /workspace
tar --no-same-owner -xzf /workspace/json-source.tar.gz -C /workspace
mkdir /workspace/runpod-tools
tar --no-same-owner -xzf /workspace/uv.tar.gz -C /workspace/runpod-tools
test "$(stat -c %u /workspace/source/.git)" = "$(id -u)"
test "$(git -C /workspace/source rev-parse HEAD)" = "$source_sha"
test -z "$(git -C /workspace/source status --porcelain --untracked-files=all)"
export PATH="/workspace/runpod-tools/uv-x86_64-unknown-linux-gnu:$PATH"
uv --version
nvcc --version
cmake --version
uv run --no-project --python 3.11 --with mpmath==1.3.0 python -B \
  /workspace/source/verification/postflight/broad_reentry.py plan \
  --bundle runpod --campaign-deadline-utc "$campaign_deadline" --seal-deadline-utc "$seal_deadline" \
  --source-sha "$source_sha" --json-source /workspace/json-source --out /workspace/runs/attempt-1
echo 'BOOTSTRAP_READY: launch execute separately in a durable session after checking host eligibility.'
