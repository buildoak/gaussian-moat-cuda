# The code came first

I wrote five lines on a plane. Each of them starts with “Maybe”. Two survived the trip in fairly recognisable form.

> Maybe some sort of connectivity operator<br>
> Maybe one single kernel that takes tile and processes it

The [note](https://github.com/buildoak/gaussian-moat-cuda/blob/1340eb07faf331efe1ed20656c205d880d56d973/research/2026-03-20-og-ideas.md#L50-L59) is still there. I got the number of kernels wrong.

I had another question for GPT-5.4 Pro. Could we [leave connectivity intact and change *something else*](https://github.com/buildoak/gaussian-moat-cuda/blob/1340eb07faf331efe1ed20656c205d880d56d973/research/2026-03-20-og-ideas.md#L32-L48)? The model suggested keeping the connections between the boundary primes of a tile. I liked that answer very much. Look at [§5.4 of the notes](https://github.com/buildoak/gaussian-moat-cuda/blob/1340eb07faf331efe1ed20656c205d880d56d973/research/2026-03-20-gpt54pro-pto-analysis.md#L153-L197) in the same 20 March push. The proposed formula joins two walks at one common prime. How many times are you allowed to change your mind about which tile you want to be in? In December we drew [a case with 23 primes](../paper/figures/handover.svg) where you have to change tiles at least three times. The Rust code in the very same push already made multiple joins.

The public history is a little hard to follow. The repository changed names. Large experiment files blocked a push and I rewrote the history. The dates on a file, a local commit, a GitHub push and a paper can be quite different. Below I use the dates GitHub recorded for the pushes. For the March links I use the original identifiers, before the rewrite.

## What you could read, and when

| 2026, UTC | On GitHub |
|---|---|
| 8 March | The [Rust solver](https://github.com/buildoak/gaussian-moat-cuda/blob/bcedcade4b9809b91c5ef80e219d74827a1dc506/README.md). I published it as `gaussian-moat-experiment`. |
| 15 March | A [CUDA and Rust implementation](https://github.com/buildoak/gaussian-moat-cuda/blob/547e9bfd89c700a8cb2ac0edd0ac7a66dfdf02f5/README.md). The repository took its present name the next day. |
| 20 March | The plane note, the first [Rust TileOperator](https://github.com/buildoak/gaussian-moat-cuda/blob/1340eb07faf331efe1ed20656c205d880d56d973/tile-probe/src/tile.rs#L18-L41) and the [program that joined the tiles](https://github.com/buildoak/gaussian-moat-cuda/blob/1340eb07faf331efe1ed20656c205d880d56d973/tile-probe/src/compose.rs#L59-L70) went up in the same push. It kept coordinates and tested the distance between contacts. |
| 21 March | A [working paper on strip probes](https://github.com/buildoak/gaussian-moat-cuda/blob/8cf6914cd1451922ce5577ee4b946bdefb6171a8/research/2026-03-21-independent-strip-method.pdf). A failed probe in part of a ring identifies a place worth looking at. The impala may still go round it. |
| 22 March | The [CUDA tile kernel](https://github.com/buildoak/gaussian-moat-cuda/blob/a941c3d49aab95c06564031cc4b9b1bb5bfe865b/src/tile_kernel.cuh) and the [row sieve](https://github.com/buildoak/gaussian-moat-cuda/blob/1e7d393205aac62d55a326063251df786e979464/src/row_sieve.cuh#L198-L224) with the split and inert cases and the [10,000 cutoff](https://github.com/buildoak/gaussian-moat-cuda/blob/1e7d393205aac62d55a326063251df786e979464/src/row_sieve.cuh#L16-L25). |
| 25 March | [Methods draft v0.2](https://raw.githubusercontent.com/buildoak/gaussian-moat-cuda/a53ee9f17edcab31fc11314cf2b3bc2756651d42/research/2026-03-23-gpcto-methods.pdf#page=5). The filename says 23 March. I had written down coordinate matching as an alternative. The method, several claims and the argument in §3.3 have since changed. Use this version to see how the idea developed. |
| 2 May | The [aligned grid](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/methodology/tile-operator-definition-v-claude.md#L1-L17), [256-byte report](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/tiles-maxxing/cpp-campaign-v2/include/campaign/tileop.h#L46-L62), [CUDA sieve](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu#L14-L59) and [GPU primality test](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/tiles-maxxing/cuda-campaign-v2-sqrt-36/include/cuda_campaign/gpu_math.cuh#L167-L194) together on `main`. This is the important date for the implementation described in the paper. |
| 6 and 14 May | An [earlier six-unit result](https://github.com/buildoak/gaussian-moat-cuda/blob/52c1236c5d773dc740005c711083820c7090b34b/reference/archive/campaign-ledgers/k36-below-k38-calibration-2026-05-04.md#L18-L23), then the [refinement at 72,739,560](https://github.com/buildoak/gaussian-moat-cuda/blob/f9b2bdc9b306ef42047be0032549c6608603c839/reference/k36-lowest-moat-refinement-20260508.md#L69-L81). We ran the latter on 8 May. |
| 16 May | The [K40 scan starting at 855,000,001](https://github.com/buildoak/gaussian-moat-cuda/blob/bbf9c52b326e93396dddb8eda7a72ca3da9bbc2b/reference/k40-w524288-fine-and-855000001-audit-20260516.md#L230-L276), on its own branch. |
| 26 May | The [results ledger](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/reference/cuda-band-results-ledger.md#L24-L58) on `main`. |
| 20 September | The [reproduction branch](https://github.com/buildoak/gaussian-moat-cuda/tree/b45eb4b880cb99ccadb2af1d24820ebd65a74c19). |

Between March and May a very simple question took a rather long time to answer. Two tiles could agree about all their primes, yet disagree about where one contact ended and the next began. In April I stopped allowing neighbouring columns to slide past one another. Give both jobs the very same strip. Let them first agree on the groups *inside the strip*. Only then let them tell us which of those groups their own interiors connect. Now the name of a contact can be its position in a list. [Here are the lines which join them](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/tiles-maxxing/cpp-campaign-v2/src/compositor.cpp#L196-L204). Look for the same `p` on both sides. There is no April push in the history I recovered. The [oversized files and repair](https://github.com/buildoak/gaussian-moat-cuda/blob/0559cfb2a45f59b902b2ef09d04315e0acb172b3/reference/heavy-history-cleanup-plan.md#L1-L9) explain the gap.

## What happened to the paper

I spent September and early October explaining how the computation actually works. The 7 October manuscript was a private review copy. In the meantime [OpenAI released a proof](https://github.com/openai/math/tree/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026) of the general theorem.

On 17 December, going back through the results for a final read, I learnt of John Tinsman's work. His [certificate record](https://doi.org/10.5281/zenodo.24600452) dates from 27 November. His [first preprint](https://doi.org/10.20944/preprints202612.0779.v1) appeared on 8 December.

There is a rather amusing consequence for the first large example in the paper. Start with our [10,332 primes](../paper/evidence/witnesses/k36-r80000000-w15782.json) at a radius of eighty million. All the jumps work. Now open John's table. The impala from the origin cannot get to **any one** of those 10,332 primes. We checked both halves of the claim about his endpoint. [Can we get there?](../verification/compare-paths/) [Can we go farther?](../verification/compare-curves/)

The March program, the May results and the October manuscript all preceded the deposit. The comparison with John's endpoints in §2.6, the Lean proofs, the December repetitions of the large computations and the new reconstruction of Tsuchimura's count in §6.6 came afterwards.

John credits the [GPU sieve](https://github.com/buildoak/gaussian-moat-cuda/blob/6c174b777d8b642745c9a7737d893031ad2b3f0c/tiles-maxxing/cuda-campaign-v2-sqrt-36/src/kernel_sieve.cu) in §3.2. His factor of about 3.5 compares sieving with his previous implementation. As far as I can tell we put the pieces of the plane back together in different ways. If you use part of the code, [here is how to point to the part you used](../CITING.md).

## How to check the dates

I used [GitHub's repository activity](https://api.github.com/repos/buildoak/gaussian-moat-cuda/activity?direction=asc&per_page=100) and the objects at the pushed revisions. The [extract](tileop-activity.json) records 14 relevant events with timestamps, refs, old and new revisions and SHA-256 digests for 27 files. A push time establishes when GitHub recorded an update. It cannot tell us who read a file, when they read it, or whether access was uninterrupted.

From the repository root, with Node 20 or newer, run

```sh
node reference/verify-tileop-history.mjs --online
```

Use `--online --contents-only` if the activity feed has rolled past the older entries. The historical files are fetched by their original identities, so the local history can be shallow. Without options the script checks only the structure of the extract.
