# Reconstructing the December program sources

Take the crossing at jump length six. The [coordinates](../witnesses/k36-r80000000-w15782.json) let us check the walk. To find out which program reported it, follow a different trail.

From the repository root with Python 3.10 or later, inspect the records first.

```sh
python3 -B paper/evidence/tested-source/verify.py --records-only --case spread/k36-span
```

This verifies the recorded arguments, measurement and saved files, including the samples and walk. The program that generated them is a separate question. After [restoring the external table](../../../distribution/README.md), run

```sh
python3 -B paper/evidence/tested-source/verify.py --case spread/k36-span
```

The first two lines after the checks give the **source revision** and the **recorded SHA-256 of the executable**. Further down are the digests of the profile, 512 sampled reports and path, followed by the command that requested them. The run bundle recorded the profile and path together. The coordinate file itself carries no run identifier.

Omit `--case` to check everything below. The Python standard library suffices. The checker applies the patches itself and needs no external `patch` command, compiler, network access or GPU. The checker reconstructs both sets of source files in memory. It never starts a build or a scan.

## Find a measurement

Choose a group and a row from [rows.csv](rows.csv). The [build table](builds.csv) gives the full revision, GPU, compilation target and executable digest for each group.

| December experiment | Example for `--case` | GPU | Revision |
|---|---|---|---|
| Three annuli at K = 36 | `spread/k36-lower-moat` | RTX 4090 | `9380e08b` |
| The same three annuli | `a100/k36-span` | A100 | `9380e08b` |
| The large K = 40 annulus | `k40/k40-moat` | RTX 4090 | `9380e08b` |
| K = 32, crossing test alone | `replay32/replay32-run2` | RTX 4090 | `32a1c4f9` |
| K = 32, crossing test and count | `census/replay32-run1` | RTX 4090 | `b44a7898` |
| Small K = 32 controls with counts | `census/r768` | RTX 4090 | `b44a7898` |

The two long K = 32 examples are the median runs. Each group has one warm-up followed by three timed runs. In the [ordinary records](../release/measurements/records.json), look up the group and then the row's `id`. For `census`, look up the `id` in the [counting records](../source32/measurements/records.json). Engine time includes the GPU work, host composition and requested sample, path or count output. The program stopped this clock before writing its final profile. Separate verification came afterwards.

We checked the source bytes against the archives used for these builds. The 57 files for the ordinary program agree byte for byte across its two revisions. The commits differ in the scripts that organised the experiments. The programs were compiled separately for each value of K and GPU architecture. Counting used six additional files and changes to the host program and build settings.

The accompanying code has since acquired a guard against inner radii below 100. All the rows here have inner radius at least 101. Use these historical sources only for the listed experiments. The seven ordinary CUDA kernels, grid construction and both compositors agree with the accompanying code in both versions. The [earlier comparison of two union–find kernels](../release/README.md) and the May searches are outside this table.

## Inspect the sources

The reconstructed sources contain the upstream witness table. Keep the output of `--write` private. Use the [separate input instructions](../../../distribution/README.md) before reconstructing sources.

Choose a new directory outside the checkout, for example a sibling of the repository. From the repository root run

```sh
python3 -B paper/evidence/tested-source/verify.py --case k40/k40-moat --write ../tested-k40
```

This writes the measured program sources, headers, both original CMake files and their boundary-check script and configuration. The original CMake files also name unrelated targets outside this selection. To prepare just the campaign executable, use a separate directory and add `--isolate`.

```sh
python3 -B paper/evidence/tested-source/verify.py --case census/r768 --write ../count-small --isolate
```

This keeps the exact CMake files as `CMakeLists.txt.original` and removes unrelated targets from the active CMake files. The checker prints example commands to run from the new directory. They label the result `rebuild-` followed by the source revision. **The recorded executable hash identifies the measured binary. A new build may have a different hash.** The binaries are not distributed.

The measurements used Release builds with CMake 3.22.1, GNU C++ 11.4.0 and CUDA 12.4.131. Building requires OpenMP, nlohmann/json 3.11.3 and a CUDA toolkit. CMake can fetch the JSON dependency or take a local source directory through `FETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON`. The build-time boundary check uses Python 3.11+ with mpmath 1.3.0 or the script's uv environment. Use the [ordinary](../release/) and [counting](../source32/) checks to examine the evidence separately.

## What the checker compares

* [sources.csv](sources.csv) gives the SHA-256 of each file in the release and in the two reconstructions. An equals sign repeats the preceding column. A dash omits a counting-only file. The [first patch](to-census.patch) recovers the census program. The [second](to-ordinary.patch) takes that program back to the ordinary one. The checker applies each text change at the indicated line, verifies the old bytes and checks the resulting file digest. An old, unrelated CMake test wrote to the system temporary directory. The first patch spells the leading slash of its output name as `@POSIX_ROOT@`.
* [SHA256SUMS](SHA256SUMS) covers these tables, patches and the two compact record files. The checker matches each build, geometry, verdict, tile count, engine time and profile digest. It reconstructs the argument list from the recorded options and seed. For the argument digest, reduce paths to file names and join the UTF-8 arguments, including the executable name, with one zero byte between neighbours.
* For samples, paths and census files the checker hashes the decompressed bytes. The compact records retain digests for other files, including the original profiles and process logs. Those digests identify the originals where only extracts are distributed. Matching a digest establishes agreement with the record. It cannot establish the correctness of all the unsampled tiles.
