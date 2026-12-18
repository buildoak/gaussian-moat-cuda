# How far can an impala get by jumping on primes?

[Read the paper](paper/main-appendix/paper.pdf) · [Nine questions for an impala](paper/experiments/) · [Check the calculations](paper/evidence/) · [Lean proofs](formal/) · [How to cite](CITING.md)

I can give you a perfectly good path across a ring of Gaussian primes.

```
(19,44) → (19,46) → (20,47) → (20,49) → (20,51) → (20,53)
```

Your only problem is getting to the first one.

Put an impala at the origin of a sheet of graph paper. Allow it to jump up to two units at a time. Every landing has to be on a Gaussian prime. For the points above this just means that if you square the two coordinates and add them up you get an ordinary prime. Try 19² + 44² = 2297.

How would you prove that, regardless of how much time you give the impala, it will never get to (19,44)?

![At jump length two, the ring from 35 to 47 admits a crossing from the origin. Moving the outer radius to 48 blocks all crossings. Farther out, from 46 to 58, a path crosses again but the origin cannot reach it.](paper/evidence/four/comparison.svg)

The interesting bit is in the middle picture. I cheated a little bit in favour of the animal. I allowed it to start on **any** of the nine primes in the green band. The picture shows one eighth of the plane. You get the rest by reflections. It still couldn't get to the blue one. And there is no way to jump over either band.

You can check the whole thing with a pencil. Or [move the circle yourself](paper/evidence/four/). Now give the impala a jump of six. We are going to do the same exercise at a radius of eighty million.

## What exactly do I have to tell my neighbour?

I spent quite a bit of 2026 trying to answer this question.

Nobuyuki Tsuchimura [showed how to forget primes](https://www.keisu.t.u-tokyo.ac.jp/data/2004/METR04-13.pdf) as you go. Once you have moved far enough you will never need to make another jump to an old prime. You do need to remember which of the primes still in front of you are connected through the ones you have thrown away.

I wanted to give a square somewhere near the end of the computation to a GPU **before we had even started at the beginning**. Let it find its own primes, try all the jumps, write down the answer and forget the primes. Then do a couple of billion such exercises independently.

Here is the rather lovely thing that made it work.

![Two real tiles share a strip. In the first tile a path joins ports 5 and 6. In its neighbour another joins 6 and 7. Both routes leave the strip.](paper/figures/module323-real-mapping.svg)

Give the two neighbours a strip of land in common. Ask them to count the groups of primes connected by paths *entirely inside the strip*. Both get sixteen. Ask them to put these groups in the same order. We can now talk about group number six without exchanging a single pair of coordinates.

Now let them use the rest of their respective squares. The left neighbour can take us from group five to group six. The right one can take us from six to seven. So we can get from five to seven. Neither neighbour had to know that.

Where shall we meet? The two of us can pick out the [same first prime of group six](formal/farm/). So let's meet there.

I've just added two jumps to your walk. Can you [get rid of them with a pencil](paper/evidence/release/thirty/#where-shall-we-meet)?

This little job is called **TileOp**. The report for one tile, including all four sides, fits in 256 bytes in the CUDA implementation. There are some rather entertaining ways of getting the answer wrong while trying to fit it into those 256 bytes. [Try throwing away a few repeated entries](paper/evidence/release/ports/), or [erase just one jump](paper/evidence/errors/).

[Independent Tile Operators for Gaussian Moat Computation](paper/) is the long explanation of how I got here, what has to be true for this trick to work, how to put the squares back together, how much you can forget after doing so and how I tried to find out whether I had actually written the program described in the paper.

## What came out of it?

I use **K** for the square of the longest jump. A crossing means that *some* prime in the inner band can get to the outer band. If there is no such path, we have found a moat. The converse is the trap in the first picture.

| K | Question | Answer and how to check it |
|---:|---|---|
| 32 | Can we reproduce Tsuchimura's farthest prime **and** the size of its component in one octant? | In 0 ≤ x ≤ y the [GPU](paper/evidence/source32/) and a [separate CPU program](verification/whole32/) both give (1,879,505, 2,106,442) and 103,711,268,594 reachable primes. |
| 34 | And the next line of the table? | (3,587,889, 24,023,000) and [6,712,781,530,440 primes](paper/evidence/source34/). We checked the last prime separately. I have only one GPU measurement for the count. |
| 34 | Both primes are on my farm. Can I get from one to the other without leaving it? | [Try giving the farmer more land.](paper/evidence/turn/) Even with 16 units of his neighbour's farm he cannot do it. At 17 he has 480 shortest walks to choose from. |
| 36 | Which two of the 30 primes on the fence would you keep? | [Keep A and D.](paper/evidence/release/thirty/) We still have 24 shortest walks. Give me a third prime and I can make it 32. |
| 36 | List the primes in one octant in order of distance from zero. How far apart can two neighbours on the list be? | [More than 34 million units.](verification/island/#how-far-apart-can-two-consecutive-primes-be) Their distances from zero differ by less than 0.00000003. Only one can be reached from zero. |
| 36 | Start the ring at 80,000,000. What's the largest whole number of units I can get across? | [15,787 units.](paper/evidence/release/) At 15,788 none of the reachable primes gets close enough to the outer circle. |
| 36 | What if I start at 72,739,560? | [32,752 units.](verification/direct-annulus/) The May run tested 32,768. |
| 36 | Can I find a long walk just beyond the reported reach of the origin? | [62,636 primes.](verification/island/) I can also give you a small boundary to check why the impala can't use this path. |
| 36 → 40 | Can we get off this island? | [Try to break the jump into two.](paper/evidence/split/) I can get you to an island of four primes. Whatever route you took to get there, [I know the jump you used to get in.](formal/island/shore/) |
| 36 | I’ll give you a ring 575,162 units wide. Can I predict where you will start? | [One prime up to symmetry.](paper/evidence/bet/) Take one unit off the width and you can start at either of two primes in the octant. |
| 36 | Bring the outer circle in to 66,297,536. May I finish on a different prime? | [I can get you there a jump sooner.](paper/evidence/runner/) The [proof of the minimum](formal/enclosure/price/) lets you go anywhere in the plane. |
| 36 | Two jumps looked fine until I checked the prime in the middle. How many do I need now? | [123 jumps.](paper/evidence/bypass/) Choose how to make them. There are 4,245,696,000 ways to get to the same dot. |
| 40 | I shall invent roads between 205 pairs of primes. How many of the 256-byte reports will change? | [None. Now shrink the tiles.](paper/evidence/witness-table/letters/) |
| 40 | Take away one prime. How many ways can I now go eight units straight up as fast as possible? | [One for every pixel on a 640 × 480 screen.](paper/evidence/columns/) |
| 40 | That little detour costs me 47 jumps. Can I do better if I change my mind earlier? | [Try walks 401 and 385.](paper/evidence/columns/reunion/) |
| 40 | Can I find a barrier for jumps of length √40? | [A ring from 855,000,001 to 855,262,145](reference/archive/campaign-ledgers/k40-w524288-fine-and-855000001-audit-20260516.md) took 2,689,814,835 tiles. [I did it again in December.](paper/evidence/release/#twice-around-the-big-ring) |
| 40 | Can you guess one jump out of 162,855 if I tell you just the last prime? | [Give it a try.](paper/evidence/exit/) |
| 40 | What if I take that jump away? | [Move the outer circle half a unit](paper/evidence/finish/) and see what happens to three different ways of crossing the ring. |
| 40 | Now let me finish anywhere. How wide can the ring be at 855,000,001? | [208,012 units](verification/direct-walk/far40.json). At 208,013 the [CPU sweep](verification/direct-annulus/) finds no way across. |
| 40 | What if I move the last dot eight units to the left? | Another prime. In the right place to finish. And [here are all 24 primes](formal/neighbor/) you could ever get to if you started on it. |

The long paths come with coordinates. For an assertion that *no* path gets through one of the large rings, I still have to trust a complete computation. At the three width limits above there is an [independently written CPU search](verification/direct-annulus/) which even lets the impala land on some composite numbers. It still gets stuck. The [Lean development](formal/) proves the mathematics of the method and checks particular examples. The large machine runs are separate evidence.

### Hasn't this problem been solved?

Yes. [OpenAI proved](https://github.com/openai/math/tree/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026) that for any fixed jump limit there is a finite bound on the size of **every** connected component. [John Tinsman](https://doi.org/10.20944/preprints202612.0779.v1) subsequently reported exact endpoints for three jump limits. If you want to know how far the animal starting at zero can get, do read his paper.

I started playing with Gaussian primes in February. I put the first version of the tile code on GitHub on [20 March](https://github.com/buildoak/gaussian-moat-cuda/tree/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/tile-probe). A draft explaining that version followed [five days later](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf). The aligned tiles and the CUDA implementation were on GitHub in May. I spent September and the beginning of October trying to explain them.

I came across John's paper in December while doing what I thought would be the final read of mine. He credits [the sieve](tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu) in §3.2 and the [May results](reference/cuda-band-results-ledger.md) in his references. Naturally, having been told exactly where the impala stopped, I went off to look for a crossing on the other side.

I also wanted to know how to get there. So I took the two coordinates of his last prime for √34 and [looked for my own way back to 1+i](verification/origin-walk/). Took 10,489,765 jumps. For six it took 29,341,098. You can check both trips one byte at a time. [Try dividing by 409](paper/evidence/sieve/) to see what happened to the 250th jump on a walk we threw away.

And what if he just gives us the answers and we try to check them? For each of six jump lengths John gives us [a walk](verification/compare-paths/) and [a line](verification/compare-curves/). We followed all 597,684,171 positions on the walks and looked for every possible way of jumping across the lines. I particularly recommend [this attempt](paper/figures/escape.svg). Three to the left and three up. What goes wrong?

On the longest walk we went to 199,462 primes twice. Can I just cross out the second visit to each of them? [Try it.](verification/compare-paths/VISITS.md) I've added a small detour to the walk at the top of this page.

I ended up [using his line a second time](verification/compare-curves/#outside). It allowed me to turn a question about trillions of lattice points into a question about 1,030 primes. Which is how I know where you are going to start.

[Here are the dates, early drafts, code and results](reference/tileop-history.md), including something I had managed to get precisely backwards in March.

## Run something

For the short tour run `python3 -B paper/check.py` with Python 3.10 or later. Add `--walks` to check the individual jumps in the annuli or `--origin` for the trip from 1+i. The [guide](paper/#what-can-i-check-right-now) also gives the commands to compare the recorded GPU answers with the CPU programs and to rebuild the proofs.

**A small disaster, in Python.** From the root of the repository, run

```sh
python3 -B paper/evidence/lost-crossing/check.py
```

There is a crossing in 75 jumps. Apply the sieve outside its range and every one of the 40 possible starting points disappears. [Why this happens](paper/evidence/lost-crossing/). No libraries or GPU needed.

**A real crossing, on a laptop.** With CMake 3.22 or newer, Git and a C++20 compiler supporting 128-bit integers, run

```sh
cmake -S verification -B build/verify -DCMAKE_BUILD_TYPE=Release
cmake --build build/verify --parallel 2 --target span_cert_check tile_sample_check
build/verify/span_cert_check paper/evidence/witnesses/k36-r80000000-w15782.json
```

That checks all 10,332 coordinates at width 15,782. [Replay the historical sample files](paper/evidence/), [check the December experiments](paper/evidence/release/) or [follow just the first column](paper/evidence/frontier/). The build fetches nlohmann/json. The first link includes offline instructions.

**A tiny run on an NVIDIA GPU.** The example uses an RTX 4090. Choose the CUDA architecture for your own GPU and use a fresh build directory for each value of K.

```sh
cmake -S tiles-maxxing/cuda-campaign-v2-sqrt-36 -B build/k36 \
  -DCMAKE_BUILD_TYPE=Release -DK_SQ=36 -DCMAKE_CUDA_ARCHITECTURES=89 \
  -DGAUSSIAN_MOAT_GIT_COMMIT="$(git rev-parse HEAD)"
cmake --build build/k36 --parallel 2 --target campaign_main_cuda
build/k36/campaign_main_cuda --k-sq 36 --r-inner 100 --r-outer 478 \
  --region full-octant --exact-integer-bz --no-early-exit --chunk-size 64
```

Expect `SPANNING`. This is a demonstration. For a result you intend to use, keep the run identity, check the boundary arithmetic and capacities, and [check the evidence independently](reference/current-verification-spine.md). The CUDA sieve requires an inner radius of at least 100. Use the [small examples](paper/evidence/four/) near zero.

## Where things live

- [Mathematical specification](methodology/tile-operator-definition-v-claude.md) · [CPU tile and composition code](tiles-maxxing/cpp-campaign-v2/) · [CUDA](tiles-maxxing/cuda-campaign-v2-sqrt-36/)
- [Checking tools](verification/) · [Reference and earlier experiments](reference/) · [How to pass a source between bands](methodology/source-propagation-band-stitching.md) · [Experimental implementation](tiles-maxxing/lb-source-propagation/)
- [Citing the code and paper](CITING.md) · [BibTeX](CITATION.bib) · [MIT license](LICENSE)

[Nick Oak](https://www.nickoak.com/)
