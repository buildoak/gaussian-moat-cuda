# Checking the Gaussian moat computations

In the annulus from radius 80,000,000 to 80,015,782 we have [a path of 10,332 Gaussian primes](witnesses/k36-r80000000-w15782.json). We can check every prime and all 10,331 jumps without a GPU. Each point must lie in the annulus, the two ends must lie in the respective collars and each squared jump length must be at most 36. The walk starts in the inner collar. It leaves open how to get there from zero.

Move the outer circle out by eight units. The answer in the run record changes. To check a negative we have to rule out *every* crossing. Correct reports from a sample of tiles cannot do that. A [separate CPU calculation](../../verification/direct-annulus/) allows extra landing sites. Even in this larger graph it found no crossing.

## Follow a result in §6

| Section | Claims and evidence |
|---|---|
| 6.1 | [Search and stopping conditions](search-cost/) · [reruns and samples](release/) · [Table 6.2 sources](tested-source/) |
| 6.2 | [Counts at K = 32](source32/) · [earlier answers, our searches and independent checks](../../verification/) |
| 6.3 | [Two K = 34 frontiers and the detour](connectivity/) · [control calculations](source34/) |
| 6.4 | [Communication and timing](reports/) · [weighted and path experiments](connectivity/) |
| 6.5 | [Widths, mergers, deletions and compulsory jumps](connectivity/) · [two whole components](components/) |
| 6.6 | [Recorded walks](supplement/) · [island boundary and population](../../verification/island/) |

To identify the program behind a recorded result without building it, start from the root.

```sh
python3 -B paper/evidence/tested-source/verify.py --case spread/k36-span --records-only
```

This checks the records, arguments and saved payloads. For the measured source files, restore the [external input](../../distribution/) and omit `--records-only`.

## Four things to try

* [Why does 71 become 100?](periodic/) Make a periodic sieve, then put back the 24 exceptional primes.
* [Inspect the only report with 113 entries in the December scan at K = 40](reports/). The same check reconstructs the one-unit change of radius, the search costs, and the timing and storage figures in §6.
* [Cut the annulus in two](bands/). We can compare what arrived at the far side before we commit to a search from zero.
* [Check the two halves of an endpoint claim](../../verification/compare-paths/). Each walk reaches its endpoint. A [separate calculation](../../verification/compare-curves/) checks whether any walk could go farther.

The [AI usage records](usage/) distinguish token counts, worker session lengths and the author's own estimate of time spent on the project.

## Run the checks

Start with the [witness table](../../distribution/README.md). The first check needs the restored CPU and CUDA headers to reconstruct the measured program.

Run these commands from the repository root on macOS or Linux. [The driver](../check.py) prints each command so that you can run the parts separately.

```sh
python3 -B paper/check.py
python3 -B paper/check.py --pictures
```

Use Python 3.12 or later with assertions enabled to include the new connectivity checks. Python 3.10 and 3.11 skip those checks. It uses only the standard library. It checks the program sources, data inventories, boundary arithmetic, small examples, tables and summaries from the K = 32 disk. The second adds the illustrated experiments with Node.js 20 or later. It also reads the lists of points in the Lean sources. Compiling the proofs is a [separate check](../../formal/).

### Which program produced a measurement?

The [December source archive](tested-source/) covers five builds and 19 run records, including all of Table 6.2, the last two rows of Table D.3 and the two series of Table D.6. The first check above applies two text patches in memory and verifies 57 files for the ordinary program and 63 for the census. It needs no compiler or external `patch` command. To inspect one run, use

```sh
python3 -B paper/evidence/tested-source/verify.py --case spread/k36-span
```

This prints the source revision, the recorded executable digest and the command used for the scan. The program sources can be recovered byte for byte. A new build may produce a different binary.

### Repeating the independent CPU checks

For the two coordinate certificates, independent tile calculations and CPU controls, use CMake 3.22 or later, a C++20 compiler with unsigned 128-bit integers, POSIX threads, a POSIX shell and either `sha256sum` or `shasum`. The separate reconstruction of the CPU program for K = 36 uses the `patch` command. The last command below also runs the Node.js checks. CMake fetches nlohmann/json 3.11.3. For an offline build set `JSON_SOURCE` to the absolute path of that version's source directory and add `-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON="$JSON_SOURCE"` to the first command.

```sh
cmake -S verification -B build/verify -DCMAKE_BUILD_TYPE=Release
cmake --build build/verify --parallel 2
cmake --build build/verify --target source32_check
ctest --test-dir build/verify --output-on-failure
python3 -B paper/check.py --native build/verify --pictures
```

This checks counts and stopping columns against reconstructed grids, hashes the newer tower descriptions, recomputes sampled reports, checks the saved paths and rejoins all 64 pieces of each of the three negative tests at K = 36 and K = 40. It also reruns the four small weighted controls and recomputes the sum of Gaussian norms over the full disk by a separate arithmetic method. It does not repeat any large search or measure CUDA performance.

To check just the first crossing after building, run

```sh
build/verify/span_cert_check paper/evidence/witnesses/k36-r80000000-w15782.json
```

### Additional checks

* `python3 -B paper/evidence/replay.py --build build/verify --legacy-grids` also streams 2,200,593,523 coordinate pairs through SHA-256 for the 19 older grid hashes.
* `sh paper/evidence/k32-coverage/check.sh build/verify/tile_sample_check` repeats the [prime counts and six earlier sample checks](k32-coverage/) with Node.js and C++.
* `python3 -B verification/direct-annulus/cuts.py --python` checks the K = 40 joins a second way. For the two K = 36 repeats add `--case high` and then `--case lower` in separate invocations. The [receipts](../../verification/direct-annulus/CUTS.md) cover the cuts between pieces. They depend on the calculations inside each piece.
* To rejoin the [64 original K = 32 strips](../../verification/whole32/), extract the separate [K32 strip archive](../../RELEASE.md#k32-strip-archive) `tileop-k32-cuts.tar.xz`. If the extracted directory is `tileop-k32-cuts` at the repository root, run `python3 -B verification/whole32/replay.py --cuts tileop-k32-cuts`. The archive's SHA-256 is `820e07ad817d091add2402c6c381dea5ed42e08b00f8074463dd0927fac3ab1a`. The same directory can be supplied to `paper/check.py` with `--cuts32`.
* The [witness-table test](witness-table/) checks the included factors and both implementations' tables. To repeat the full check on 31,894,014 composites, supply the separate Feitsma–Galway list. Its completeness remains an external input.

## Where the numbers come from

| Question | Data and instructions |
|---|---|
| Would three bits be enough at a cut with two contacts? | [Try all 4,096 pairs of graphs](interface/) and compare the [proof](../../formal/TileOp/TwoContacts.lean). |
| What if we have sixteen contacts, or four lists in a report? | [Send five bytes](messages/). Try losing a crossing by numbering each face afresh and getting it back with one extra comparison. See §§4.8 and E.5. |
| Which reports suffice to join two tiles? | [Small rings](four/), [one wrong jump](errors/), [two reports](letters/), [a shifted tile](slide/), [changing hands](handover/) and [repeated labels](release/ports/) |
| Where can a primality filter fail? | [Divisors](sieve/), [a lost crossing](lost-crossing/) and [a false connection](witness-table/) |
| What reaches the next column? | [Two first columns](frontier/), checked against the prime graph |
| How were the annuli selected? | [The two searches at K = 36](search-cost/), [the historical rows](runs.csv) and [the two incomplete records at K = 40](summaries/sources.json) |
| What changed in the repeats? | [Sampler, comparison and device changes](release/) and [diagnostic failures](release/HARDWARE.md) |
| Why do we need to allow a return to the same piece? | [Seven changes of side](seven/) and [the proof](../../formal/seven/). |
| How many reports might have to wait? | [Try every order](delivery/) on a seven-column grid. |
| Do the reports give us a shortest path? | [Cover a landing](pin/) and compare all 8,704 bytes. |
| What did counting cost? | [The weighted GPU reports](source32/), [independent prime totals](k32-coverage/) and [a direct disk search](../../verification/whole32/) |

## Historical runs
Start with [runs.csv](runs.csv). Its 38 rows cover 25 annuli, 33 complete scans and five early exits. One calibration row doubles as the first point of the width series. An empty cell means the value is unavailable. Engine time includes any sample or path construction inside the run. Setup and the independent CPU checks are outside it. RSS is host memory in KiB.

| Saved check | Rows | What you can recover |
| --- | ---: | --- |
| `SPAN_PROOF_PASS` | 4 | The same 10,332 coordinates in four runs. All four saved reports warn that the certificate lacks a binding to the run. |
| `TILE_SAMPLE_AUDIT_PASS` | 12 | 512 local reports per run. Two K40 runs used separate boundary logs after a runtime override. |
| `REJECT` | 10 | The five pairs used to compare early stopping times. Their errors are preserved. |
| unavailable | 12 | A profile and samples survive. No saved postflight decision is assigned to these rows. |

Of the 28 sampled runs, four share the same calibration file. The May discovery at 72,739,560 and four later runs share another file. Repeating the same 512 tiles on several machines tells us about agreement across machines. It gives us exactly 512 tiles of coverage. In all there are **21 distinct files and 10,752 local reports**. The sample plan deliberately includes special places such as the axis and the diagonal.

The [other crossing](witnesses/k36-r73339843-w32768.json) is the 30,340-point example from the verification examples. Its [record](summaries/k36-path.json) is separate from the 38 rows. Both paths begin on an inner collar. Reaching either starting point from the origin is a further question.

Two K40 attempts starting at 840,000,000 have [summary records](summaries/sources.json) only.

* At width 720,896 the [saved output](summaries/late.stdout.txt) reports `SPANNING` after 5,595,879,483 of 7,263,478,353 tiles had been ingested. No coordinate path survives.
* At width 786,432 the [summary excerpt](summaries/timeout.tsv) records exit code 124 after 7,200 seconds. The verdict is empty. Zeroes in the counter and timing columns are placeholders.

## Follow one number back

Find `P-140d5eca2c0a` in [records.json](records.json). The 12 digits after `P-` are the first 12 hexadecimal digits of the original profile's SHA-256. At width 32,768 the inner radius 72,739,560 gives the outer radius 72,772,328. Subtract the allowed step of 6. **If the complete negative scan is faithful**, the radius of the origin component is strictly less than 72,772,322. The scan leaves the actual endpoint open.

The May run's generator record names `fc52edce`. Its profile records the build as `unknown`. The two fields answer different questions, so both are kept. The later repeats have explicit build revisions. Each profile summary also retains the timers, overflow counters, runtime boundary state, arguments with paths shortened to file names, and available postflight messages.

For K40 you can inspect the boundary arithmetic by itself.

```sh
python3 -B paper/evidence/bz.py 40 855000001 855262145
```

The two intervals each contain one integer, 731025012524989651 and 731473325851695567 respectively. Each is 3 modulo 4. A square is 0 or 1 modulo 4, so neither integer can be a sum of two squares. This calculation settles the two boundary intervals and leaves the saved runtime override visible. The script stops if an elementary exclusion fails.

## File identities

[SHA256SUMS](SHA256SUMS) covers the historical runs, records, samples, summaries and witnesses. The `source_sha256` fields identify historical originals, including files represented here only by a summary. The original profiles and full run directories are outside this package. Sample JSON Lines files are gzip-compressed without changing the uncompressed bytes. Their manifests retain the original sampling data and use local file names. Read the seeds as unsigned 64-bit integers. The summaries also carry them as decimal strings to avoid rounding.

## How many jumps did we save?

[Three walks](bridge/) between the same two primes in §F.4 take 19, 20 and 21 jumps. The independent check works with the 97 primes and 2,609 excluded sites needed to solve this little problem on the entire Gaussian prime graph.
