# sqrt(26) LB Source-Origin Execution Goal

Date: 2026-06-09

## Objective

Execute the `sqrt(26)` LB source-origin campaign without proof-promotion errors.

The campaign must preserve the intended low-memory architecture:

- prefix: exact source/origin seed and witness;
- middle bands: exact low-information `LiveHandoffV1` continuation only;
- final band: refined terminal proof ledger/certificate evidence.

Do not promote any K26 artifact to claim-grade until the independent accumulator/replay verifier and closure-aware bridge safety gates pass.

## Constants

- Claim label: `SOURCE_ORIGIN_K26`
- `K = 26`
- `R_final = 1015645`
- Canonical endpoint: `376039 + 943460i`
- Tsuchimura endpoint: `943460 + 376039i`
- Expected component size: `14542615005`
- Preferred band width: `8192`
- Continuation segments: `123`
- Repaired BZ digest: `7c820f641cc218631ddc2bc22c5767a70e8608ec4fdb293fadde6cc1fde57b95`

## Required Context

Read these before implementation:

- [K26 Tsuchimura readiness](./k26-tsuchimura-readiness.md)
- [LB handoff redesign](./lb-handoff-redesign.md)
- [LB code alignment goal](./lb-code-alignment-goal.md)
- [Source propagation band stitching methodology](../../../methodology/source-propagation-band-stitching.md)
- [LB detector band stitching plan](../../../reference/lb-detector-band-stitching-plan.md)
- [K26 full source bundle harness](../scripts/run_k26_full_source_bundle.sh)
- [K26 bundle checker](../scripts/check_k26_full_run_bundle.sh)
- [Source-dead cert checker](../../../verification/src/source_dead_cert_check.cpp)
- [Source-dead gap checker](../../../verification/src/source_dead_gap_check.cpp)
- [TileOp live bridge](../src/tileop_live_bridge.cpp)
- [Source TileOp port runner](../apps/source_tileop_port_runner.cpp)

## Mandatory Worker Policy

Use `agent-mux` workers as a first-class execution substrate.

- Use `gpt-5.5` `xhigh` workers for architecture, mathematical correctness, proof semantics, adversarial audits, and final acceptance review.
- Use `gpt-5.5` `high` workers for scoped implementation, tests, harness changes, and verification execution.
- Do not let high workers decide proof-promotion semantics without xhigh review.
- Every non-trivial phase must have at least one worker report with `Done / Evidence / Blocked / Next`.
- Before any paid 4090 run, dispatch an xhigh pre-mortem/audit worker and incorporate blockers.
- Before any claim-grade language, dispatch an xhigh mathematical/proof-semantics review worker.

Recommended routing:

- `architect` (`gpt-5.5`, `xhigh`): phase plan, proof contract, final synthesis.
- `auditor` (`gpt-5.5`, `xhigh`): adversarial review, proof-promotion audit, paid-run pre-mortem.
- `lifter` (`gpt-5.5`, `high`): scoped implementation and tests.

## Critical Blockers

### 1. Accumulator Proof Blocker

Current certificate acceptance must not allow producer-supplied summary booleans or summary fields to become claim-grade evidence.

Required fix:

- forged `claim_grade_accumulator` summary must reject;
- `summary_only_non_claim` must remain non-claim;
- claim-grade acceptance requires listed inventory or an independent accumulator/replay verifier.

### 2. Bridge Closure Blocker

Current bridge safety must not check only pre-closure source-relevant carry. Neutral incoming carry can later merge into source.

Required fix:

- claim mode must check all incoming coordinate-carry unsafe candidates, or
- compute unsafe candidates after first-band closure and then check post-closure source-relevant atoms.

Add a hostile fixture where a neutral incoming atom has an unsafe candidate, later merges into source, and must reject under claim mode.

## Phases

### Phase A - Harden Local Contracts

Implement and verify:

- `LiveHandoffV1` proof envelope binds band index, cut radius, `K`, source identity, oracle/build identity, BZ/schedule digest, support envelope, boundary ownership, and port-overhang policy.
- No interior `geo_I` reseed after incoming source handoff.
- Neutral carry is retained.
- Source bits attach to components, not isolated atoms.
- Stale, wrong-band, wrong-schedule, wrong-oracle, wrong-support, and wrong-overhang handoffs reject.

Gate:

- fresh LB CMake/CTest passes;
- fresh independent `verification/` CTest passes;
- handoff-context rejection tests pass.

### Phase B - Closure-Aware Bridge Safety

Implement and verify claim-mode bridge safety.

Gate:

- hostile neutral-carry-then-source fixture rejects;
- source-only pre-closure bridge check is explicitly diagnostic only;
- claim-mode bridge safety reports zero unsafe source-relevant candidates under the corrected semantics.

### Phase C - Independent Terminal Accumulator/Replay Verifier

Implement and verify an independent proof-tier inventory verifier.

Inventory domain:

- coordinate Gaussian-prime atoms only;
- TileOp ports are connectivity witnesses, not inventory atoms.

Verifier must independently confirm:

- count;
- digest/root;
- max norm;
- max-norm tie set;
- canonical/duplicate-free stream;
- complete stream observed;
- overflow-clean status;
- retired component finalization;
- terminal death root.

Gate:

- bounded listed fixtures pass;
- forged summaries reject;
- duplicate/missing inventory atoms reject;
- TileOp-port inventory substitution rejects;
- bounded listed inventory and accumulator/replay agree.

### Phase D - Terminal Proof Ledger

Bind final/refined terminal evidence to the low-memory run.

Required terminal ledger bindings:

- previous `LiveHandoffV1` hash;
- chunk ledger hash;
- BZ digest;
- oracle/build identity;
- endpoint coordinate path;
- negative guard at `R_final = 1015645`;
- bridge obligations;
- independent inventory verifier evidence.

Gate:

- bounded non-K26 proof fixture exercises the full path: incoming handoff, closure-aware bridge, terminal negative guard, coordinate endpoint path, independent inventory verifier, BZ binding, artifact hash binding.

### Phase E - K26 Diagnostic 4090 Run

Allowed only after Phases A and B are green. This run is diagnostic/timing/full-bundle-shape unless Phases C and D are also green.

Run shape:

```bash
run_k26_full_source_bundle.sh \
  --build-dir BUILD_DIR \
  --out-dir OUT_DIR \
  --continuation-chunk-bands 8 \
  --resume-existing \
  --timeout-seconds 1200 \
  --max-runtime-seconds 14000
```

Required artifacts:

- prefix result/progress/manifest/witness;
- continuation result/progress;
- continuation chunk JSONL;
- command/profile/BZ evidence;
- live handoffs;
- source-dead gap if terminal death occurs;
- hash manifest;
- timing logs;
- checker outputs.

Diagnostic acceptance:

- no overflow;
- no stale resume;
- chunk chain valid;
- repaired BZ digest bound;
- bridge unsafe candidates reported under corrected semantics;
- terminal status explicit;
- all proof gaps labeled non-claim when blockers remain.

### Phase F - K26 Claim-Grade Run

Allowed only after Phases A-D pass and xhigh proof review accepts the semantics.

Claim-grade acceptance:

- independent accumulator/replay verifier passes;
- closure-aware bridge verifier passes;
- endpoint coordinate Gaussian-prime path validates;
- negative guard validates at `R_final = 1015645`;
- terminal inventory count equals `14542615005`;
- all artifacts hash-bind to the run;
- repaired BZ digest is bound;
- no overflow;
- no stale resume;
- xhigh final acceptance review approves proof language.

## Stop Rules

Stop immediately if any of these occur:

- `source_dead_cert_check` can still pass producer-supplied summary booleans as claim-grade;
- bridge safety is checked only for pre-closure source-relevant atoms;
- any interior band reseeds from `geo_I`;
- neutral carry is dropped from handoff;
- TileOp ports are counted as terminal coordinate inventory;
- BZ digest mismatch appears across artifacts;
- overflow appears in any source/origin proof row;
- resume uses latest-file scanning or schedule position without referenced handoff hash;
- paid run exceeds authorized price/budget;
- progress artifacts stop advancing;
- any checker emits summary-only, diagnostic, mixed coordinate/port path, or non-claim status while the plan is trying to promote proof language.

## Final Run Rule

The final `sqrt(26)` run is:

- `DIAGNOSTIC` until independent accumulator/replay verifier and closure-aware bridge verifier are implemented and verified;
- `CLAIM-GRADE` only after those blockers pass, bounded dry-run proof fixtures pass, xhigh review accepts semantics, and the full K26 run binds all required artifacts without overflow or stale resume.
