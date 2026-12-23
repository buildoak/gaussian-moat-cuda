# Working on the Lean proofs

Start with the [proof guide](README.md), [Read.lean](Read.lean) and the [paper](../paper/manuscript.pdf#page=65). Commands below start at the repository root. Use [§4](../paper/editions/04-correctness.md) and [Appendix F](../paper/editions/appendix-f-lean.md) for the current numbering. Some source comments refer to earlier editions. For older revisions see [the history guide](../legacy/README.md).

## Identify the claim

- **Mathematical scan.** Read `Annulus`, `Reports`, `exact_verdict`, `positive` and `barrier` in [Theorem.lean](TileOp/Theorem.lean). A crossing may start outside the component of zero. A clear bit at an arbitrary cut leaves the rest of the annulus open. The run protocol requires every column for a negative.
- **Packets and execution.** Check the hypotheses of `word_complete` and `reported_of_packets` separately. For a recorded answer identify the addresses, bytes, status and ordered scan that would justify it. A pair of captured tiles establishes only that example. The large upper bounds still require the measured negatives or CPU bounds. Follow the [evidence guide](../paper/evidence/AGENTS.md) for measurements.
- **Other graphs.** The [contact proof](contacts/Contacts.lean) covers globally named shared vertices. The general ordered interfaces of Lemma 17 in §4.10 have a proof in the paper.

## Choose the check

| Task | Check |
|---|---|
| Change the library or guide | With Python 3.10+ and Lean 4.22.0, run `python3 -B formal/check.py --statements`. Check the statement, both exercises, final totals and axiom audit. Add `--verbose` to inspect individual dependencies. |
| Inspect the saved §C.3 walks with Python alone | `python3 -B formal/paths/test_verify.py -v SourceTests.test_recorded_walks` checks geometry, counts and digests. For a Lean proof of the first two jumps, use `LeanTests.test_calibration_prefix` in place of the test name. |
| Check a supplement | Run the matching command in [contacts](contacts/), [farm](farm/), [table](table/), [paths](paths/) or [seven](seven/). The library check omits them. Read the resource estimates before starting full walks. |

Only the [table replay](table/README.md) needs [FJ64](../distribution/README.md). Keep the headers and generated `WordData.lean` out of commits and archives. Use fresh directories outside the checkout for generated sources. For resumable walks reuse only your own local build.

## Preserve the evidence

Keep [TileOp.lean](TileOp.lean) in sync with every module under `TileOp/`. Use the declaration forms understood by [check.py](check.py). Keep trust level zero, warnings as errors and the axiom allowlist intact. A Lake build alone skips the audit.

Compare the relevant rows of [replays.csv](replays.csv) with the sources used. Each digest includes the root module and its dependencies, down to comments and whitespace. The library digest excludes `Read.lean`. Preserve the recorded results when investigating a mismatch.

Report the command, exact statement and hypotheses, result and remaining assumptions. Distinguish checking input bytes, generating sources with `--sources`, replaying proofs in Lean and repeating a numerical run.
