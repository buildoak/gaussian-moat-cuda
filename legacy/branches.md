# Where the branches went

[History](README.md) · [Local heads](branches.tsv) · [Revision map](revisions.tsv) · [How to recover a tree](recovered/)

We used the same repository to try out a GPU algorithm, run it on rented machines, chase a missing count and write a paper. A branch name often tells you which question we had in mind that morning. For the calculation itself, use the [record of the build](../paper/evidence/tested-source/).

Paper I has one active line, `main`. Here is the state we found on **24 December 2026**, before adding the paper. This is a dated map. The branches can move.

## Seven public branches

| Public branch | Tip | What we were doing |
|---|---|---|
| `main` | `1dc2fd5f` | The published implementation, earlier results and notes. Start with [the chronology](../reference/tileop-history.md). |
| `feature/gpu-uf` | `70001323` | Finding components on the GPU, including the conditions under which the labels stop changing. |
| `feature/gpu-uf-v2` | `3886590c` | Making the merge compact and connecting it to the Rust program. |
| `codex/runpod-4090-reentry` | `d4fdf95a` | Resuming experiments on a rented RTX 4090. |
| `repair/k40-w262144-telemetry-audit` | `31966029` | Checking the records of the K40 scan at width 262,144. |
| `ttc/lb-source-propagation` | `9dfe1c9d` | Following the component of zero to establish reachability. |
| `goal/lb-resumable-band-code-alignment` | `19c3adbe` | Resuming that work across successive bands. |

There were 836 distinct commits across these branches, 669 reachable from the old public main. Some local branches had since moved. For example, the local and public versions of `feature/gpu-uf` had different tips. Counting the commits missing from its public namesake would have counted work already public on other branches.

## Nine more names in the working repository

Four of them recorded successive stages of **one line of development**. Take all seven public branches together as the starting point. The counts in the last column accumulate down the table.

| Local branch | Original tip | Reviewed copy | Additional commits so far |
|---|---|---|---:|
| `experiment/recount32` | `b44a7898` | `7b31c7cc` | 11 |
| `experiment/recount34` | `204757e7` | `1345074c` | 16 |
| `release/tileop-paper-20261217` | `6eb26579` | `d4cd6fe6` | 44 |
| `experiment/colab-t4-20261219` | `267ab1f7` | `5ba22c46` | 49 |

The first two recounts lead to the [difference between finding the endpoint and finishing the count](counting.md). The paper branch tied the calculations to the manuscript. The last five commits added Colab measurements and the record of which hardware we could actually obtain. The last tip includes all 49 changes in this line. All have reviewed counterparts in the history of Paper I.

The remaining five names contributed no additional commits. `streaming-multi-wedge` and `experiment/k36-vast-reentry` pointed into existing history. `codex/tileop-author-20261221`, `paper/tileop-editions-20261219` and `paper/tileop-final-20261221` pointed to the same commit as the old public main. A branch called “final” tells you surprisingly little about the state of a paper.

## Which copy to use

For a historical claim, keep the original identifier. To inspect the corresponding files in Paper I, look up the reviewed copy. For example, from the repository root in a full checkout, run

```sh
git show --stat "$(python3 -B legacy/resolve.py 267ab1f7)"
```

The [recovery notes](recovered/) describe omissions, aliases and a partial snapshot. The reviewed copies have different identifiers. The old public history retains the contents and metadata it had at the time. To obtain only the files of Paper I, use the source ZIP for the release. Obtain the [witness table](../distribution/) separately.
