# K26 Remote Smoke Gate - 2026-06-09

## Scope

Remote preflight for the `sqrt(26)` LB source-origin campaign, grounded in:

- [K26 source-origin execution goal](./k26-source-origin-execution-goal-20260609.md)
- [K26 Tsuchimura readiness](./k26-tsuchimura-readiness.md)
- [Remote smoke script](../scripts/remote_sidecar_smoke.sh)
- [Vast smoke guard](../scripts/vast_sidecar_smoke_guard.sh)
- [Remote smoke artifact checker](../scripts/check_remote_smoke_artifacts.sh)

This was a non-claim smoke gate only. It was not a `sqrt(26)` source/origin
run and not a moat result.

## Instance

- Vast instance: `40218010`
- Offer: `28758521`
- Host: `53225`
- GPU: RTX 4090, 24 GB VRAM
- Driver/CUDA reported by `nvidia-smi`: `565.77` / `12.7`
- Deployed local head: `f44adc1`
- Deployed local branch: `goal/lb-resumable-band-code-alignment`
- Pulled artifacts:
  `../artifacts/vast-smoke-pull-20260609T083856Z/`

The instance was destroyed after artifact pull and local artifact acceptance.
`vastai show instances --raw` returned `[]` after destroy.

## Evidence

- Remote sidecar CTest: `41/41` passed.
- Remote independent verification CTest: `101/101` passed.
- Remote status: `REMOTE_SIDECAR_SMOKE_PASS`.
- Local pulled-artifact acceptance:
  `REMOTE_SIDECAR_SMOKE_ARTIFACTS_PASS`.
- Vast wrapper acceptance: `REMOTE_VAST_SMOKE_PASS`.

Key artifact files:

- `../artifacts/vast-smoke-pull-20260609T083856Z/status.txt`
- `../artifacts/vast-smoke-pull-20260609T083856Z/ctest.log`
- `../artifacts/vast-smoke-pull-20260609T083856Z/verification-ctest.log`
- `../artifacts/vast-smoke-pull-20260609T083856Z/deployed_source.txt`
- `../artifacts/vast-smoke-pull-20260609T083856Z/environment.txt`
- `../artifacts/vast-smoke-pull-20260609T083856Z/k26_source_run_contract.json`
- `../artifacts/vast-smoke-pull-20260609T083856Z/k26_execution_plan.json`
- `../artifacts/vast-smoke-pull-20260609T083856Z/k26_bz_schedule_check.json`

## Waiver Recorded

The stale `check_phase1_local_gates.sh` diff-scope guard did not produce
`PHASE1_LOCAL_GATES_PASS` because it compares against historical branch state.
This was waived for the paid smoke gate because fresh local verification had
already passed:

- `verification/`: `101/101` passed.
- `lb-source-propagation/`: `41/41` passed.
- Remote smoke repeated both suites successfully on the deployed commit.

## K26 Diagnostic Decision

K26 diagnostic was not started on this instance.

Reason: after creation, Vast reported `dph_total=0.3803703703703704`, including
disk cost. That exceeds the current xhigh/goalside paid-run condition of
`< 0.37 USD/hour`, even though the base GPU price was below the wrapper's
selection cap.

A follow-up market check found:

- `RTX 4090`, `num_gpus=1`, `reliability>=0.95`, `disk_space>=40`
- qualifying offers with `dph_total <= 0.37`: `0`

Follow-up guard hardening:

- `bb4fc81` makes `vast_sidecar_smoke_guard.sh` verify the live created
  instance total price before SSH/deploy/smoke/K26.
- If the live price cannot be verified or exceeds `--max-dph`, the wrapper
  records the failure and destroys the just-created instance before exit.

Next paid K26 attempt must either:

1. wait for an offer whose `dph_total <= 0.37`, or
2. explicitly revise the goal budget/price cap before rental.

Claim-grade promotion remains blocked unless the full proof gates in the goal
file pass.
