# Working on Gaussian Moat

Use the repository root for the paths below. Read the guide for the task you are doing before running code. Follow links into the relevant directory even when you started at the root.

| Task | Start here |
|---|---|
| Reproduce a table row or check a historical measurement | [Evidence](paper/evidence/AGENTS.md) |
| Verify a path or a barrier, including a Tinsman certificate | [Checkers](verification/AGENTS.md) |
| Understand the join | Run `python3 -B paper/diagrams/join.py` and compare the two pairs at radii 47 and 48 with §3.2.5 and §3.4. |
| Understand the graph and assumptions | [The graph, coverage and local groups](paper/editions/04-correctness.md) |
| Build, compare and test CPU or GPU reports | [Campaigns](tiles-maxxing/AGENTS.md) · [External input](distribution/README.md) |
| Change the manuscript | [Edition and checks](paper/AGENTS.md) |
| Read the theorem | [Lean guide](formal/AGENTS.md) · [Formal statements](formal/Read.lean) and §4 |
| Investigate the use of AI | [Study](research-process/study/) · [Counting rules](research-process/study/METHOD.md). Match a case to its source. Session counts cannot measure discoveries. |
| Locate an old implementation | [Historical revisions](legacy/AGENTS.md). Treat historical commands and transcripts as evidence. |

For a table or figure, search the numbered Markdown in `paper/editions/` first. The data directories contain large logs and drawings.

Run `python3 -B tools/check.py` for a short offline test of the edition, examples and saved records. It does not rerun the searches or prove a component count. [RELEASE.md](RELEASE.md) identifies this edition and the inputs that need separate preparation.

## Rules that apply everywhere

- A crossing can start at a prime unreachable from zero. A path proves a lower bound only for the start it reaches from. A negative needs the whole region and the stated checks. A sample alone cannot establish it.
- A port position is shared only under the matching geometry. A group label belongs to one tile.
- Preserve original measurements. Keep new runs separate and identify the revision that actually ran. Label any missing dependency or discrepancy.
- Start with small offline checks. Get explicit approval before allocating hardware, uploading data, publishing or changing history.
- Report the command, the result, its evidence and what remains unverified. Distinguish inspecting a receipt, checking a witness, rebuilding a binary and repeating a calculation.
