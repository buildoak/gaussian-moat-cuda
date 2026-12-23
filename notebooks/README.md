# What changes between radius 47 and radius 48?

At 47 the impala can cross in seven jumps. Move the outer circle out one unit and all nine possible starts fail. The [notebook](gaussian-moat.ipynb) lets you recover the walk, try to break it and check where the other routes end.

## Run in Colab

1. Save [gaussian-moat.ipynb](gaussian-moat.ipynb) to your computer. On GitHub, use **Download raw file**.
2. [Open Colab](https://colab.research.google.com/) and upload that one notebook. Use a standard CPU runtime.
3. Keep **all** selected for the full tour or choose one experiment in the first cell. Leave `extra_tile_file` blank. Choose **Run all**.

You can also open the notebook in Jupyter with Python 3.10 or later. Edit the quoted choice in the first cell. The calculations use the standard library. IPython adds a diagram. No cell fetches the repository, installs packages, mounts storage or starts a GPU.

| Choice | What to look for | What ran |
| --- | --- | --- |
| `impala` | The prime (4, 5) becomes reachable when the squared jump limit rises from 2 to 4. | Search from zero in a disk of radius 7. |
| `crossing` | A walk from (15, 32) to (17, 42). It starts in the inner collar. | Search by trial division, then a separate sieve and coordinate check. |
| `moat` | At radius 48, 34 of the 71 primes are reachable from the inner collar. None reaches the outer collar. | Complete inventory and a second check of all 1,258 pairs across the cut. |
| `transition` | Four starts still work at width 9, two at 10, one at 11 and 12, none at 13. | New search at each integer width from 5 through `last_width`, capped at 25. |
| `tile` | On tile (1, 2), the first and third left ports connect. | Fresh CPU reports for all nine tiles at K32, radii 101 to 768. Compare the partition and collar marks against the saved GPU reports, then join both sets. |
| `k32` | At radius 768 just one prime is missing. At radius 2,823,061 the two records agree on **103,711,268,594** reachable primes. | Fresh small disk and inner collar searches, endpoint primality check and arithmetic on two recorded summaries. |

The largest fresh disk has 24,220 primes in the closed octant. The notebook reports Python version, platform, elapsed time for each experiment and the peak resident memory of the Python process on Linux and macOS. In a shared kernel that peak includes earlier work. No GPU memory is used by the calculations.

## What the two large records tell us

The [GPU census](../paper/evidence/source32/README.md) counts primes in a shell. The [independent CPU search](../verification/whole32/README.md) counts from zero in the disk. The notebook checks that the 634 primes strictly inside radius 101 make up the difference. The 59 starting primes are already in the shell. The [historical comparison](../paper/evidence/k32-coverage/README.md) explains why Tsuchimura generated 76,390 fewer primes and obtained the same reachable count.

The large searches supply the maximum and component size. The notebook checks that the reported maximum is prime and falls short of the outer collar. A walk to it would demonstrate reachability alone. Verifying maximality requires complete coverage and correct connectivity. No full-scale job runs here.

## Optional GPU comparison

If you already have an NVIDIA GPU, follow [Repeat a control on CUDA](../verification/source32/README.md#repeat-a-control-on-cuda) for **radius 768**. This separate step requires the native build and its external inputs. The [recorded run](../paper/evidence/source32/measurements/records.json) used an RTX 4090, nine tiles and about 160 MiB of pinned host buffers. Its larger reported device phase was about 4.1 MiB. Those figures exclude the CUDA context, compiler and other process memory. Budget separately for setup and any provider charges.

In Colab, upload the uncompressed `samples.tiles.jsonl` through the Files pane of your runtime and set `extra_tile_file` to `/content/samples.tiles.jsonl`. When running locally, use the path on your own machine. Select `tile` and rerun. The reader accepts at most 256 KiB and requires all nine tiles exactly once. It compares connectivity and collar marks, allowing different group numbers. Keep the matching manifest, profile, revision and checker results for evidence of how your reports were produced.

## Check the notebook offline

From the repository root, with Python 3.10 or later, run

```sh
python3 -I -S -B notebooks/test_notebook.py -v
```

The tests execute the code cells in order with fresh namespaces, try each choice separately, and reject broken walks and inconsistent reports. They match the embedded entries to the archived [GPU samples and census](../paper/evidence/source32/measurements/) and [CPU disk summary](../verification/whole32/evidence/disk.json). The two GPU record IDs are `census/r768` and `census/replay32-run1` in the [source inventory](../paper/evidence/tested-source/README.md). The notebook and tests need neither a compiler nor the external witness table.

For the same pair of rings viewed two tiles at a time, run `python3 -B paper/diagrams/join.py`. The local reports explain why one route disappears. The complete search in `moat` rules out routes elsewhere in the ring.
