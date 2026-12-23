# Check the single GPU census at K = 34

The annulus audit and the origin census answer different questions. A pass on the annulus checks the recorded run and its sample. The weighted count from the origin keeps the status `DIAGNOSTIC_NON_CLAIM`. **The sampled reports alone cannot establish the full reachable count or the farthest reachable prime.**

## Saved records

Start at the repository root with Python 3.10 or later. These checks use the standard library and work without Git history, a compiler or a witness table.

~~~sh
python3 -B paper/evidence/source34/count.py
python3 -B paper/evidence/source34/test_source34.py -v
~~~

Expect agreement on 6,712,781,530,440 reachable primes and seven passing tests. The first command compares [the two-machine result](../connectivity/split34/joined.json) with the saved run. The tests exercise the receipt reader on small examples. To join the two frontiers again, follow [the separate replay](../connectivity/).

## Four tiles

The [current checker](../../../verification/source32/) covers K = 32. For K = 34, extract the checker sources from [the archived revision](../../../legacy/) `267ab1f` into a fresh directory. Use a checkout with that Git history, a POSIX shell and `tar`. Keep the same shell for the later commands.

~~~sh
set -eu
rev=$(python3 legacy/resolve.py 267ab1f)
work=$(mktemp -d)
git archive -o "$work/checkers.tar" "$rev" verification/CMakeLists.txt \
  verification/cmake verification/include verification/src \
  verification/postflight/src verification/source32
tar -xf "$work/checkers.tar" -C "$work"
python3 -B "$work/verification/source32/turn/replay.py"
~~~

Two tiles near the endpoint give a small example. Start at the endpoint and aim for the prime 48 units to the left and 54 down. All 720 shortest walks take 43 jumps. Each leaves the first tile's halo for seven consecutive landings. The other two tiles straddle the limit of the old packing scheme.

With a C++20 compiler supporting 128-bit integers, `gzip` and `cmp`, reconstruct the four reports and compare them byte for byte with the saved output.

~~~sh
c++ -std=c++20 -I"$work/verification/include" \
  "$work/verification/source32/turn/expected.cpp" -o "$work/expected"
"$work/expected" > "$work/windows.txt"
gzip -dc paper/evidence/source34/measurements/*.windows.gz | cmp - "$work/windows.txt"
grep '^tile' "$work/windows.txt"
~~~

Expect a silent comparison and four rows giving 2,334, 2,010, 2,551 and 2,483 owned primes. These four examples were chosen separately from the sample of 512.

## The CPU audit

Use the extracted sources above and [restore the witness table](../../../distribution/README.md) in the current checkout. The Python reader checks both campaign headers. Use CMake 3.22+ and the C++20 compiler. For an offline build, set `JSON_SOURCE` to the absolute path of the unpacked nlohmann/json 3.11.3 source and add `-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON="$JSON_SOURCE"` to the configure command. Otherwise CMake fetches it.

~~~sh
python3 -B distribution/prepare_table.py --check
build="$work/build"
cmake -S "$work/verification" -B "$build" -DCMAKE_BUILD_TYPE=Release
cmake --build "$build" --target \
  source32_check tile_sample_check span_cert_check postflight_check bz_exact_check
c++ -O3 -std=c++17 paper/evidence/release/check_ranks.cpp -o "$build/check_ranks"
python3 -B paper/evidence/source34/replay.py --build "$build" --ranks "$build/check_ranks"
~~~

The last command reads `measurements/` beside the script. Use `--data DIR` for a package elsewhere. This is a substantial CPU job. It ranks the full grid and runs a direct search on each control radius. Look for `Five control pairs matched the direct CPU floods and path checks.` and the final status `DIAGNOSTIC_NON_CLAIM`.

## What survives the import

* `records.json` keeps the two source revisions, input and executable hashes, tool versions, device, commands with paths reduced to basenames, timings, counters, sample plans, progress times and full postflight report. The projection keeps the SHA-256 of every original receipt file. Hashes of omitted logs and path-bearing originals identify those bytes for someone with the raw receipt.
* The compressed files contain the original census JSON, sampled wire records, control paths and four-window output. Equal payloads share a file named by the SHA-256 of its decompressed bytes. The window check compares both the independent CPU output and the GPU output to the same fixed digest. See [the four tiles](#four-tiles).
* Replay checks the package inventory and `SHA256SUMS`, reconstructs the original receipt checksum list from the saved digests and regenerates `runs.csv` for comparison. The checksums detect changes relative to a trusted copy. They cannot authenticate the machine or prove that the declared executable ran.

## What the CPU recomputes

The five controls have outer radii 478, 768, 2,048, 8,192 and 11,319. The serial and overlapped runs must agree on the census apart from timings, on each saved wire and coordinate path byte for byte, and on the normalized manifest and statistics. The archived `source32_check` accepts `--k-sq 34` and floods each control shell directly. The first four controls save every tile. The largest saves 512 of 838 tiles. The direct search still checks its whole shell.

At radius 24,289,458 the checker rebuilds 67,091 columns and 3,535,361,206 active tile addresses. It verifies the grid hash, all recorded batch checkpoints and the three reported histogram populations. It accounts for concurrent dispatch and composition when bounding the clocks. It also verifies the inner disk and its 60 collar seeds. The 634 primes strictly inside radius 101 enter the disk count once.

The sampler must cover the whole active population. A profile that claims all tiles while the sampler saw only 705 fails this check. The replay counts every eligible class of each saved tile, even when an earlier class selected it. It finds every outer-marked tile by an integer search for primes in the outer collar, including the five-unit halo. [The rank checker](../release/check_ranks.cpp) scans all axis, diagonal and general candidates using the recorded v2 seed. For high pressure, only the saved samples and the 32 reported leaders are available for comparison. An omitted high-pressure candidate could escape detection.

The CPU checkers reconstruct the 229 meaningful wire bytes and all 128 weighted slots of each saved sample. For the large shell, the archived `verification/source32/check.cpp` expects 8,944,826,920,097 primes, the [disk population](disk34.tsv) less 634. The checkers test the reported endpoint for primality, a predecessor and the absence of a farther neighbour in one jump. They also rebuild the static annulus postflight report, including its warnings. A compatible but incorrect aggregate count can pass. Reconstructing the 512 sampled tiles leaves the other tiles and their global joins unchecked.

## Historical files

The CUDA instructions, worked examples and Lean theorem belong to the historical tree. Inspect them from the repository root with [the resolver](../../../legacy/resolve.py).

~~~sh
rev=$(python3 legacy/resolve.py 267ab1f) &&
git show "$rev:verification/source32/README.md"
~~~

Look for “The large disk at 34”. The five control pairs come first. The GPU commands assume a complete historical checkout with the campaign sources, witness headers and CUDA tools. The small extraction above supplies CPU checkers only. A fresh run has its own build identity.

| Question | Path at that revision |
|---|---|
| Why can the old layout reverse two distances on port three? | `verification/source32/wrap/README.md` |
| What do the four selected tiles report? | `verification/source32/turn/README.md` |
| Which weights and maxima does the CPU test? | `verification/source32/CHECKER.md` |
| What does the Lean theorem `missed` assume about the reports, totals and prime counts? | `formal/TileOp/Disk34.lean` |
| How were the three [population rows](disk34.tsv) obtained? | `paper/evidence/k32-coverage/check-34.sh` and `paper/evidence/k32-coverage/counts/disk34.tsv` |

The local population table preserves the original bytes. For each squared radius it gives the two odd residue-class counts, the number of axial primes and the [closed octant total](../k32-coverage/#counting-without-estimating-density).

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
