# Working on the tile campaigns

Start from the repository root. Choose the smallest check that exercises the change.

| Question | First check |
|---|---|
| What should a tile report contain? | Run the seven independent examples below. |
| Did the CPU grid, reports or joins change? | Run the [CPU example and tests](cpp-campaign-v2/README.md). Keep the binary snapshot and its manifest together. |
| Does the GPU emit the same bytes? | Follow the [CUDA comparison](cuda-campaign-v2-sqrt-36/README.md#compare-cpu-and-gpu-reports). Check both parent arrays and full reports. |
| Did the K = 32 count change? | Start with the two CPU disks, then the nine-tile CUDA control. Check the [independent disk calculation](../verification/whole32/README.md). |
| Which code ran for a published row? | Follow the [measurement guide](../paper/evidence/AGENTS.md). The current checkout differs from the measured programs. |

## Start offline

Python 3.10 or later can compute the reference reports with no table, compiler or GPU.

```sh
python3 -B tiles-maxxing/cuda-campaign-v2-sqrt-36/scripts/check_tile_capture.py --reference-only
```

Expect `CPU_REFERENCE_ONLY` and seven entries. A GPU comparison requires an actual capture.
Before building either campaign, [restore the separate FJ64 input](../distribution/README.md) and run

```sh
python3 -B distribution/prepare_table.py --check
```

Keep restored headers, reconstructed sources and builds private. Never stage the headers or include them in a release. Use fresh build and output directories. Leave historical measurements and fixtures intact.

## Preserve the contract

* Match the squared jump limit, both radii, region, grid and witness table. Check the actual radii. The CPU build checks a configured pair that can differ from the run.
* Keep the [256-byte layout](cpp-campaign-v2/include/campaign/tileop.h), including zero padding. A label names a group within one tile. Match ports by position in the ordered lists on opposite sides of the same face. Investigate any count or order mismatch before joining.
* Treat overflow as inconclusive. Both compositors can return `SPANNING` on overflow. For a positive claim, [check the walk](../verification/AGENTS.md) and identify its start. A collar crossing alone does not show reachability from zero.
* For a negative, check the entire stated region, complete ingestion, clean boundaries and zero overflows. A matching sample checks only the sampled reports. Keep the [inter-band handoff experiment](lb-source-propagation/README.md) separate from a single annulus.

Report the revision, command, inputs, output paths, observed checks and any untested step. Stop at the first unexplained mismatch and retain the failing case. Get explicit approval before allocating hardware, running paid jobs or transferring data. Remote scripts and historical launch notes are outside the local checks.
