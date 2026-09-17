# One-hour Runpod reentry

Mode: `static-annulus`. Use the project GPU skill and the selected frozen
Runpod bundle in the existing broad runner. Scientific gates are unchanged.
This adapter is operator-side lifecycle plumbing, not a scientific runner.

## Authorized limits and preparation

One RTX 4090 in COMMUNITY and one in SECURE; $1.50 forecast allocation across
both; one shared 60-minute clock from the first create POST. No replacement
Pods, automatic creation retry, GPU substitution, or reset clock. Terminate
even when evidence collection is incomplete. The guard begins termination at
minute 56 to reserve four minutes for provider confirmation. It continues
cleanup attempts and emits DEADLINE_EXCEEDED if provider/local failure defeats
the hour. A local guard cannot provide a hard dollar cap or survive its host
being unavailable.

Before spending, refresh official v2 catalog availability/pricing, confirm
funding, pin and inspect the actual development image (CUDA compiler and SSH
startup), prepare exact source and dependency packet hashes, and run local
adapter/runner tests. Payloads must use an image digest, one exact RTX 4090,
explicit cloud, `startSsh:true`, `ports:["22/tcp"]`, at least 10GB container
disk, and `mounts:{"persistent":{"size":40,"path":"/workspace"}}`.
No templates or independent network volumes. `env` may contain only public
SSH keys (`PUBLIC_KEY`/`SSH_PUBLIC_KEY`), never credentials. Do not include
secrets in startup commands either. Prefer `gpu.minRamPerGpu:128`; 64GB is an
allowed placement filter if needed, but a filter does not establish capacity.
On-host checks still require >=48GiB effective available RAM, >=15GiB disk,
one actual idle RTX 4090, 24GB VRAM and working tools. Never weaken those gates.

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
The one-hour sum plus reserve must fit $1.50. The API's returned `cost` is also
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
inspect its live interface before use. Bootstrap is bounded by original minute
10; initial builds by minute20. A fresh-build repair after that cutoff must stop
rather than reset the clock. Later reserve remains available for collection or
transfer repairs.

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

## Live validation checkpoint — September 17, 2026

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
