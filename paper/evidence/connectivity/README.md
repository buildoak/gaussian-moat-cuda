# How many ways across?

At width 15,636 two components cross our octant. At 15,637 one still crosses, and every crossing uses the same 792 jumps. We can check the count at both widths and reconstruct the entire [table of 15,778 widths](../../diagrams/data/survival.tsv) from the saved calculations.

Run from this directory with Python 3.12 or later, the standard library and assertions enabled.

```sh
python3 -B check.py
```

The last line should read `PASS (saved evidence)`. The check reads [the figure data](../../diagrams/data/), neighbouring measurements and [the island records](../../../verification/island/). It writes nothing. It checks file digests, arithmetic, geometry and agreements between calculations. It takes the prime enumerations, search results and individual deletion measurements as inputs. The following replays separate those assumptions.

## From one width to all widths · §§6.5.1–6.5.3, D.8

Fix squared jump limit 36, inner radius 80,000,000 and the closed octant 0 ≤ x ≤ y. Each [direct scan](widths/scans/) gives a complete merged result at one width. These gzip files contain the original JSON bytes. The last four entries of each source bin give the integer part of the maximum radius, the number of components at that maximum, their total starts and their largest start count. A component in the widest scan with maximum squared radius M contributes every one of its starts through width `isqrt(M) - 80000000 + 6`. Stop on first reaching the nearer outer collar. No jump can skip it.

Two starts may need a detour outside a narrower band to meet. At 4,096, grouping them in the widest graph gives 2,005 crossing components. The scan at 4,096 finds 2,013. To recover the actual counts the [weighted sweep](widths/layers.cpp) records [steps](widths/steps.tsv), [unions of groups of starts](widths/merges.tsv) and [last successful widths](widths/expiry.tsv). The [reducer](widths/table.py) reverses these unions in decreasing width order. At 8,192 and 15,790 there are exactly 2,242,158 groups touching the inner collar. Since groups can only merge, the partition is unchanged between them.

To rebuild the first 8,180 widths under two different divisions of the columns, run

```sh
out=$(mktemp -d)
sh widths/replay.sh "$out/layouts"
```

Expect `SAME_CURVE 8180`. Both layouts returned the same expiry table, stored once. Their two sets of merger and step records differ. The check compares all counts and the net change in the histogram of group sizes at each width. [The width check](width_check.py) also tests all 11 independent choices of outer radius, including 6,162 and 6,163. These scans share the prime routine. Only the merged results are included here.

## Which jumps are compulsory? · §§6.5.3–6.5.6, D.9

* [At 6,163](cuts/meeting.txt) a walk of 7,023 jumps contains just one newly admitted prime. The two searches with that prime deleted reach disjoint sets of 199,004 and 322,564 vertices. The walk shows sufficiency. The searches exclude a detour in the component.
* [The 51 starts](cuts/component.json) and [the 152 starts](cuts/second.json) account for the last two groups. The [two walks](../../diagrams/data/A.xy) [to F](../../diagrams/data/B.xy) share 811 jumps and 1,612 primes including F. The [chain test](cuts/check_pair.cpp) separates the graph into 812 pieces after removing those jumps. Shared edges alone would only give an upper bound.
* [The deletion maxima](../../diagrams/data/deletions.tsv) and [2,423 individual searches](../../diagrams/data/flood.tsv) agree for the 51-start component. For the other component, [2,225 candidates](cuts/candidates-15636.tsv) have [separate searches](cuts/second.tsv). A jump becomes compulsory within its component when the finishing collar moves beyond the maximum after deletion. At 15,636 either component can supply a crossing, so a minimum cut must break both. The [table](cuts/pairs.tsv) ends at 792 × 746 = 590,832 pairs of jumps. At 15,637 the 152-start component falls short.
* The [rectangles](../components/) follow both components beyond the annulus. At width 15,636 the endpoint F lies outside the outer circle. The annular search starts from a prime inside the band.

The following **expensive CPU replay** requires a little-endian Linux host, GNU C++20 with 128-bit integers, Python 3.12 and a fresh output directory. Keep assertions enabled.

```sh
out=$(mktemp -d)
sh cuts/replay.sh "$out/components"
```

It enumerates three components at width 15,790 and again at their respective last crossing widths. It reconstructs the walks to F, checks the intersections, rejects the 7,000-edge control pair, repeats the deletion trials and checks the merger at 6,163. Expect `PASS (three components and all deletion trials)`. This local work cannot exclude a crossing elsewhere in the octant. That step uses the full scans.

## The disk cut in two · §§6.3, D.7

The two sweeps each exported a binary frontier and a census record. Their individual verdicts were unresolved. The [first join](split34/join.py) matches contacts by ordinal within each row. The [second program](split34/rounds.py) reads the binary summaries independently and propagates reachability one edge at a time. Its input reader now accepts the decompressed frontier files directly. On a little-endian host run

```sh
python3 -B split34/replay.py
```

It decodes both compressed pairs in temporary storage, repeats the [join](split34/joined.json) including 1,021,810 effective unions, then checks [all 15 levels](../../diagrams/data/rounds.csv) and the [chain to the last seven primes](split34/chain.json). Expect `PASS (two joins, all 15 levels and the last chain)`. The count including the 634 interior primes is 6,712,781,530,440. A single left-to-right passage misses 667,933,670. Both joins rely on the local summaries. See the [one-device comparison](../source34/) and [five timed joins after warm-up](split34/timing.csv). The reported median of 6.47 seconds excludes decompression.

## The walks from zero · §§6.2, 6.4.2, D.5–D.6

Each byte c represents the jump `(c // 11 - 5, c % 11 - 5)`. At K = 26 and 32 the first byte takes us from zero to (1,1). Table 6.4 omits that jump. To check every landing independently, use a C++20 compiler supporting unsigned 128-bit integers and run

```sh
out=$(mktemp -d)
sh origin/replay.sh "$out/walks"
```

Expect `NEGATIVES_PASS` and three accepted walks of 667,793, 1,745,301 and 1,647,956 jumps from zero. The last walk is regenerated from the raw stride-256 trial before comparison. For K = 34 and 36 see [the other origin walks](../../../verification/origin-walk/).

The search sources [26](origin/search26.cpp) and [32](origin/search32.cpp) use macOS memory units. [The timed stride version](origin/stride.cpp) uses Linux units. The searches require the separate campaign witness header. The checkers and shortcut replay above do not. The [16 trials](origin/measurements.jsonl) use strides 32, 64, 128 and 256. Each [median](origin/summary.json) excludes round zero. Equal queue priorities can yield different valid walks. See [the first tie](origin/tie.json) and [the comparison with fixed tie order](origin/ordered.json).

For the K = 26 disk, [the saved census](origin/disk.json) counts 14,542,615,005 reachable primes. The [source adaptation](origin/disk-source.py) changes the jump bound of the [whole-disk checker](../../../verification/whole32/). To repeat the **large CPU census**, run

```sh
here=$PWD
out=$(mktemp -d)
(
  cd "$out"
  A="$here/../../.." python3 -B "$here/origin/disk-source.py"
  SHA_DIR=. sh build.sh
  ./whole32 --radius 1015645 --parts 8 --jobs 2 --dir fresh > census.json
  cmp census.json "$here/origin/disk.json"
)
```

## Measurements and the island · §§6.4–6.6, D.10

[The 25 single-device runs](summary.csv) include four paired census scans and ten path-cost scans. [The checker records](checked.csv) distinguish a sampled audit from a walk check. [The histogram comparison](histogram.csv) counts shared samples, and [the paired measurements](../../diagrams/data/comparison.json) preserve the order and timing boundaries. All five traced runs had the same [chain](cuts/trace.json). Its 144 inner and 44 outer joins plus the final bridge give 189 of 54,719,679 recorded joins. These records cannot validate unsampled tiles or repeat the GPU timings.

The [width 15,782 walk](../release/measurements/runs.csv) is a prefix of the [15,787 walk](cuts/walk.xy). The island starts elsewhere. Row `edge36-w65536` in [the supplementary measurements](../supplement/measurements/runs.csv) binds the [62,635-jump crossing](../../diagrams/data/island/crossing.json.gz) to its digest. The [separate census and separation test](../../../verification/island/) start from its first prime. Reflection gives 2 × 107,983,662 − 95 = 215,967,229 primes. The enclosing curve establishes separation subject to the cut check. Only the census measures population.

## Repeating a full width sweep

For a **fresh enumeration** on a Linux CPU host, use the following commands from this directory. The controls are small. The last two programs each enumerate billions of primes. The example repeats one of the 11 direct scans and the 6,906-strip weighted calculation. Each must run in a fresh directory.

```sh
set -eu
here=$PWD
out=$(mktemp -d)
cp widths/*.cpp widths/*.hpp widths/*.py "$out/"
(
  cd "$out"
  src=$(cat direct.cpp seam.hpp sha256.hpp | sha256sum | cut -d' ' -f1)
  for p in direct primal_check; do
    target=$p
    if [ "$p" = direct ]; then target=starts; fi
    g++ -std=c++17 -O3 -pthread -DDIRECT_SQ=36 -DDIRECT_LANES=8 \
      "-DDIRECT_SOURCE_SHA=\"$src\"" "$p.cpp" -o "$target"
  done
  g++ -std=c++17 -O3 -pthread layers.cpp -o layers
  python3 -B controls.py
  python3 -B verify_mr.py
  python3 -B test.py
  ./starts --inner 80000000 --outer 80015790 --jobs 4 --slab 128 > scan.json
  gzip -dc "$here/widths/scans/15790.json.gz" | cmp - scan.json
  ./layers 80000000 8192 0 0 8192 16
  python3 -B table.py . | cmp - "$here/widths/counts.tsv"
)
```

The direct scan above processes the full band in one invocation. The saved calculation joined 64 vertical strips, or 24 at widths 6,162 and 6,163. For the second weighted layout replace the penultimate argument of `layers` with 4095 in a fresh directory.
