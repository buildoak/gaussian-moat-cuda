# The December GPU scans

[The 17 completed scans](measurements/runs.csv) cover five annuli. The 8,704 sample entries represent 4,791 different locations. Four scans found the same 10,332-point path. Each run record lists the profile and path digests together. The coordinate certificate itself carries no run identifier, a limitation recorded in all four postflight reports. The other 13 scans have sampled audits. The [counting experiment](../source32/) pairs four of those negative scans with four more that carry weights.

To inspect the measurements without external inputs, run `python3 -B paper/evidence/tested-source/verify.py --records-only` at the repository root. This covers the selected runs for which we have complete program identities. The first two timing rows in Table D.3 have records but lack the source reconstruction available for its last two rows.

The wider inventory checks the local sieve tables as well. [Restore the external input](../../../distribution/) before running the following commands from the repository root.

```sh
python3 -B paper/evidence/release/verify.py --inventory
python3 -B paper/evidence/release/overlap.py
python3 -B paper/evidence/release/hardware.py
```

To regenerate the sampled reports, verify the coordinate paths, repeat the boundary and postflight checks and test sample selection, use the [native checks](../README.md). The rank check reconstructs the axis, diagonal and general deterministic selections. The other strata would require data beyond the sample for a complete check of eligibility and rank. [The coverage table](measurements/coverage.csv) counts the columns represented in each stratum.

The [compact records](measurements/records.json) retain the build identities, executable hashes, timing and completion fields, original file digests and postflight grades. The [source archive](../tested-source/) reconstructs the program files for 11 of the 17 scans. These include the four rows of Table 6.2, three A100 repeats and four ordinary runs at K = 32. The six earlier runs comparing kernels below have records only. The original executables and run directories are outside this distribution.

## Follow one computation

Open [runs.csv](measurements/runs.csv). Each line is one full scan with early exit disabled, a clean built-in integer boundary check, zero reported overflows and 512 emitted reports. `external_s` is the elapsed time of the campaign process. `engine_s` is the program's own timer. `uf_s` measures the GPU union-find stage.

The first two sets of runs isolate a different change. In the CUDA union-find we had ordinary reads of entries that other threads could change atomically. We corrected the concurrent accesses and the way threads accumulate component flags. We kept the same three geometries, machine, seeds and original sampler for this comparison.

| K = 36 | Before the fix | After the fix | Saved result |
|---|---:|---:|---|
| 80,000,000 to 80,015,782 | 198.34 s | 206.74 s | 10,332-point crossing |
| 80,000,000 to 80,015,790 | 163.51 s | 171.26 s | Negative scan, sampled audit |
| 72,739,560 to 72,772,328 | 308.15 s | 319.95 s | Negative scan, sampled audit |

This table gives external elapsed seconds for single runs. Table D.3 in §D.3 uses the engine clock. All three sample files and the entire coordinate file agree byte for byte across these builds. The 1,536 sampled positions include 585 from the earlier historical samples on the same annuli, leaving 951 new locations. The second pass on those very same positions adds no coverage. The first measurement is included to document the comparison. Agreement cannot establish that its concurrent accesses were safe.

Then we changed the sampler. Here is the exact coverage of those three experiments. We count each tile index once within its annulus. Moving a circle changes the input even when the tile coordinates stay the same.

| Inner radius | Width | December, both rank rules | Already in the historical file | Union including the historical file |
|---:|---:|---:|---:|---:|
| 80,000,000 | 15,782 | 834 | 187 | 1,159 |
| 80,000,000 | 15,790 | 837 | 191 | 1,158 |
| 72,739,560 | 32,768 | 811 | 234 | 1,089 |
| **Total** | | **2,482** | **612** | **3,406** |

We repeated the revised selection on a second machine, an A100 on RunPod. Compare `spread` on the RTX 4090 with `a100`. The three sample files and the coordinate file agree byte for byte. That is useful evidence about reproducibility across machines. It adds zero new locations to this table.

A saved sample contains the 229 bytes of defined fields in the report. The last 27 bytes of the 256-byte layout are reserved and absent from these JSON records. The separate seven-tile diagnostics retain all 256 bytes, along with intermediate data. One of the seven is the worked tile in the CUDA example. [The hardware checks](HARDWARE.md) show two more problems we found while comparing the CPU and GPU and how to repeat the tests.

There are two different comparisons here. When the same tile comes up in two GPU runs on the same annulus, we compare all 229 saved bytes. When we regenerate a tile on the CPU, component 3 on one machine can be component 17 on the other. The [independent checker](../../../verification/src/tile_sample_check.cpp) compares the four port counts, which ports and collar marks belong together, and the tile flags. The numbers we gave the components can differ.


## The two samples at K = 40

The first scan at radii 855,000,001 and 855,262,145 used a runtime boundary override and an external check. The later scan used the integer test in the running program. Their two 512-report files overlap at 85 locations. All 85 agree. This gives 939 distinct sampled tiles out of 2,689,814,835. The [CPU sweep](../../../verification/direct-annulus/) checks this annulus by a separate method.
