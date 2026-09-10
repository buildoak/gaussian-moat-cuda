# Bounded K36 re-entry experiment

Mode: `static-annulus`. This is a small diagnostic/reproduction campaign,
not a new mathematical claim. Scientific geometry and kernels remain unchanged.
Read `experiment-contract.md` and `current-verification-spine.md` for evidence
semantics. The runner contains known orchestration risks without redesigning
the existing acceptance system.

## Question and gate

Can a fresh source-bound CUDA build reproduce a known crossing and two wider
full-ingest negative observations, with independently checked evidence?

| K | Inner radius | Outer radius | Expected observation |
|---:|---:|---:|---|
| 36 | 80000000 | 80015782 | SPANNING, with coordinate certificate |
| 36 | 80000000 | 80017000 | MOAT, with full-ingest sample audit |
| 36 | 80000000 | 80020000 | MOAT, with full-ingest sample audit |

Expectations identify regressions; they never justify editing output into a
PASS. Stop on the first unexpected verdict, timeout, memory threshold,
identity mismatch, missing artifact or independent-check failure. Preserve
that failure. Every scientific row uses full octant, no early exit, audit
telemetry and 512 manifested samples. A sample-audited MOAT is not an
independent exhaustive negative certificate.

## Host and budget contract

Use an isolated standard 24 GB RTX 4090 (`sm_89`) with an x86-64 Linux host.
Request at least 64 GB host RAM and 40 GB disk; the runner must see at least
48 GiB effective available RAM after container/cgroup limits and 15 GiB free
disk. Start with four build jobs. The SPAN certificate is memory-intensive;
the recorded historical run does not establish a peak host-RAM bound.

Use a 60-minute pipeline deadline inside a 90-minute rental deadline, measured
from the create request, including image/setup time. Keep at least 15 minutes
for collection. The process RSS guard is soft and cannot prevent an
instantaneous allocation spike. Never use a small virtual-address limit for
CUDA. A process timeout does not stop rental billing.

Choose a concrete offer and total spending allowance before rental. Record
compute, requested-disk and both transfer rates. Refresh the offer immediately
before creation. Run the separate local rental deadline guard, then harvest
and checksum-verify results before authorized destruction. Stopping preserves
data and continues storage billing; destroying deletes remote data. API or
local-machine failure can prevent the deadline guard from stopping billing.

Create exactly one on-demand instance from the refreshed offer; do not use
automatic cheapest-offer launch or an interruptible bid. Record the create
request timestamp before invoking the CLI and retain its returned instance ID.

```bash
vastai create instance "$K36_OFFER_ID" --disk 40 --ssh --direct \
  --label "$K36_UNIQUE_LABEL" --cancel-unavail --raw \
  --image nvidia/cuda@sha256:5645fec64549cc35930eee9d85aafd2b0006c0c3f22632be5a1d85e2604e9749
```

Arm the guard locally, using the absolute create-request time plus 90 minutes.
Run the following command in a named local tmux session and require an `ARMED`
record before deployment; `NOOP` does not prove a new rental is guarded:

```bash
uv run tiles-maxxing/cuda-campaign-v2-sqrt-36/scripts/k36_vast_deadline_guard.py \
  --instance-id "$K36_INSTANCE_ID" --label "$K36_UNIQUE_LABEL" \
  --deadline-utc "$K36_ABSOLUTE_DEADLINE_UTC" \
  --log /ABSOLUTE/FRESH/guard.jsonl --execute
```

Omit `--execute` for a read-only identity check with a separate fresh log.
Restarting the guard must reuse the original deadline. Its bounded retries
can add approximately 190 seconds after that deadline; this is a containment
mechanism, not a provider-enforced dollar cap. It only stops the exact ID with
the expected unique label. It never destroys anything. The installed CLI must
not receive an explicit `--retry` option: the version checked during preparation
parses it incorrectly; the guard bounds CLI calls with subprocess timeouts.

Use the [documented instance states](https://docs.vast.ai/cli/reference/show-instances)
for confirmation. In particular, `exited` is not a confirmed stopped rental.
If startup, identity checks or guard arming fail, resolve the created rental
immediately rather than leaving it running during local debugging.

## Source and image

Pin the full 40-character commit SHA, use a clean checkout, and keep all build
and run outputs outside it. Include the whole current tracked tree: CUDA
CMake depends on both C++ and LB source directories. No ignored local evidence
or old build directory is needed.

A small deployment can be produced from a fresh local shallow clone:

```bash
git clone --no-local --depth 1 --branch experiment/k36-vast-reentry \
  file:///ABSOLUTE/LOCAL/REPO /FRESH/PACKAGE/source
git -C /FRESH/PACKAGE/source rev-parse HEAD
git -C /FRESH/PACKAGE/source status --porcelain=v1 --untracked-files=all
tar -C /FRESH/PACKAGE -czf /FRESH/PACKAGE/source.tar.gz source
```

Replace the explicit placeholders with resolved paths. Verify the source
archive hash after transfer. A normal clean clone of the same public commit
also works; no private Jenkins files or credentials belong on the rental.

The preparation checked the linux/amd64 image for
`nvidia/cuda:12.4.1-devel-ubuntu22.04` on 2026-09-10:

```text
nvidia/cuda@sha256:5645fec64549cc35930eee9d85aafd2b0006c0c3f22632be5a1d85e2604e9749
```

That is a development image, not proof that the host driver, permissions or
toolchain work. Check them at startup and preserve the actual image digest,
driver, compiler and GPU inventory in the evidence.

## Prepare dependencies on the new rental only

Bound this bootstrap to 15 minutes and save its output. Do not run these
installation commands on the coordinator Mac.

```bash
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  build-essential cmake git curl ca-certificates python3 time tmux
```

Install the pinned standalone uv binary in a fresh tools directory. The
release checksum below was checked during preparation:

```bash
mkdir -p /workspace/k36-tools
curl --fail --location --max-time 120 \
  https://github.com/astral-sh/uv/releases/download/0.10.4/uv-x86_64-unknown-linux-gnu.tar.gz \
  --output /workspace/k36-tools/uv.tar.gz
printf '%s  %s\n' \
  6b52a47358deea1c5e173278bf46b2b489747a59ae31f2a4362ed5c6c1c269f7 \
  /workspace/k36-tools/uv.tar.gz | sha256sum --check -
tar -xzf /workspace/k36-tools/uv.tar.gz -C /workspace/k36-tools
export PATH="/workspace/k36-tools/uv-x86_64-unknown-linux-gnu:$PATH"
```

Use Python 3.12 with `mpmath==1.3.0` through uv. The CMake BZ script declares
Python >=3.11, so Ubuntu 22.04's default Python alone is not the prepared
environment. Dependency resolution and toolchain output remain recorded
runtime facts, not an assertion of completely hermetic packaging.

## Plan and execute

The local plan command performs no cloud actions and emits commands as JSON:

```bash
python3 -B verification/postflight/k36_reentry.py plan \
  --source-sha FULL_40_CHARACTER_SHA --out /FRESH/RUN_DIRECTORY
```

On the rental, after source hash/HEAD verification, execute in a named tmux
session so a coordinator disconnect does not terminate the job:

```bash
uv run --no-project --python 3.12 --with mpmath==1.3.0 \
  python -B /workspace/source/verification/postflight/k36_reentry.py execute \
  --source-sha FULL_40_CHARACTER_SHA --out /workspace/k36-results
```

The output directory must not already exist. The program builds fresh CUDA
and independent-verifier binaries, checks the host and both CTest suites,
runs the tiny R100–500 certificate/sample smoke, then the bounded experiment.
Its help/JSON plan owns exact current options.
The host shell helper forwards the same interface if an existing prepared
interpreter is supplied through `REENTRY_PYTHON`.

Never interpret shell success alone as acceptance. The driver requires actual
checker success, exact evidence grades and expected artifacts. Save failures
even if the campaign crashes before writing its profile.

## Agent return and collection

Return: instance ID/label, source SHA, source-archive hash, GPU/driver/build
identity, exact commands, process status/peak memory/time, each row's verdict
and evidence grade, and the checksummed compact result archive. Distinguish
new GPU observations from mocked local preparation tests.

Copy the result archive and checksums off-host, verify locally, then inspect
the result JSON, process logs and independent checker reports. Hash agreement
proves transfer integrity, not scientific correctness. On failure, collect
available logs and report the exact stopped gate before retrying. No automatic
row expansion, second rental, paid retry or K40/K50 campaign is included.

Use the live instance ID and unique label for every stop/destroy operation.
Destroy only after collection is verified and that lifecycle action is
authorized. Do not let a running or stopped rental become forgotten storage.
