---
name: gaussian-moat-gpu
description: Prepare, run, observe, and harvest Gaussian moat CUDA experiments on Runpod or other SSH-accessible GPU hosts, preserving this repository's evidence grades and bounded compute budget.
---

# Gaussian moat GPU experiments

One project workflow, not a provider framework. Choose the available CLI, API,
SSH, or already-connected MCP that fits the task. No plugin, global skill pack,
automatic tool upgrades, or serverless conversion is required.

## Start with the experiment

Read [AGENTS.md](../../../AGENTS.md), declare the campaign mode, and state the
question, exact cases, expected observations, and acceptance gate. Ordinary
batch work is `static-annulus`; do not add source/origin machinery implicitly.

- [Experiment contract](../../../reference/experiment-contract.md): reporting,
  instrumentation, and implementation checks.
- [Verification spine](../../../reference/current-verification-spine.md): current
  acceptance gates and status vocabulary, not permission to strengthen claims.
- [Broad reentry](../../../reference/vast-broad-reentry.md): existing K26–K40
  bundle, build/test hazards, deadlines, observation files, and collection.
- [K36 reentry](../../../reference/k36-vast-reentry.md): smaller reproduction
  workflow, source packaging, bootstrap, and host checks.
- [Runpod reentry](../../../reference/runpod-reentry.md): direct v2 lifecycle
  adapter, guarded creation, selective shared-clock bundle and current live
  validation limits. Read this before Runpod execution; catalog stock does not
  establish a host meeting the RAM filter.

Read the runbook that matches the task; reuse its runner instead of inventing
another harness. Historical rental authorizations, offers, budgets, image pins,
and case selections are context, not authorization or universal defaults.
The runners' current `--help` and non-mutating `plan` output own their options:
[broad_reentry.py](../../../verification/postflight/broad_reentry.py) and
[k36_reentry.py](../../../verification/postflight/k36_reentry.py).

## Provider and host

For Runpod, consult [official documentation](https://docs.runpod.io/) and
[runpodctl documentation](https://docs.runpod.io/runpodctl/overview) when choosing
authentication or concrete commands; check the installed tool's live help.
CLI/API credentials, if needed, stay in the operator's secure credential store
or injected environment, never the repo, prompts, logs, or uploaded packet.
SSH and scp/rsync are sufficient for workload execution and transfer on Runpod,
Vast, Lambda, or another suitable host; adapt provider lifecycle commands only.

Before spending, resolve an authorized total budget across attempts, runtime
deadline including bootstrap/collection, and exact-resource cleanup plan.
Compare current compute plus storage/transfer costs. GPU VRAM and effective
host RAM are different: the earlier RTX 4090 + 128 GB RAM choice meant host RAM,
not 128 GB VRAM, and is not a permanent hardware mandate. Check the selected
runner's actual requirements, cgroup limits, disk, driver, and CUDA toolchain.

Record the unique resource label/ID and create-request time. If creation times
out or returns ambiguous state, reconcile inventory before retrying creation.
Arm a provider-appropriate rental deadline before workload launch; a process
timeout does not end billing. Do not reuse the Vast-only guard on Runpod.

## Execute, observe, preserve

Deploy a clean, exact source SHA and verify the transferred packet hash. Record
image identity, build flags, binary hashes, and actual GPU/driver/tool versions.
Keep outputs outside the checkout; run remotely in tmux or an equivalent durable
session. Use fresh per-attempt directories and preserve failed attempts.

Watch progress and produced/ingested tiles, early-exit state, overflow/BZ status,
host RSS, GPU utilization/VRAM, stage timings, and remaining rental time. Capture
commands, stdout/stderr, profiles, manifests, samples, certificates, verifier
reports, and observed failures. Use the runbook's existing event/resource files;
add profiling only when it answers a question within the budget.

Keep execution outcome, test coverage, and scientific evidence separate:
CPU-only or partial-GPU tests are not full GPU parity; sample agreement is not
an exhaustive proof. `MOAT` requires full ingest; a sampled audit is not
`MOAT_PROOF_PASS`. A checked band-to-band SPAN is not automatically an
origin-connected path or a path outside both circles. Preserve canonical grades
and rejection reasons; do not weaken gates or change geometry to obtain PASS.

Harvest incrementally, verify the final archive/checksums locally, and report
each case's verdict, evidence grade, coverage gaps, costs, and next question.
Then perform the authorized lifecycle action on the exact resource and verify
its provider state. Stopping may leave storage charges; destruction may erase
uncollected evidence. Report remaining resources explicitly.
