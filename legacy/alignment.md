# What does port number three mean?

[History](README.md) · April and May 2026

Take two lists. Both have four entries. Both put a mark on number three. One mark says that we can get there from the inner circle. The other says that we can get from there to the outer one.

![Two lists each have four entries, yet their third entries refer to different sets of primes.](../paper/figures/slide.svg)

## Move just the left tile

Try [sliding the two tiles](../paper/evidence/slide/) or check all four placements with Node.js 20 or later.

```sh
(cd paper/evidence/slide && node build.mjs --check)
```

Expect exactly one false crossing, with only the left tile raised and the lists joined by position. The third entries are now two different groups. Their nearest points are (26, 35) and (27, 32). Squared distance ten. We allow four.

This December example deliberately combines two incompatible choices. The sliding program retained coordinates. Matching by position works when both neighbours use **the same strip**, clipped to the same region, with its own connections and the same ordering. Either tile may connect two entries via a detour through its interior. That extra information is precisely what we want to send.

## Put every column on the same grid

The decision is recorded at `12cbcff`. The April checker at `811f9da` enumerates columns in one octant and tests the grid, including the neighbours at a diagonal meeting. Try a very small case. This block runs the [historical coverage experiment](docs-cuda-v1/supportive/2026-04-20-codex-coverage-verifier.md) with fewer angular samples. Read the script at the indicated revision first.

```sh
rev=$(python3 legacy/resolve.py 811f9da) &&
git show "$rev:tools/coverage/coverage_verifier.py" |
python3 -B - --r-inner 10000 --r-outer 11024 --k-sq 36 --theta-samples 100
```

Expect 31 towers, 178 active tiles and `status=PASS failures=0`. The checker uses an enlarged envelope from 9,994 to 11,030. These are counts for that verifier. A geometry test cannot tell us whether the program found all the primes.

## Find the join

| Historical step | Read under `tiles-maxxing/` |
|---|---|
| `0307887` | `cpp-campaign-v2/apps/campaign_main.cpp` runs the CPU pipeline. |
| `71867e4` | `cuda-campaign-v2-sqrt-36/apps/campaign_main_cuda.cpp` sends chunks to the GPU. |
| `00a9476` | `cpp-campaign-v2/src/tileop.cpp` and `cuda-campaign-v2-sqrt-36/src/kernel_uf_v2.cu` label only groups visible through the face strips or collar marks. One [overflowing tile](docs-cuda-v1/supportive/2026-04-22-group-overflow-analysis.md) had 130 groups but needed just 54 labels. |
| `966eb80` → `58b47e0` | `cpp-campaign-v2/src/streaming_compositor.cpp` keeps the surviving connections as columns pass. The CUDA driver streams reports into it. |
| `8c91a86` | `cpp-campaign-v2/include/campaign/tileop.h` fixes the 256-byte layout. In `cpp-campaign-v2/src/compositor.cpp` look for `match_io`. It checks the counts, then uses the same position `p` to find a separate group number in each tile. |
| `102b367` | `cpp-campaign-v2/include/campaign/constants.h` moves the grid offset from (1, 1) to (0, 0), giving axis primes owners with nonnegative indices. |

The old name “V2” occurs both on a 128-byte encoding and on a later campaign with 256-byte reports. Use the path and revision together.

A collector can begin before all the work is in. An attempt at overlapping CPU and GPU work at `b0ac301` was reverted at `a70e149`. `efe2a67` returned to it as an option. With Node.js 20 or later, try the related storage question on [seven small columns](../paper/evidence/delivery/).

```sh
(cd paper/evidence/delivery && node test.mjs)
```

Of 5,040 orders, 2,880 make us wait until the last delivery at outer radius 47. At 48, **all** 5,040 do. A crossing can be witnessed early. An unfinished scan cannot exclude one.

[Next · Read the campaigns with both radii in view](search.md)
