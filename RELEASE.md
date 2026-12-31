# Paper I · 31 December 2026

[Read the manuscript](paper/manuscript.pdf) · [Six experiments](notebooks/) · [Independent checkers](verification/) · [Cite this edition](CITING.md)

The [software and evidence](paper/evidence/) are pinned at `0dc75486329e3ecb0cf44fbe762d37d60c87cb06`. The [original release](https://github.com/buildoak/gaussian-moat-cuda/tree/paper-i-2026-12-24) preserves the 23 December manuscript. The 31 December revision clarifies the hardware comparison and reading guide, and updates the page layout. The computation and reported results are unchanged. The historical experiments used several earlier builds. The [build table](paper/evidence/tested-source/builds.csv) identifies the one used for each group. Use the full checkout containing this file for the manuscript and supporting material.

For the 31 December manuscript alone, download the [PDF](paper/manuscript.pdf) or its [standalone TeX source](paper/paper-source.zip). A full clone also preserves earlier public work, including historical input files. See the [branch guide](legacy/branches.md) and [separate input instructions](distribution/).

## Start from a result

From the repository root, with Python 3.12 or later and Git, run

```sh
python3 -B tools/check.py
```

This checks the edition files, navigation, examples, saved records, notebook and revision map. It needs a full Git checkout for the historical objects. No GPU, network access or additional package is needed. An archive without Git metadata can run `python3 -B tools/check.py --files-only` to omit the history check.

For the second row of Table 6.2, match the radii and the device in the [row](paper/evidence/tested-source/rows.csv) and [build](paper/evidence/tested-source/builds.csv) tables. The [investigation guide](paper/evidence/AGENTS.md) gives the command. To trace a walk instead, check the coordinates. For an exclusion, check the coverage and the assumptions of the computation.

| Goal | Inputs and limits |
|---|---|
| [Rebuild the manuscript](paper/editions/) | The editable sources need the local typesetting tools. Set `SOURCE_DATE_EPOCH=1798675200` and `TZ=UTC` for the reference build. No research hardware is needed. |
| [Restore the programs behind a table row](paper/evidence/tested-source/) | Supply the [FJ64 witness table](distribution/) separately. The checker reconstructs source files and identifies the original binary by digest. |
| [Run the extended offline checks](paper/evidence/) | After restoring the table run `python3 -B paper/check.py --pictures` with Node.js. These checks include computations on saved data and diagram reconstruction. |
| [Check Tinsman’s certificates](verification/) | Inspect the V1 receipts offline. For a fresh replay supply the [original deposit](https://doi.org/10.5281/zenodo.24600452) and verify the [input digests](verification/tinsman-24600452.sha256). A new deposit needs a separate manifest. |
| [Test the new connectivity results](paper/evidence/connectivity/) | Rejoin the K34 frontiers, examine all 15,778 widths and distinguish deletion records from new searches. The [supplement](paper/evidence/supplement/) keeps additional probes separate. |
| [Inspect the proofs](formal/) | Lean has its own toolchain and scope. The fully general ordered-port argument is in the paper. |
| [Repeat large calculations](tiles-maxxing/AGENTS.md) | Check the geometry, source revision, acquisition of separate inputs, hardware, storage and stopping rule before starting. The full K32 strip archive is a separate input. |
| [Inspect the archive](legacy/recovered/) | The old revision identifiers in measurements are preserved in the map, including aliases and the partially recovered machine snapshot. |
| [Study the research process](research-process/study/) | Recalculate 44 weeks of activity from the daily accounts and follow selected decisions into the evidence. |
| [Read the conversations](research-process/) | The quotations are selected. The complete session records are private. |

## K32 strip archive

[Download the 64 strip checkpoints](https://github.com/buildoak/gaussian-moat-cuda/releases/download/paper-i-2026-12-24/tileop-k32-cuts.tar.xz) to [repeat the merge](verification/whole32/README.md#start-with-the-records). This separate file is 138,247,048 bytes. The [record checks](paper/evidence/README.md) also work without it.

## Identities

The [file manifest](SHA256SUMS) covers the tracked files except itself. It detects a changed input against this copy. Verify the identity of the copy independently when obtaining a release.

| Item | SHA-256 |
|---|---|
| `tileop-k32-cuts.tar.xz` | `820e07ad817d091add2402c6c381dea5ed42e08b00f8074463dd0927fac3ab1a` |
| `paper/manuscript.pdf` | `4c189ea63d6a56fddb04d74312c157fc1ca9bbe0703deb16f791af0e3291d2ae` |
| `paper/paper-source.zip` | `2346bbd9fdb22671956ccd55f10ad6f2ab73faa322f645e7e118183ba358c0b6` |

The [software licence](LICENSE) covers our code. Keep the attributions and terms of third-party software and datasets. The 262K witness table and original Tinsman archives are separate inputs. The historical 16K table carries the [OpenSiv3D notice](distribution/OpenSiv3D-LICENSE.txt).
