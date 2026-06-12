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

## K26 Frontier Continuation Diagnostics

Later on 2026-06-09 the trusted diagnostic frontier advanced to:

- Accepted seed artifact:
  `../artifacts/k26-diagnostic-vast-20260609T184050Z-frontier40/`
- Accepted handoff:
  `../artifacts/k26-diagnostic-vast-20260609T184050Z-frontier40/k26-continuation-chunk-040.live-handoff.txt`
- Handoff facts: `k_sq=26`, `cut_radius=344064`, `band_index=41`,
  `overflow_summary=none`, `carry_atoms=53609`.
- Local artifact checker:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`.

The next target band remains chunk `041`, radius interval
`344064 -> 352256`.

An attempted frontier41 run on instance `40293851` reached the correct remote
command and started tileop, but SSH closed during artifact pull. The instance
was destroyed, and the local artifact directory
`../artifacts/k26-diagnostic-vast-20260609T193203Z-frontier41/` is not accepted
evidence. Do not use it as a seed unless its artifact checker passes.

Two subsequent paid connectivity retries were infrastructure failures before
deploy or K26 execution:

- Instance `40295927`, offer `31475023`, host `53663`, live price
  `$0.2898/h`: SSH refused for the full `600s` readiness window, then the
  instance was manually destroyed.
- Instance `40297118`, offer `36590744`, host `70847`, live price
  `$0.3044/h`: SSH refused for the full `600s` readiness window, then the
  instance was manually destroyed.

A final direct-SSH attempt selected offer `28758521` on host `53225`, but the
created instance `40298659` had live total price `$0.3804/h`, above the
`$0.37/h` cap, and the wrapper destroyed it before SSH/deploy.

After cleanup, `vastai show instances --raw` returned `[]`.

Current safe state:

- Trusted frontier is still `band_index=41`, `cut_radius=344064`.
- Frontier41 has no accepted artifact yet.
- Next paid retry should exclude failed hosts `53663` and `70847`; prefer
  direct SSH only when the live total price remains under the active cap.
- Keep auto-destroy disabled for K26 diagnostic retries until pulled artifacts
  pass `check_remote_k26_timing_artifacts.sh`; destroy manually after
  acceptance or after deciding the remote state is not recoverable.

## 2026-06-12 Frontier45 Accepted Diagnostic Chunk

Chunk `045` was executed as a bounded diagnostic-only continuation from the
trusted frontier44 seed:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260609T225552Z-frontier44/`
- Pulled artifact:
  `../artifacts/k26-diagnostic-vast-20260612T1246Z-chunk045/`
- Vast instance: `40703823`, RTX 5090, live total price `$0.5556/h`.
- Mandatory xhigh pre-mortem/audit dispatch:
  `01KTXXDGG62CHSD91XDXM4JBGJ`.
- The audit blocked the original command because `--chunk-bands 1` did not
  guarantee exactly one chunk. Commit `3207153` added
  `--stop-after-chunks 1` and local checker enforcement
  `--expect-single-chunk 45`.
- Deployed provenance was recorded as base `37bef81` on branch
  `goal/lb-resumable-band-code-alignment` plus the bounded-chunk patch diff.
- Local pulled-artifact acceptance:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS` with `--expect-head 37bef81`,
  `--expect-branch goal/lb-resumable-band-code-alignment`, and
  `--expect-single-chunk 45`.

Run status:

- Remote wrapper status: `REMOTE_K26_TIMING_PROBE_PASS`.
- Bundle status:
  `K26_FULL_RUN_BUNDLE_BLOCKED_K26_CONTINUATION_CHUNK_045_RUNTIME_BUDGET_REJECT`.
- Ledger rows: exactly one, `chunk_index=45`, `chunk_id=045`.
- Radius interval: `376832 -> 385024`.
- Runtime: `309763 ms` for the chunk, `317 s` wrapper elapsed.
- Runtime-budget projection after this chunk:
  `38101 s`, over the active `14000 s` diagnostic budget.
- `tileop_overflows_total=0`.
- `accepted=true`, `reject=none`.
- `terminal_source_dead=false`, `has_source_carry=true`.
- `source_carry_atoms=45836`.

New trusted diagnostic frontier:

- Handoff:
  `../artifacts/k26-diagnostic-vast-20260612T1246Z-chunk045/k26-continuation-chunk-045.live-handoff.txt`
- Handoff facts: `k_sq=26`, `cut_radius=385024`, `carry_width=6`,
  `band_index=46`, `overflow_summary=none`, `carry_atoms=62217`.
- Handoff SHA-256:
  `29cebe9ac1af0121a37017bbe446eb9ffce792b2e2b73d8789af0a97ff189a40`.
- Chunk ledger SHA-256:
  `36bdd8ec5a41862fe26f0cca13039aa75902f90e4d80224c7bee56fcf30e2e0b`.

This remains `DIAGNOSTIC_NON_CLAIM` evidence only. It is not a source-dead
certificate and not a moat result.

## 2026-06-10 Retry Guard Hardening

Commit `72da549` hardened `vast_sidecar_smoke_guard.sh` for K26 continuation
retries:

- added `--destroy-on-ssh-timeout`;
- K26 one-shot dry-runs now recommend `--destroy-on-ssh-timeout` instead of
  post-run `--destroy-on-exit`;
- `--max-create-attempts > 1` is allowed with `--destroy-on-ssh-timeout`;
- create/SSH-readiness failures are cleaned up before retry, but a post-run
  pull/check failure keeps the instance alive for artifact recovery.

Focused local gate after the patch:

- `vast_sidecar_smoke_guard`: pass;
- `remote_k26_timing_probe`: pass;
- `remote_k26_timing_artifact_checker`: pass;
- `k26_full_run_harness`: pass;
- `k26_runtime_budget_checker`: pass.

The current durable failure ledger is:

- `../artifacts/k26-vast-failures-20260610.tsv`

It records failed hosts/offers `53663/31475023`, `70847/36590744`, and
`53225/28758521`.

A 2026-06-10 dry-run with direct SSH, the failure ledger, and
`--destroy-on-ssh-timeout` found no qualifying RTX 4090 under the active
`$0.37/h` cap. Nearest observed offer was `$0.4010/h`; no instance was rented.

Next paid retry, when the market is inside cap, should use the accepted
frontier40 seed and this shape:

```bash
tiles-maxxing/lb-source-propagation/scripts/vast_sidecar_smoke_guard.sh \
  --execute \
  --direct-ssh \
  --run-k26-timing-probe \
  --pull-dir tiles-maxxing/lb-source-propagation/artifacts/k26-diagnostic-vast-YYYYMMDDTHHMMSSZ-frontier41 \
  --k26-resume-seed-dir tiles-maxxing/lb-source-propagation/artifacts/k26-diagnostic-vast-20260609T184050Z-frontier40 \
  --k26-resume-live-handoff k26-continuation-chunk-040.live-handoff.txt \
  --k26-timing-chunk-bands 1 \
  --k26-timeout-seconds 1200 \
  --k26-max-runtime-seconds 14000 \
  --k26-tileop-threads 32 \
  --failure-ledger tiles-maxxing/lb-source-propagation/artifacts/k26-vast-failures-20260610.tsv \
  --destroy-on-ssh-timeout \
  --max-create-attempts 2 \
  --max-dph 0.37 \
  --max-budget 1.50
```

Do not add `--destroy-on-exit` to K26 diagnostic continuation retries unless
the artifact recovery policy is explicitly changed.

## 2026-06-10 Frontier41 Diagnostic Accepted

One paid diagnostic continuation retry was run after the focused local gate and
mandatory `gpt-5.5 xhigh` pre-mortem passed.

Run facts:

- Vast instance: `40300573`
- Offer: `39709814`
- Host: `47374`
- GPU: RTX 4090, 24 GB VRAM
- Driver/CUDA reported by `nvidia-smi`: `570.133.20` / `12.8`
- Live total price: `$0.3407/h`, below the `$0.37/h` cap
- Deployed local head: `72da549`
- Deployed local branch: `goal/lb-resumable-band-code-alignment`
- Pulled artifacts:
  `../artifacts/k26-diagnostic-vast-20260610T004500Z-frontier41/`

The instance was intentionally not destroyed by the wrapper after the run, so
artifacts could be recovered if pull/check failed. Pull and local acceptance
succeeded, then the instance was manually destroyed. `vastai show instances
--raw` returned `[]` after destroy.

Acceptance evidence:

- Local artifact checker:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Remote probe status:
  `REMOTE_K26_TIMING_PROBE_PASS`
- Harness status:
  `K26_FULL_RUN_BUNDLE_BLOCKED_K26_CONTINUATION_CHUNK_041_RUNTIME_BUDGET_REJECT`
- Expected non-claim label:
  `Non-claim: this is not SOURCE_DEAD_CERT and not a moat result.`

Chunk `041` result:

- `accepted=true`
- `r_start=344064`
- `r_final=352256`
- `bands_processed=1`
- `tileop_overflows=0`
- `terminal_source_dead=false`
- `has_source_carry=true`
- `source_carry_atoms=41327`
- `peak_rss_bytes=1126432768`
- `tileop_ms=384012`
- `total_ms=412604`

Output handoff:

- `k26-continuation-chunk-041.live-handoff.txt`
- `k_sq=26`
- `cut_radius=352256`
- `band_index=42`
- `overflow_summary=none`
- `carry_atoms=55700`

Runtime-budget status:

- `runtime_budget_completed_band_count=1`
- `runtime_budget_last_completed_r_outer=352256`
- `runtime_budget_projected_total_seconds=50751`
- `runtime_budget_margin_seconds=-36751`

Current safe state:

- Trusted frontier is now `band_index=42`, `cut_radius=352256`.
- Frontier41 is accepted as diagnostic/non-claim timing evidence only.
- Next paid continuation target is chunk `042`, starting from
  `k26-continuation-chunk-041.live-handoff.txt`.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is still required before the next
  4090 run.

## 2026-06-10 Frontier42 Diagnostic Accepted

One paid diagnostic continuation retry was run after the focused local gate and
mandatory `gpt-5.5 xhigh` pre-mortem passed.

Run facts:

- Vast instance: `40304740`
- Offer: `39709814`
- Host: `47374`
- GPU: RTX 4090, 24 GB VRAM
- Driver/CUDA reported by `nvidia-smi`: `570.133.20` / `12.8`
- Live total price: `$0.3407/h`, below the `$0.37/h` cap
- Deployed local head: `72da549`
- Deployed local branch: `goal/lb-resumable-band-code-alignment`
- Pulled artifacts:
  `../artifacts/k26-diagnostic-vast-20260610T013000Z-frontier42/`

The instance was intentionally not destroyed by the wrapper after the run, so
artifacts could be recovered if pull/check failed. Pull and local acceptance
succeeded, then the instance was manually destroyed. `vastai show instances
--raw` returned `[]` after destroy.

Acceptance evidence:

- Local artifact checker:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Remote probe status:
  `REMOTE_K26_TIMING_PROBE_PASS`
- Harness status:
  `K26_FULL_RUN_BUNDLE_BLOCKED_K26_CONTINUATION_CHUNK_042_RUNTIME_BUDGET_REJECT`
- Expected non-claim label:
  `Non-claim: this is not SOURCE_DEAD_CERT and not a moat result.`

Chunk `042` result:

- `accepted=true`
- `r_start=352256`
- `r_final=360448`
- `bands_processed=1`
- `tileop_overflows=0`
- `terminal_source_dead=false`
- `has_source_carry=true`
- `source_carry_atoms=41566`
- `peak_rss_bytes=1151741952`
- `tileop_ms=384621`
- `total_ms=413855`

Output handoff:

- `k26-continuation-chunk-042.live-handoff.txt`
- `k_sq=26`
- `cut_radius=360448`
- `band_index=43`
- `overflow_summary=none`
- `carry_atoms=55904`

Runtime-budget status:

- `runtime_budget_completed_band_count=1`
- `runtime_budget_last_completed_r_outer=360448`
- `runtime_budget_projected_total_seconds=50905`
- `runtime_budget_margin_seconds=-36905`

Current safe state:

- Trusted frontier is now `band_index=43`, `cut_radius=360448`.
- Frontier42 is accepted as diagnostic/non-claim timing evidence only.
- Next paid continuation target is chunk `043`, starting from
  `k26-continuation-chunk-042.live-handoff.txt`.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is still required before the next
  4090 run.

## 2026-06-10 Frontier43 Diagnostic Accepted

One paid diagnostic continuation retry was run after the focused local gate and
mandatory `gpt-5.5 xhigh` pre-mortem passed.

Run facts:

- Vast instance: `40309427`
- Offer: `39709814`
- Host: `47374`
- GPU: RTX 4090, 24 GB VRAM
- Driver/CUDA reported by `nvidia-smi`: `570.133.20` / `12.8`
- Live total price: `$0.3407/h`, below the `$0.37/h` cap
- Deployed local head: `72da549`
- Deployed local branch: `goal/lb-resumable-band-code-alignment`
- Pulled artifacts:
  `../artifacts/k26-diagnostic-vast-20260610T023000Z-frontier43/`

The instance was intentionally not destroyed by the wrapper after the run, so
artifacts could be recovered if pull/check failed. Pull and local acceptance
succeeded, then the instance was manually destroyed. `vastai show instances
--raw` returned `[]` after destroy.

Acceptance evidence:

- Local artifact checker:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Remote probe status:
  `REMOTE_K26_TIMING_PROBE_PASS`
- Harness status:
  `K26_FULL_RUN_BUNDLE_BLOCKED_K26_CONTINUATION_CHUNK_043_RUNTIME_BUDGET_REJECT`
- Expected non-claim label:
  `Non-claim: this is not SOURCE_DEAD_CERT and not a moat result.`

Chunk `043` result:

- `accepted=true`
- `r_start=360448`
- `r_final=368640`
- `bands_processed=1`
- `tileop_overflows=0`
- `terminal_source_dead=false`
- `has_source_carry=true`
- `source_carry_atoms=42906`
- `peak_rss_bytes=1182740480`
- `tileop_ms=392906`
- `total_ms=420835`

Output handoff:

- `k26-continuation-chunk-043.live-handoff.txt`
- `k_sq=26`
- `cut_radius=368640`
- `band_index=44`
- `overflow_summary=none`
- `carry_atoms=58266`

Runtime-budget status:

- `runtime_budget_completed_band_count=1`
- `runtime_budget_last_completed_r_outer=368640`
- `runtime_budget_projected_total_seconds=51763`
- `runtime_budget_margin_seconds=-37763`

Current safe state:

- Trusted frontier is now `band_index=44`, `cut_radius=368640`.
- Frontier43 is accepted as diagnostic/non-claim timing evidence only.
- Next paid continuation target is chunk `044`, starting from
  `k26-continuation-chunk-043.live-handoff.txt`.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is still required before the next
  4090 run.

## 2026-06-10 Frontier44 Attempt Market-Blocked

A fresh focused local gate and mandatory `gpt-5.5 xhigh` paid-run pre-mortem
passed for chunk `044`.

Pre-run evidence:

- Trusted seed:
  `../artifacts/k26-diagnostic-vast-20260610T023000Z-frontier43/`
- Accepted handoff:
  `k26-continuation-chunk-043.live-handoff.txt`
- Handoff facts: `k_sq=26`, `cut_radius=368640`, `band_index=44`,
  `overflow_summary=none`, `carry_atoms=58266`.
- Focused local gate:
  `vast_sidecar_smoke_guard`, `remote_k26_timing_probe`,
  `remote_k26_timing_artifact_checker`, `k26_full_run_harness`, and
  `k26_runtime_budget_checker` all passed.
- `git diff --check` passed.

The xhigh pre-mortem returned GO for exactly one paid diagnostic chunk044 retry,
but the paid wrapper did not rent an instance because no RTX 4090 offer
satisfied the active `$0.37/h` cap at execution time.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Nearest observed offer: `8932364`
- Nearest host: `1647`
- Nearest observed price: `$0.4010/h`
- Over cap by: `$0.0310/h`
- No instance was created.
- `vastai show instances --raw` returned `[]`.

Current safe state remains:

- Trusted frontier: `band_index=44`, `cut_radius=368640`.
- Next paid continuation target is still chunk `044`, starting from
  `k26-continuation-chunk-043.live-handoff.txt`.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is required again before the next
  paid attempt, because market state and source tree can change.

## 2026-06-10 Frontier44 Second Market Check

A later chunk `044` retry preparation revalidated the same trusted seed:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260610T023000Z-frontier43/`
- Handoff facts: `k_sq=26`, `cut_radius=368640`, `band_index=44`,
  `overflow_summary=none`, `carry_atoms=58266`.
- Local artifact checker:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Focused local gate:
  `vast_sidecar_smoke_guard`, `remote_k26_timing_probe`,
  `remote_k26_timing_artifact_checker`, `k26_full_run_harness`, and
  `k26_runtime_budget_checker` all passed.
- `git diff --check` passed.

The market remained above the active cap, so no xhigh paid-run pre-mortem was
needed and no rental was attempted.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Nearest observed offer: `7579559`
- Nearest host: `1647`
- Nearest observed price: `$0.4010/h`
- Over cap by: `$0.0310/h`
- No instance was created.
- `vastai show instances --raw` returned `[]`.

Current safe state remains unchanged:

- Trusted frontier: `band_index=44`, `cut_radius=368640`.
- Next paid continuation target is still chunk `044`, starting from
  `k26-continuation-chunk-043.live-handoff.txt`.

## 2026-06-10 Proof-Gate Hardening And Frontier44 Accepted Run

Before the paid run, the proof blockers received worker-backed review and a
clean provenance commit:

- `gpt-5.5 xhigh` audit `01KTQ7XHG21T2VE8PWB83ZE75X` found two gaps:
  terminal-ledger live handoff validation rejected TileOp port carry atoms, and
  hostile bridge rejection was not exercised through the runner.
- `gpt-5.5 high` verification worker `01KTQ818J6SVSJ9F212GS8E2JM` ran
  bounded local proof gates.
- `gpt-5.5 high` implementation worker `01KTQ836766VSB9B167QZHF3D8`
  committed `8181d70` (`Allow port carry while guarding claim bridge safety`).
- `gpt-5.5 xhigh` post-fix audit `01KTQ8EDCXQB16XWQWK5Y44QXP` returned
  `PASS` for diagnostic/non-claim use and accepted frontier43 resume under the
  patched code.
- Full local gates after the patch:
  `tiles-maxxing/lb-source-propagation/build` passed `43/43`, and
  `verification/build` passed `156/156`.
- Pre-run provenance was cleaned by commit `1f8f906`
  (`Harden K26 proof gates and remote ledger`), satisfying the paid-run
  pre-mortem warning against deploying an unpinned dirty tree.
- `gpt-5.5 xhigh` paid-run pre-mortem `01KTQ8KVQEE18ANPV6144SS6JD` returned
  `CONDITIONAL GO`; the dirty-tree condition was satisfied by `1f8f906`.

Paid diagnostic chunk `044` then ran on Vast:

- Offer: `39709814`
- Instance: `40314631`
- Host: `47374`
- Live price: `$0.3407/h`, below the active `$0.37/h` cap.
- Deployed source: `goal/lb-resumable-band-code-alignment` at `1f8f906`.
- Deployed tree was clean:
  `deployed_source_status.txt`, `deployed_source_diff.patch`, and
  `deployed_source_untracked.sha256` were all zero bytes.
- Artifact directory:
  `../artifacts/k26-diagnostic-vast-20260609T225552Z-frontier44/`
- Artifact checker:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Remote status:
  `REMOTE_K26_TIMING_PROBE_PASS`
- Harness status:
  `K26_FULL_RUN_BUNDLE_BLOCKED_K26_CONTINUATION_CHUNK_044_RUNTIME_BUDGET_REJECT`

Chunk `044` facts:

- `accepted=true`
- `r_start=368640`
- `r_final=376832`
- `tileop_overflows=0`
- `terminal_source_dead=false`
- `has_source_carry=true`
- `source_carry_atoms=43779`
- `claim_unbridged_unsafe_candidate_atoms=0`
- `peak_rss_bytes=1211822080`
- `tileop_ms=396960`
- `total_ms=436827`

Output handoff:

- `k26-continuation-chunk-044.live-handoff.txt`
- `k_sq=26`
- `cut_radius=376832`
- `band_index=45`
- `overflow_summary=none`
- `carry_atoms=59325`

Runtime-budget status:

- `runtime_budget_completed_band_count=1`
- `runtime_budget_last_completed_r_outer=376832`
- `runtime_budget_projected_total_seconds=52378`
- `runtime_budget_margin_seconds=-38378`

Instance teardown:

- `vastai destroy instance 40314631` was confirmed after local artifact
  acceptance.
- `vastai show instances --raw` returned `[]`.

Current safe state:

- Trusted frontier is now `band_index=45`, `cut_radius=376832`.
- Frontier44 is accepted as diagnostic/non-claim timing evidence only.
- Next paid continuation target is chunk `045`, starting from
  `k26-continuation-chunk-044.live-handoff.txt`.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is required before the next 4090
  run.

## 2026-06-10 Frontier45 SSH-Blocked Paid Attempt

Chunk `045` preparation revalidated frontier44 and found a capped market offer:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260609T225552Z-frontier44/`
- Local artifact checker for frontier44:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Handoff facts: `k_sq=26`, `cut_radius=376832`, `band_index=45`,
  `overflow_summary=none`, `carry_atoms=59325`.
- Current source before execution:
  `goal/lb-resumable-band-code-alignment` at `456846d`, clean worktree.
- Dry-run offer:
  `39709814`, host `47374`, `$0.3343/h`, below the active `$0.37/h` cap.
- Mandatory `gpt-5.5 xhigh` paid-run pre-mortem:
  `01KTQ9RHPTJ92Q18TAD9BFHYSQ`, status `PASS - GO`.

The paid run did not reach K26 execution. Both capped create attempts failed SSH
readiness and were destroyed by `--destroy-on-ssh-timeout`:

- Attempt 1:
  `offer_id=39709814`, `host_id=47374`, `instance_id=40316412`,
  `reason=ssh_timeout`, destroyed.
- Attempt 2:
  `offer_id=37372381`, `host_id=43746`, `instance_id=40317391`,
  `reason=ssh_timeout`, destroyed.
- Failure ledger:
  `../artifacts/k26-vast-failures-20260610.tsv`
- `vastai show instances --raw` returned `[]`.
- No frontier45 artifact bundle was produced.

Current safe state remains unchanged:

- Trusted frontier: `band_index=45`, `cut_radius=376832`.
- Next paid continuation target is still chunk `045`, starting from
  `k26-continuation-chunk-044.live-handoff.txt`.
- The failed offers/hosts are now in the dated failure ledger and should remain
  excluded on the next attempt.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is required before the next paid
  4090 run, because market state and source tree can change.

## 2026-06-10 Frontier45 Market Check After SSH Failures

Chunk `045` was checked again after the SSH-failed hosts/offers were recorded in
the dated failure ledger:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260609T225552Z-frontier44/`
- Local artifact checker for frontier44:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Handoff facts: `k_sq=26`, `cut_radius=376832`, `band_index=45`,
  `overflow_summary=none`, `carry_atoms=59325`.
- Current source:
  `goal/lb-resumable-band-code-alignment` at `3582265`, clean worktree.
- `vastai show instances --raw` returned `[]`.

The non-executing wrapper probe found no RTX 4090 offer satisfying the active
cap after applying the dated failure-ledger exclusions, so no rental was
attempted and no paid-run pre-mortem was needed.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Nearest observed offer: `36206422`
- Nearest host: `48012`
- Nearest observed price: `$0.3881/h`
- Over cap by: `$0.0181/h`

Current safe state remains unchanged:

- Trusted frontier: `band_index=45`, `cut_radius=376832`.
- Next paid continuation target is still chunk `045`, starting from
  `k26-continuation-chunk-044.live-handoff.txt`.
- Keep excluding the dated failure-ledger hosts/offers on the next attempt.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is required before the next paid
  4090 run.

## 2026-06-10 Frontier45 Fourth Market Check After SSH Failures

Chunk `045` was checked again with no live Vast instances and the dated failure
ledger applied:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260609T225552Z-frontier44/`
- Local artifact checker for frontier44:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Handoff facts: `k_sq=26`, `cut_radius=376832`, `band_index=45`,
  `overflow_summary=none`, `carry_atoms=59325`.
- Current source:
  `goal/lb-resumable-band-code-alignment` at `36a12b8`, clean worktree.
- `vastai show instances --raw` returned `[]`.

The non-executing wrapper probe found no RTX 4090 offer satisfying the active
cap, so no rental was attempted and no paid-run pre-mortem was needed.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Nearest observed offer: `8932035`
- Nearest host: `1647`
- Nearest observed price: `$0.4010/h`
- Over cap by: `$0.0310/h`

Current safe state remains unchanged:

- Trusted frontier: `band_index=45`, `cut_radius=376832`.
- Next paid continuation target is still chunk `045`, starting from
  `k26-continuation-chunk-044.live-handoff.txt`.
- Keep excluding the dated failure-ledger hosts/offers on the next attempt.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is required before the next paid
  4090 run.

## 2026-06-10 Frontier45 Third Market Check After SSH Failures

Chunk `045` was checked again with no live Vast instances and the dated failure
ledger applied:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260609T225552Z-frontier44/`
- Local artifact checker for frontier44:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Handoff facts: `k_sq=26`, `cut_radius=376832`, `band_index=45`,
  `overflow_summary=none`, `carry_atoms=59325`.
- Current source:
  `goal/lb-resumable-band-code-alignment` at `c0d9209`, clean worktree.
- `vastai show instances --raw` returned `[]`.

The non-executing wrapper probe found no RTX 4090 offer satisfying the active
cap, so no rental was attempted and no paid-run pre-mortem was needed.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Nearest observed offer: `7720145`
- Nearest host: `1647`
- Nearest observed price: `$0.4010/h`
- Over cap by: `$0.0310/h`

Current safe state remains unchanged:

- Trusted frontier: `band_index=45`, `cut_radius=376832`.
- Next paid continuation target is still chunk `045`, starting from
  `k26-continuation-chunk-044.live-handoff.txt`.
- Keep excluding the dated failure-ledger hosts/offers on the next attempt.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is required before the next paid
  4090 run.

## 2026-06-10 Frontier45 Second Market Check After SSH Failures

Chunk `045` was checked again with the dated failure ledger applied:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260609T225552Z-frontier44/`
- Local artifact checker for frontier44:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Handoff facts: `k_sq=26`, `cut_radius=376832`, `band_index=45`,
  `overflow_summary=none`, `carry_atoms=59325`.
- Current source:
  `goal/lb-resumable-band-code-alignment` at `031d3c5`, clean worktree.
- `vastai show instances --raw` returned `[]`.

The non-executing wrapper probe found no RTX 4090 offer satisfying the active
cap, so no rental was attempted and no paid-run pre-mortem was needed.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Nearest observed offer: `7720145`
- Nearest host: `1647`
- Nearest observed price: `$0.4010/h`
- Over cap by: `$0.0310/h`

Current safe state remains unchanged:

- Trusted frontier: `band_index=45`, `cut_radius=376832`.
- Next paid continuation target is still chunk `045`, starting from
  `k26-continuation-chunk-044.live-handoff.txt`.
- Keep excluding the dated failure-ledger hosts/offers on the next attempt.
- A fresh `gpt-5.5 xhigh` paid-run pre-mortem is required before the next paid
  4090 run.

## 2026-06-10 Frontier44 Third Market Check

Another chunk `044` preparation revalidated the same accepted frontier43 seed
and focused local gate:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260610T023000Z-frontier43/`
- Local artifact checker:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Handoff facts: `k_sq=26`, `cut_radius=368640`, `band_index=44`,
  `overflow_summary=none`, `carry_atoms=58266`.
- Focused local gate:
  `vast_sidecar_smoke_guard`, `remote_k26_timing_probe`,
  `remote_k26_timing_artifact_checker`, `k26_full_run_harness`, and
  `k26_runtime_budget_checker` all passed.
- `git diff --check` passed.

The market was still above the active cap, so no rental was attempted.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Nearest observed offer: `7579559`
- Nearest host: `1647`
- Nearest observed price: `$0.4010/h`
- Over cap by: `$0.0310/h`
- `vastai show instances --raw` returned `[]`.

Current safe state remains unchanged:

- Trusted frontier: `band_index=44`, `cut_radius=368640`.
- Next paid continuation target is still chunk `044`, starting from
  `k26-continuation-chunk-043.live-handoff.txt`.

## 2026-06-10 Frontier44 Fourth Market Check / Local Full Gates

Chunk `044` preparation again revalidated the accepted frontier43 seed and
expanded the local gate from focused wrapper coverage to the full relevant local
suites:

- Seed artifact:
  `../artifacts/k26-diagnostic-vast-20260610T023000Z-frontier43/`
- Local artifact checker:
  `REMOTE_K26_TIMING_ARTIFACTS_PASS`
- Handoff facts: `k_sq=26`, `cut_radius=368640`, `band_index=44`,
  `overflow_summary=none`, `carry_atoms=58266`.
- Focused local gate:
  `vast_sidecar_smoke_guard`, `remote_k26_timing_probe`,
  `remote_k26_timing_artifact_checker`, `k26_full_run_harness`, and
  `k26_runtime_budget_checker` passed (`5/5`).
- Full LB source-propagation CTest:
  `100% tests passed, 0 tests failed out of 42`.
- Full verification CTest:
  `100% tests passed, 0 tests failed out of 156`.
- `git diff --check` passed.

The market was still above the active `$0.37/h` cap, so no rental was
attempted and no paid-run pre-mortem was needed.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Nearest observed offer: `36206422`
- Nearest host: `48012`
- Nearest observed price: `$0.3881/h`
- Over cap by: `$0.0181/h`
- `vastai show instances --raw` returned `[]`.

Current safe state remains unchanged:

- Trusted frontier: `band_index=44`, `cut_radius=368640`.
- Next paid continuation target is still chunk `044`, starting from
  `k26-continuation-chunk-043.live-handoff.txt`.

## 2026-06-10 Frontier44 Fifth Market Check

A non-executing wrapper probe rechecked the chunk `044` market with the exact
frontier43 seed and active cap, but without `--execute`, so it could not create
an instance.

Market evidence:

- Wrapper status: `NO_QUALIFYING_OFFER`
- Search filter:
  `gpu_name=RTX_4090 cuda_vers>=12.0 disk_space>=40 num_gpus=1 dph<=0.37 reliability>=0.95`
- Nearest observed offer: `8972506`
- Nearest host: `1647`
- Nearest observed price: `$0.4010/h`
- Over cap by: `$0.0310/h`
- `vastai show instances --raw` returned `[]`.

Current safe state remains unchanged:

- Trusted frontier: `band_index=44`, `cut_radius=368640`.
- Next paid continuation target is still chunk `044`, starting from
  `k26-continuation-chunk-043.live-handoff.txt`.
