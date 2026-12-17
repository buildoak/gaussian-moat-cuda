# Replay the K=34 census on a CPU

The annulus audit and the origin census answer different questions. A pass on the annulus checks the recorded run and its sample. The weighted count from the origin keeps the status `DIAGNOSTIC_NON_CLAIM`. **The saved reports cannot establish the full reachable count or the farthest reachable prime.**

## Run the checks

Start at the repository root with Python 3.10+, CMake 3.22+ and a C++20 compiler with 128-bit integers. The verification build uses nlohmann/json 3.11.3. For an offline build, pass `-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON="$json_root"` to the configure command with the unpacked library source. Otherwise CMake fetches it. Replay itself uses the Python standard library and the local CPU binaries.

~~~sh
build=build/verify
cmake -S verification -B "$build" -DCMAKE_BUILD_TYPE=Release
cmake --build "$build" --target \
  source32_check tile_sample_check span_cert_check postflight_check bz_exact_check
c++ -O3 -std=c++17 paper/evidence/release/check_ranks.cpp -o "$build/check_ranks"
python3 -B paper/evidence/source34/test_source34.py -v
python3 -B paper/evidence/source34/replay.py --build "$build" --ranks "$build/check_ranks"
~~~

The last command reads `measurements/` beside the script. Use `--data DIR` for a package elsewhere. The small regression tests run without a package. A full replay independently ranks the grid and runs a direct search on each control radius.

## What survives the import

* `records.json` keeps the two source revisions, input and executable hashes, tool versions, device, commands with paths reduced to basenames, timings, counters, sample plans, progress times and full postflight report. The projection keeps the SHA-256 of every original receipt file. Hashes of omitted logs and path-bearing originals identify those bytes for someone with the raw receipt.
* The compressed files contain the original census JSON, sampled wire records, control paths and four-window output. Equal payloads share a file named by the SHA-256 of its decompressed bytes. The window check compares both the independent CPU output and the GPU output to the same fixed digest. See [the window experiment](../../../verification/source32/turn/README.md).
* Replay checks the package inventory and `SHA256SUMS`, reconstructs the original receipt checksum list from the saved digests and regenerates `runs.csv` for comparison. The checksums detect changes relative to a trusted copy. They cannot authenticate the machine or prove that the declared executable ran.

## What the CPU recomputes

The five controls have outer radii 478, 768, 2,048, 8,192 and 11,319. The serial and overlapped runs must agree on the census apart from timings, on each saved wire and coordinate path byte for byte, and on the normalized manifest and statistics. The [weighted checker](../../../verification/source32/CHECKER.md) uses `--k-sq 34` and floods each control shell directly. The first four controls save every tile. The largest saves 512 of 838 tiles. The direct search still checks its whole shell.

At radius 24,289,458 the checker rebuilds 67,091 columns and 3,535,361,206 active tile addresses. It verifies the grid hash, all recorded batch checkpoints and the three reported histogram populations. It accounts for concurrent dispatch and composition when bounding the clocks. It also verifies the inner disk and its 60 collar seeds. The 634 primes strictly inside radius 101 enter the disk count once.

The sampler must cover the whole active population. A profile that claims all tiles while the sampler saw only 705 fails this check. The replay counts every eligible class of each saved tile, even when an earlier class selected it. It finds every outer-marked tile by an integer search for primes in the outer collar, including the five-unit halo. [The rank checker](../release/check_ranks.cpp) scans all axis, diagonal and general candidates using the recorded v2 seed. For high pressure, only the saved samples and the 32 reported leaders are available for comparison. An omitted high-pressure candidate could escape detection.

The CPU checkers reconstruct the 229 meaningful wire bytes and all 128 weighted slots of each saved sample. For the large shell, they compare the population against the fixed reference of 8,944,826,920,097 primes in [the checker](../../../verification/source32/check.cpp). They test the reported endpoint for primality, a predecessor and the absence of a farther neighbour in one jump. They also rebuild the static annulus postflight report, including its warnings. A compatible but incorrect aggregate count can pass. Reconstructing the 512 sampled tiles leaves the other tiles and their global joins unchecked.

## Validate or import an original receipt

These commands are for a completed extraction. Set `raw` to the directory containing `receipt/`, `evidence.sha256`, `measure.log` and `return.code`. Set `inputs` to the trusted `SHA256SUMS` from the original staged input packet. The campaign revision is `fffa7205e772e96de3b5de747430bbe6aed4629a`. The two independent window programs come from `204757e7f75a48ca180d95d3f253d56de4a89dd9`. This reader expects the recorded RTX 4090 or RTX 5090 configuration and the stock dispatcher memory budget.

~~~sh
script=paper/evidence/source34/replay.py
python3 -B "$script" --build "$build" --ranks "$build/check_ranks" \
  --inputs "$inputs" --validate "$raw"
python3 -B "$script" --build "$build" --ranks "$build/check_ranks" \
  --inputs "$inputs" --collect "$raw" --data "$fresh"
~~~

`--validate` discards the temporary package after checking it. `--collect` performs the same checks and moves the verified package to a fresh directory. Set `fresh` to a new path whose parent exists. The importer verifies all original file digests, the packet, command arguments, process outcomes, control tests, window logs and postflight bundle before releasing the projection. Keep the original extraction separately. Commands stored in it are read as data.
