# What survives a join?

[Earlier prototypes](../) · [The algorithm](../../../paper/editions/03-algorithm.md) · [The proof](../../../paper/editions/04-correctness.md)

In [this three-column example](fixture.json), the scanner has four contacts to remember after A, two after B and **none** after C. Has it lost the crossing?

Run from the repository root with Node.js 20 or later. No packages are needed.

```sh
node legacy/archaeology/checks/check-fixture.mjs
```

Look for `[ 4, false ]`, `[ 2, false ]`, `[ 0, true ]`. The path reaches the outer mark in C. No further column needs to know which contacts belong together, but the answer must stay positive. The program checks the connected groups by both graph traversal and union–find. It also verifies [the input and expected answers](fixture.txt) for the C++ scanner below.

## Try to break the argument

Run one file as above or run all ten in a POSIX shell.

```sh
for check in legacy/archaeology/checks/*.mjs
do
  node "$check" || exit 1
done
```

| Program | Observation to check |
|---|---|
| [A detour](check-module3-example.mjs) | In a graph of three tiles the walk must leave A and return to it. |
| [Filtering](check-pseudocode.mjs) | The axis exception saves 103i. A one-slot buffer must reject partial output. |
| [Boundary](check-boundary-counterexample.mjs) | The closest one-step destination has squared radius 1,000,465. See [the question](../). |
| [Cover](check-cover-independent.mjs) | On 60 small rings, every tile owning a point can see the other end of each allowed edge in its enlarged square. |
| [Corner](check-reviewer-exhaustive.mjs) | Try all 65,536 subsets of 16 lattice points near a corner. Check the groups of copies against a walk on the whole set. |
| [Geometry and frontier](check-proof-model.mjs) | 783 geometry cases and 36 graph cases, including both Gaussian primes and arbitrary subsets. |
| [Contract the ports](check-port-contraction.mjs) | On 512 synthetic grids compare the port graph and the graph of local groups after each of three columns. |
| [Three columns](check-fixture.mjs) | The positive survives the disappearance of the last contact. |
| [Scheduling](check-schedule.mjs) | A column of ten stays in one batch even with target eight. Two pieces of eight and two can deliver it. Then try 500 generated schedules. |
| [Real tiles](check-real-tile.mjs) | The first of eight candidates has 2,506 primes in its enlarged square. It joins ports 5 and 6. Its neighbour joins 6 and 7. See [the walks](../../../paper/evidence/bridge/). |

These are finite tests. The sixteen-point fixture allows arbitrary occupied sites. It establishes no Gaussian-prime crossing. The formal statements and their assumptions start in [Read.lean](../../../formal/Read.lean).

## Compare with the host code

These separate checks use the C++ sources in this checkout. They were exercised on macOS with Apple Clang 17. Use the same shell for the following blocks. Keep assertions enabled for the layout test.

```sh
set -e
out=$(mktemp -d)
checks=legacy/archaeology/checks
cpu=tiles-maxxing/cpp-campaign-v2
gpu=tiles-maxxing/cuda-campaign-v2-sqrt-36
c++ -std=c++20 -DK_SQ=36 -I"$cpu/include" -I"$gpu/include" \
  "$checks/check-layout.cpp" -o "$out/layout"
"$out/layout"
c++ -std=c++20 -O1 -DK_SQ=36 -I"$cpu/include" \
  "$checks/grid-reference.cpp" "$cpu/src/grid.cpp" -o "$out/grid"
"$out/grid"
c++ -std=c++20 -DK_SQ=36 -I"$cpu/include" "$checks/check-composition.cpp" \
  "$cpu/src/streaming_compositor.cpp" "$cpu/src/grid.cpp" -o "$out/compose"
"$out/compose" "$checks/fixture.txt"
```

Expect 32,768 flag reads, eight rings with 181 tiles in total, then the three frontier sizes 4, 2, 0. The composition test also tries to declare a negative before the last column arrives. The scanner must refuse.

### Five reports

This optional cross-check requires the [separate witness table](../../../distribution/README.md) and `shasum`. The JavaScript program uses seven fixed primality witnesses. The C++ program independently enumerates the sites and applies the campaign primality test. Each digest covers all ordered prime coordinates, both boundary marks per prime and the full 256-byte report as hex. Both programs use row order.

```sh
python3 -B distribution/prepare_table.py --check
c++ -std=c++20 -DK_SQ=36 -I"$cpu/include" -I"$cpu/src" \
  "$checks/check-reference.cpp" "$cpu/src/primality.cpp" \
  "$cpu/src/tileop.cpp" "$cpu/src/union_find.cpp" -o "$out/report"
node "$checks/check-real-tile.mjs" > "$out/model"
awk 'length($1)==64' "$out/model" > "$out/digests"
test "$(wc -l < "$out/digests")" -eq 5
while read -r expected x y inner outer
do
  "$out/report" "$x" "$y" "$inner" "$outer" > "$out/report.txt"
  test "$(shasum -a 256 "$out/report.txt" | cut -d ' ' -f1)" = "$expected"
  echo "$x $y PASS"
done < "$out/digests"
```

Expect five matching reports, starting at (19,999,744, 70,206,976). This checks the illustration selected for its two detours. It cannot establish how often such detours occur.

### Two synthetic tests

For the first block, set `gtest` to the directory containing `include/gtest` and `src/gtest-all.cc` in a local GoogleTest 1.15.2 source tree. The test reuses the full-history oracle from the [streaming tests](../../../tiles-maxxing/cpp-campaign-v2/tests/test_streaming_compositor.cpp). Expect one passing test over 1,000 grids.

```sh
c++ -std=c++20 -DK_SQ=36 -DNDEBUG -I"$cpu/include" -I"$gtest/include" -I"$gtest" \
  "$checks/coordinator-frontier-check.cpp" "$cpu/src/grid.cpp" \
  "$cpu/src/streaming_compositor.cpp" "$cpu/src/compositor.cpp" \
  "$gtest/src/gtest_main.cc" "$gtest/src/gtest-all.cc" -pthread -o "$out/frontier"
"$out/frontier" '--gtest_filter=PaperComposition.*'
```

For the second, set `json` to the include directory containing `nlohmann/json.hpp` (tested with 3.12.0). This macOS command links just the relevant application helpers. Expect six cases, including an overflow in an already produced batch after the scanner has seen a crossing. A synthetic dispatcher supplies the reports. No GPU runs.

```sh
c++ -std=c++20 -DK_SQ=40 -DNDEBUG -ffunction-sections -fdata-sections \
  -I"$cpu/include" -I"$gpu/include" -I"$cpu/src" -I"$json" \
  "$checks/coordinator-scheduler-check.cpp" "$cpu/src/grid.cpp" \
  "$cpu/src/streaming_compositor.cpp" "$cpu/src/snapshot.cpp" \
  "$cpu/src/sha256.cpp" -Wl,-dead_strip -o "$out/scheduler"
"$out/scheduler"
```

## Where these files came from

These experiments survived with the September 2026 manuscript drafts outside Git. They have no historical commit to resolve. The six C++ sources, the two fixture files and the six JavaScript files listed below retain their original bytes. The old section numbers refer to those drafts.

| Earlier location under `paper/` | Original files |
|---|---|
| `figures/` | `check-module3-example.mjs` |
| `algorithm-research/09-domain-overflow/` | `check-pseudocode.mjs` |
| `algorithm-research/12-report-packing/` | `check-layout.cpp` |
| `algorithm-research/14-real-tile/` | `check-reference.cpp` |
| `algorithm-research/16-grid-composition/` | `grid-reference.cpp` |
| `algorithm-research/18-composition/` | `check-composition.cpp`, `coordinator-frontier-check.cpp`, `fixture.json`, `fixture.txt` |
| `algorithm-research/19-execution/` | `coordinator-scheduler-check.cpp` |
| `algorithm-research/20-whole-paper-audit/` | `check-boundary-counterexample.mjs` |
| `algorithm-research/22-section4/` | `check-cover-independent.mjs`, `check-proof-model.mjs`, `check-reviewer-exhaustive.mjs` |

Four other experiments were embedded in larger programs that generated figures or checked drafts. These standalone versions preserve the indicated calculation lines, adding imports and a way to read the answers. The three-column test now checks the saved fixture instead of writing it. The real-tile test prints digests so the host comparison can run separately.

| Standalone check | Calculation retained under `paper/` |
|---|---|
| `check-fixture.mjs` | `figures/build-module34-composition.mjs` lines 12–83 |
| `check-real-tile.mjs` | `figures/build-module32-real-tile.mjs` lines 13–61, 64–72, 74–79, 89–93 and 100–103 |
| `check-schedule.mjs` | `figures/build-module35-execution.mjs` lines 13–71 |
| `check-port-contraction.mjs` | `algorithm-research/23-section4-notation/verify.mjs` lines 35–97 |
