# The code came first

I wrote five lines on a plane. Each of them starts with “Maybe”. Two survived the trip in fairly recognisable form.

> Maybe some sort of connectivity operator<br>
> Maybe one single kernel that takes tile and processes it

The [note](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/research/2026-03-20-og-ideas.md#L50-L59) is still there. I got the number of kernels wrong.

I had another question for GPT-5.4 Pro. Could we [leave connectivity intact and change *something else*](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/research/2026-03-20-og-ideas.md#L32-L48)? The model suggested keeping the connections between the boundary primes of a tile. I liked that answer very much. Look at [§5.4 of the notes](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/research/2026-03-20-gpt54pro-pto-analysis.md#L153-L197) in the same 20 March push. The proposed formula joins two walks at one common prime. How many times are you allowed to change your mind about which tile you want to be in? In December we drew [a case with 23 primes](../paper/figures/handover.svg) where you have to change tiles at least three times. The Rust code in the very same push already made multiple joins.

The public history is a little hard to follow. The repository changed names. Large experiment files blocked a push and I rewrote the history. The dates on a file, a local commit, a GitHub push and a paper can be quite different. Below I use the dates GitHub recorded for the pushes. For the March links I use the original identifiers, before the rewrite.

## What you could read, and when

| 2026, UTC | On GitHub |
|---|---|
| 8 March | The [Rust solver](https://github.com/buildoak/gaussian-moat-cuda/blob/b233775cc8ecda9aeb1d990dca7a53c5ccaf5fec/README.md). I published it as `gaussian-moat-experiment`. |
| 15 March | A [CUDA and Rust implementation](https://github.com/buildoak/gaussian-moat-cuda/blob/13727030600ad89f2ce9b68794bd12464b5efe64/README.md). The repository took its present name the next day. |
| 20 March | The plane note, the first [Rust TileOperator](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/tile-probe/src/tile.rs#L18-L41) and the [program that joined the tiles](https://github.com/buildoak/gaussian-moat-cuda/blob/64efd42a789af4e5eaef36b77dbb9a4c9960ad25/tile-probe/src/compose.rs#L59-L70) went up in the same push. It kept coordinates and tested the distance between contacts. |
| 21 March | A [working paper on strip probes](https://github.com/buildoak/gaussian-moat-cuda/blob/f9e088f5ce12edef19171a83ac62234a57c37431/research/2026-03-21-independent-strip-method.pdf). A failed probe in part of a ring identifies a place worth looking at. The impala may still go round it. |
| 22 March | The [CUDA tile kernel](https://github.com/buildoak/gaussian-moat-cuda/blob/d097ed8114cc48251679570d9928dd34919858d3/src/tile_kernel.cuh) and the [row sieve](https://github.com/buildoak/gaussian-moat-cuda/blob/0d8a98fe451671094391cac03c11473b75fb7865/src/row_sieve.cuh#L198-L224) with the split and inert cases and the [10,000 cutoff](https://github.com/buildoak/gaussian-moat-cuda/blob/0d8a98fe451671094391cac03c11473b75fb7865/src/row_sieve.cuh#L16-L25). |
| 25 March | [Methods draft v0.2](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf#page=5). The filename says 23 March. I had written down coordinate matching as an alternative. The method, several claims and the argument in §3.3 have since changed. Use this version to see how the idea developed. |
| 2 May | The [aligned grid](https://github.com/buildoak/gaussian-moat-cuda/blob/8c91a869d228c85ed684cfcba0076cf1627aff17/methodology/tile-operator-definition-v-claude.md#L1-L17), [256-byte report](https://github.com/buildoak/gaussian-moat-cuda/blob/8c91a869d228c85ed684cfcba0076cf1627aff17/tiles-maxxing/cpp-campaign-v2/include/campaign/tileop.h#L46-L62), [CUDA sieve](https://github.com/buildoak/gaussian-moat-cuda/blob/8c91a869d228c85ed684cfcba0076cf1627aff17/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu#L14-L59) and [GPU primality test](https://github.com/buildoak/gaussian-moat-cuda/blob/8c91a869d228c85ed684cfcba0076cf1627aff17/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/gpu_math.cuh#L167-L194) together on `main`. This is the important date for the implementation described in the paper. |
| 6 and 14 May | An [earlier six-unit result](https://github.com/buildoak/gaussian-moat-cuda/blob/94e6f32e78581ff9fdb2f51209a00102dad64803/reference/archive/campaign-ledgers/k36-below-k38-calibration-2026-05-04.md#L18-L23), then the [refinement at 72,739,560](https://github.com/buildoak/gaussian-moat-cuda/blob/e4c1c862834a5403424a35d14a209830bcbf2b06/reference/k36-lowest-moat-refinement-20260508.md#L69-L81). We ran the latter on 8 May. |
| 16 May | The [K40 scan starting at 855,000,001](https://github.com/buildoak/gaussian-moat-cuda/blob/0bacf34b4888a6954641acc49f8de6cffb3530e4/reference/k40-w524288-fine-and-855000001-audit-20260516.md#L230-L276), on its own branch. |
| 26 May | The [results ledger](https://github.com/buildoak/gaussian-moat-cuda/blob/1dc2fd5fd0d8296861ebd0d9a2162bff3198b1cc/reference/cuda-band-results-ledger.md#L24-L58) on `main`. |
| 20 September | The [reproduction branch](https://github.com/buildoak/gaussian-moat-cuda/tree/d4fdf95aaa8cf8fdea8fbeb526a8ceef39017f4c). |

Between March and May a very simple question took a rather long time to answer. Two tiles could agree about all their primes, yet disagree about where one contact ended and the next began. In April I stopped allowing neighbouring columns to slide past one another. Give both jobs the very same strip. Let them first agree on the groups *inside the strip*. Only then let them tell us which of those groups their own interiors connect. Now the name of a contact can be its position in a list. [Here are the lines which join them](https://github.com/buildoak/gaussian-moat-cuda/blob/8c91a869d228c85ed684cfcba0076cf1627aff17/tiles-maxxing/cpp-campaign-v2/src/compositor.cpp#L196-L204). Look for the same `p` on both sides. There is no April push in the history I recovered. The [oversized files and repair](https://github.com/buildoak/gaussian-moat-cuda/blob/8c91a869d228c85ed684cfcba0076cf1627aff17/reference/heavy-history-cleanup-plan.md#L1-L9) explain the gap.

## What happened to the paper

I spent September and early October explaining how the computation actually works. The 7 October manuscript was a private review copy. In the meantime [OpenAI released a proof](https://github.com/openai/math/tree/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026) of the general theorem.

On 17 December, going back through the results for a final read, I learnt of John Tinsman's work. His [certificate record](https://doi.org/10.5281/zenodo.24600452) dates from 27 November. His [first preprint](https://doi.org/10.20944/preprints202612.0779.v1) appeared on 8 December. I give his answers for K = 34, 36 and 40 in §6.4. In §6.17 I check his walks and regions for all six jump limits. Readers of my paper now have the luxury of knowing where the walk ends while watching us spend quite alarming amounts of computation looking for a ring it cannot cross.

I would like to put the dates on both sides of this story. The March draft and code, May results and October manuscript all predate the deposit. Three things I did **after** I saw John's results.

* For jumps of six I put the first circle at 66,869,528, the very next integer after his answer. [How far could I get if somebody let me start there?](../verification/island/)
* For jumps of length √34 I put the last circle at 24,289,458, the first whole number more than one jump past the prime in his table. I used [that very prime](../verification/source32/turn/) to see how much of my neighbour's land I needed.
* I used his coordinates as a starting point for [an independent walk back to 1+i](../verification/origin-walk/). Finding a walk once someone has given you the destination is a different undertaking from finding the last prime and ruling out every possible route past it.

His §3.2 describes the part of the sieve he used. His references 7 and 8 point to the May results and my project page respectively. My §6.4 gives the comparison and [the software citations](../CITING.md) give the corresponding versions. The dated records establish who had made what public when. They don't tell us which lines of somebody else's program were run.

## How to check the dates

I used [GitHub's repository activity](https://api.github.com/repos/buildoak/gaussian-moat-cuda/activity?direction=asc&per_page=100) and the objects at the pushed revisions. The [extract](tileop-activity.json) records 14 relevant events with timestamps, refs, old and new revisions and SHA-256 digests for 27 files. A push time establishes when GitHub recorded an update. It cannot tell us who read a file, when they read it, or whether access was uninterrupted.

From the repository root, with Node 20 or newer, run

```sh
node reference/verify-tileop-history.mjs --online
```

Use `--online --contents-only` if the activity feed has rolled past the older entries. The historical files are fetched by their original identities, so the local history can be shallow. Without options the script checks only the structure of the extract.
