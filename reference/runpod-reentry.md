# One-hour Runpod reentry

Mode: `static-annulus`. Use the project GPU skill and the selected frozen
Runpod bundle in the existing broad runner. Scientific gates are unchanged.
This adapter is operator-side lifecycle plumbing, not a scientific runner.

## Authorized limits and preparation

One GPU in COMMUNITY and one in SECURE; $1.50 default forecast allocation across
both; one shared 60-minute clock from the first create POST. On September 17
the user broadened eligible hardware from RTX 4090 to a suitable NVIDIA
alternative costing at most $2/GPU-hour. The total budget remains separately
authorized: `--budget` is a limit, not permission to spend it. No replacement
Pods, automatic creation retry, or reset clock. Terminate
even when evidence collection is incomplete. The guard begins termination at
minute 56 to reserve four minutes for provider confirmation. It continues
cleanup attempts and emits DEADLINE_EXCEEDED if provider/local failure defeats
the hour. A local guard cannot provide a hard dollar cap or survive its host
being unavailable.

Before spending, refresh official v2 catalog availability/pricing, confirm
funding, pin and inspect the actual development image (CUDA compiler and SSH
startup), prepare exact source and dependency packet hashes, and run local
adapter/runner tests. Payloads must use an image digest, one exact supported GPU,
explicit cloud, `startSsh:true`, `ports:["22/tcp"]`, at least 10GB container
disk, and `mounts:{"persistent":{"size":40,"path":"/workspace"}}`.
No templates or independent network volumes. `env` may contain only public
SSH keys (`PUBLIC_KEY`/`SSH_PUBLIC_KEY`), never credentials. Do not include
secrets in startup commands either. Schema-2 plans permit
`gpu.minRamPerGpu` >=52GB; prefer more RAM when placement allows it. Schema-1
campaigns retain their >=64GB filter. Decimal placement GB is not available
GiB, and a filter does not establish capacity.
On-host checks still require >=48GiB effective available RAM, >=15GiB disk,
one actual idle explicitly selected GPU, at least 23000MiB VRAM and working
tools. Never weaken those gates. Supported CUDA 12.4 alternatives are L40/L40S
and RTX6000 Ada (`sm_89`); RTX3090/Ti, A40 and RTXA6000 (`sm_86`); and the
listed A100 PCIe/SXM4 variants (`sm_80`). Use exact model names from live CLI
help and catalog; do not infer a Blackwell-compatible build from newer drivers.
Pass `--expected-gpu 'EXACT MODEL'` to the broad runner. It checks hardware
before building and binds profile identity to the selected architecture.
Different GPU models confound a pure Community-versus-Secure speed comparison;
report hardware-qualified observations, not a cloud-only speed ranking.

## Operator CLI

All paths below are explicit absolute paths substituted by the operator.
Inject RUNPOD_API_KEY only into the local operator environment through the
existing secure store. Do not put it on a command line or transfer it remotely.
Use an existing private, writable campaign directory.

```sh
python3 -B verification/postflight/runpod_adapter.py plan \
  --state /ABS/campaign.json \
  --community-payload /ABS/community.json --secure-payload /ABS/secure.json \
  --community-hourly 0.34 --secure-hourly 0.74 --extra-reserve 0.20
```

Those prices are examples, not fresh quotes. Each hourly input is a conservative
upper bound for its selected Pod's running charges. The explicit extra reserve
must cover storage/transfer and other fees not in those quotes; minimum $0.10.
The one-hour sum plus reserve must fit the authorized budget ($1.50 by default).
The API's returned `cost` is also
checked against its planned rate; an excess triggers guard cleanup. This is
forecast containment, not authoritative invoicing.

Start the guard in durable LOCAL tmux (or another independently supervised
operator process), with output redirected to the private campaign log:

```sh
python3 -B verification/postflight/runpod_adapter.py guard --state /ABS/campaign.json
```

Require ARMED, a live PID, and a healthy error-free inventory reconciliation
within 30 seconds (`last_success`), as well as a fresh heartbeat, before
creation. An HTTP403/502 or any reconciliation error blocks creation even if
the heartbeat is current or an earlier inventory check succeeded. Initial
errors never emit ARMED; a later successful check can arm the guard. The
guard watches the campaign file before the first Pod exists. It reconciles
pending creates after controller failure and learns newly returned IDs.
API errors never disable deadline cleanup attempts. Requests identify this
client as `gaussian-moat-runpod/1`; a public-schema HTTP200 does not establish
authenticated API health. If live behavior disagrees with these gates, verify
the exact launched script path/SHA before trusting an earlier ARMED log.

```sh
python3 -B verification/postflight/runpod_adapter.py create --state /ABS/campaign.json --cloud COMMUNITY
python3 -B verification/postflight/runpod_adapter.py create --state /ABS/campaign.json --cloud SECURE
python3 -B verification/postflight/runpod_adapter.py reconcile --state /ABS/campaign.json
python3 -B verification/postflight/runpod_adapter.py inspect --state /ABS/campaign.json
```

Creation saves and fsyncs its intent/T0 before the single POST. An ambiguous
attempt stays PENDING; do not invoke another POST, rewrite the state,
or re-plan to obtain a fresh attempt. Reconcile paginated inventory. Multiple
matching names or identity mismatches block mutation of the questionable
resource. An unresolved empty inventory is not proof that no Pod was created.
HTTP400 is retained as REJECTED with scrubbed problem fields. Only after the
operator reviews that failure as a capacity refusal may it explicitly invoke
`create --state /ABS/campaign.json --cloud COMMUNITY --retry-rejected-ram64`
(or SECURE). This permits one 128-to-64GB retry, after full paginated inventory
confirms no exact-name Pod and no ID was returned. It preserves the original
request/hash/error in attempt history and the original T0/budget. Other
HTTP/transport failures cannot use this path. Creation remains limited to the
original first five minutes; no automatic RAM relaxation is implemented.

New schema-2 plans also permit a reviewed alternative through
`create --state /ABS/campaign.json --cloud SECURE --retry-payload /ABS/alternative.json --retry-hourly 0.54`.
The quote is all-in running cost; independently check GPU compute is <=$2/hour.
This requires definitive HTTP400, no allocated ID, and no matching Pod in the
full inventory. Only GPU model, RAM filter and data-center selection may change;
image/storage/SSH remain fixed. At most four explicit requests per cloud, and
the original T0 and total budget survive. A PENDING target can never be retried.
In schema 2, a PENDING peer cloud does not block the independent target's first
request or reviewed HTTP400 retry: that target must still be PLANNED or
definitively REJECTED with no ID and no exact-name inventory match. Schema 1
still blocks creation while either cloud has an ambiguous pending request.
Every request, hash and quote is retained. A successfully allocated Pod is not
eligible for replacement through this path. Schema-1 campaigns retain their
original 4090-only contract. Prepare alternatives before starting the clock.

The read-only `inspect` prints saved state; `reconcile` refreshes it from API.
Only use its validated `ssh.host`, `ssh.port`, `ssh.username` after RUNNING.
Basic proxy SSH is interactive-only; direct SSH is mandatory for scp/rsync.
Pin the observed SSH host key in a per-campaign known-hosts file. Do not execute
an upstream command string. A generic NVIDIA CUDA image needs a tested sshd
bootstrap; `startSsh` only injects keys for images honoring its convention.

## Source, workload, and harvest

Reuse the source packet procedure in `k36-vast-reentry.md`: complete clean
tracked clone including .git, pinned SHA, archive SHA256 checked on both ends,
fresh destination, `--no-same-owner`, ownership/HEAD/clean-tree checks. Keep
builds/results outside source. Record actual image, GPU UUID/model, driver,
compiler, build flags and binary hashes. Prepare Python >=3.11 with mpmath1.3.0
environment and verified optional JSON source before starting selected builds.
The separately reviewed `verification/postflight/runpod_bootstrap.sh` provides
the project's host/bootstrap checks using Python 3.11 and a pinned uv binary;
inspect its live interface before use. Default cutoffs remain original minute
10 for bootstrap and minute20 for initial builds. Without an explicit bounded
repair override, a fresh build after minute20 must stop. Later reserve remains
available for collection or transfer repairs.

For a reviewed operational repair, the broad runner accepts two optional flags
only with `--bundle runpod`:

- `--repair-build-seconds N` accepts 1..300 seconds from this runner's start,
  including host checks, recovery drill, build and tests. It replaces the
  default build cutoff for this attempt and is capped by the original absolute
  science deadline. It does not extend bootstrap's minute-10 cutoff.
- `--lower-moat-timeout-seconds N` accepts 1..900 seconds and replaces only the
  `k36-lower-moat/audit` execution cap (default 420 seconds). It leaves geometry,
  command flags, evidence requirements and other row caps unchanged. Admission
  still reserves checker time within the original science deadline.

Neither flag is automatic. Record the repair reason, failed attempt path,
exact source SHA and packet hash, and explicitly selected flag values before
launch; preserve the failed evidence and use a fresh attempt/output directory.
Review `plan` with those same flags and unchanged absolute campaign/seal
deadlines. The plan and result record `operational_overrides`; execution also
records the effective repair build deadline. Preserve source identity checks,
math, geometry, and all scientific acceptance gates. These allowances consume
remaining time; they neither establish a general GPU speed expectation nor
authorize implicit cap growth or repeated allowance resets. Science still ends
at original minute48, sealing at minute56, and rental cleanup retains the
original one-hour deadline and guard.

A later explicitly authorized fresh window may use cumulative schema3:
`plan --budget 6 --prior-spend 0.15 --extra-reserve 0.90 ...`.
Supplying `--prior-spend` opts into cumulative accounting; prior charges,
both new full-hour quotes and reserve must fit the total. These values are
examples from a specific authorization, not permission for future spending.
Schema1/2 plans retain their earlier limits. Schema3 permits higher hourly
quotes only within its saved cumulative budget; it does not reset an old
campaign or enable retrying a PENDING create. Keep any old unresolved intent
and guard separate, reserve its exposure, and record explicit authorization
for replacement Pods/new time window. Empty inventory alone does not resolve
that old intent. A genuinely late creation timestamp can require manual
exact-resource reconciliation because the old identity window is bounded.

Supported Hopper alternatives are exact `NVIDIA H100 NVL`, `NVIDIA H100 PCIe`
and `NVIDIA H100 80GB HBM3`, compiled natively for `sm_90` with the pinned CUDA
12.4 toolchain; actual host build/test success remains mandatory. For the
fresh missing-coverage pass, the Runpod bundle runs positive K36 first, then
lower K36 and the unchanged K34/K32 core. Earlier immutable bundles retain
their original order. Use the explicit lower-audit allowance when planned
from the observed 3090 timing; it does not change the scientific command.

Noninteractive SSH can omit `/usr/local/cuda/bin` even when CUDA 12.4 is
installed. Bootstrap now prefixes the image's trusted CUDA/NVIDIA directories
before checking tools. A separate SSH/tmux launch does not inherit bootstrap's
environment: explicitly export
`PATH="/usr/local/cuda/bin:/usr/local/nvidia/bin:$PATH"` in the runner's launch
shell too, before invoking Python/uv. Retain the extracted uv tool directory
in PATH when using that binary. If bootstrap fails before source extraction,
the same attempt may retry after fixing PATH only if the original minute-10
deadline and all fresh-destination/hash checks still pass; do not reset its
clock or overwrite an already extracted checkout.

Pass the original shared absolute clock to the Runpod-enabled broad runner;
do not use the old full-hour-after-bootstrap invocation. Follow its frozen
case plan and scheduling/collection cutoffs. Observe its existing events,
resources and row evidence; continuously mirror closed files. Preserve failed
attempts. A process timeout never changes the rental deadline.

Verify final archive SHA256 and internal SHA256SUMS locally. A partial archive
is not a successful transfer; retain raw mirrored evidence and label gaps.
Complete early cleanup as soon as evidence is collected:

```sh
python3 -B verification/postflight/runpod_adapter.py cleanup --state /ABS/campaign.json
```

Cleanup rechecks exact ID/name/cloud/image/GPU/time identity and terminates
only campaign Pods, then requires authenticated GET404 plus absence from full
inventory. HTTP204 alone is insufficient. EXITED means stopped compute, but
retains chargeable volume storage; the final target is TERMINATED. Terminating
deletes local persistent storage, including unharvested artifacts. Independent
network volumes are forbidden here, so there is no such residual storage.
API/auth/rate-limit failures never count as absence. Keep the guard alive
until cleanup is confirmed; report residual resources and actual billing.

## Local verification and contract sources

```sh
python3 -B -m unittest discover -s verification/postflight -p 'test_runpod_adapter.py'
```

Tests use fake HTTP/time only. Mock success proves lifecycle logic, not
available capacity, live image behavior, or scientific GPU evidence.

Contracts: [v2 OpenAPI](https://api.runpod.io/v2/openapi.json),
[SSH](https://docs.runpod.io/pods/configuration/use-ssh),
[storage](https://docs.runpod.io/pods/storage/types). The Vast guard must not
be substituted: Runpod IDs, SSH fields, lifecycle states and cleanup differ.

## Historical initial-attempt checkpoint — September 17, 2026

Local verification passed 29 adapter tests and 50 broad/K36 runner tests.
Authenticated inventory/catalog/guard requests succeeded with the explicit
client identifier; Python's default identifier was rejected with HTTP403.
The existing guard correctly refused to arm during API failure. Its clock
rollback/restart behavior was independently corrected and regression-tested.

Both Community and Secure rejected single-4090 placement at 128GB, then at
64GB host RAM, with definitive HTTP400 capacity errors. Every retry preserved
the original campaign clock and rejected-request history. No Pod ID was issued.
Post-attempt inventory and network volumes were empty, with zero recorded spend.
This demonstrates API/placement handling, not live cleanup of an allocated Pod.

No remote bootstrap, CUDA build, scientific case, sample/certificate check,
resource profile or artifact transfer ran. Those remain unvalidated host gates.
Do not call the recipe fully battle-tested or the experiment complete. Current
catalog availability must be checked again, and matching placement must succeed
without weakening the effective-memory requirement or resetting an existing
attempt's clock. Once an attempt's create window expires, a new rental attempt
requires an explicit fresh-window decision rather than editing its state.

## Flexible-GPU checkpoint — September 17, 2026

A later authorized campaign allocated one Community RTX 3090, compiled
`sm_86`, and passed the unchanged effective-memory gate (57.42 GiB available).
An initial lower-K36 audit timed out at 420 seconds. A separately hashed fresh
attempt used the explicit 300-second build / 900-second lower-audit repair
allowances and completed the same lower geometry in 561.5 seconds. No scientific
implementation or acceptance gate changed. The original hour was preserved.

Seven of eight Community core executions completed: lower K36 full ingest plus
512-sample agreement, K32/K34 audits and both timing pairs. K36 positive lacked
its full remaining reservation; all optional rows stayed blocked. Expected
nonsquare-boundary rejection grades were retained. A Secure create returned
HTTP500 without an ID and was not retried; repeated inventory remained empty
for that slot. This is partial execution, not two-cloud validation.

Both attempt archives and their 280/405 internal hashes were verified locally.
The exact Community Pod was terminated; authenticated GET404, empty complete
Pod inventory and empty network-volume inventory confirmed known-resource
cleanup. The unresolved Secure intent remains watched independently.

Operational lessons: calibrate allowances before rental for the selected GPU;
capture actual power limits/throttle flags without changing host settings;
and do not infer campaign completion from low VRAM. Dispatch buffers are freed
between batches, while CPU sampling/composition continues. Final profiles and
samples appear only near campaign completion; sparse stage progress remains
unimplemented. Single paired timings are observations, not controlled cloud
benchmarks. After the status-history clarity fix, 99 local tests pass.

## Premium-host operational observations — September 17, 2026

Source `59c23d6` exercised successful native builds on Community `NVIDIA H100
NVL` (`sm_90`) and Secure `NVIDIA A100-SXM4-80GB` (`sm_80`). K36 build logs
recorded 24.8 and 98.3 seconds respectively. These are host/setup observations,
not a GPU or cloud speed ranking: CPU allocation, compilation, setup and CPU
composition/sampling also affect elapsed time. A higher rental price does not
establish faster end-to-end execution. Static-annulus geometry, sample/cert
requirements and canonical verification grades remain unchanged.

Bootstrap's `BOOTSTRAP_READY` and generic `plan` establish setup readiness;
they do not select the actual GPU or authorize execution caps. Review a plan
with the same `--expected-gpu`, explicit allowances and absolute deadlines as
the intended `execute` invocation. In deployed `59c23d6`, the nested
`planned-manifest.json` retained default `cuda_arch:89` despite correct native
build selection. Distinguish that metadata defect from bootstrap's generic
readiness plan: inspect the selected plan's top-level GPU/architecture,
`gpu-identity.json`, configure/build commands and emitted profiles to establish
what was selected and actually exercised.
The follow-up runner correction binds both serialized manifests to the selected
architecture; regressions cover H100, A100 and the default4090. All105 local
adapter/broad/K36 tests pass. It does not rewrite the deployed59c23d6 evidence.

Observers must handle cgroup v1 as well as v2. These hosts exposed memory
through `memory.usage_in_bytes`, `memory.limit_in_bytes` and `memory.failcnt`
under `/sys/fs/cgroup/memory`. An absent v2 `memory.current`/`memory.events`
reading is missing telemetry, not zero usage or proof of unlimited RAM. Keep
the independent >=48GiB effective-available-memory admission gate.

SSH/rsync mirroring can fail transiently while the durable tmux workload
continues. Mark local observations stale, check process/event progress when
connectivity returns, and resume collection independently; do not restart
compute or its clock merely to repair a transfer. Successful later mirroring
does not replace final archive/hash verification. These observations alone
do not establish complete scientific coverage, final harvest or rental cleanup.

The A100 completed all required rows, then exhausted the default 180-second
optional build-and-test allowance during K26. Its last test had only 0.695 s
left; the exact same binary passed separately in 0.82 s under its normal
90-second cap. Preserve the failed attempt; a passing isolated test neither
rewrites it nor supplies the unrun K26/K40 scientific rows. For a future
reviewed slow-host run, `--optional-build-seconds 300` explicitly reserves a
larger shared build/test allowance before admission and records the override.
The default remains 180 s; campaign and checker reservations and the original
absolute cutoff still apply. This repair is locally tested, not a claim of a
second complete A100 GPU run.

Do not read the adapter's legacy `gpu_memory_gb` field as physical VRAM: it
copies provider `gpu.memory`, which reported 150/251 here, matching allocated
host-memory limits rather than the 95,830/81,920 MiB visible devices. Use
`gpu-identity.json`/`nvidia-smi` for device memory and the independent cgroup
admission check for usable host RAM.
