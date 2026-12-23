# Gaussian Moat CUDA

**Global Connectivity in Implicit Graphs via Independent Local Computations**<br>
*The Gaussian Moat Problem at Trillion-Prime Scale*

How do we test connectivity in a graph too large to store? Each job independently explores one tile and its surroundings, then returns a 256-byte crossing report. The host joins the reports without testing another edge.

We prove that local reduction and streaming composition preserve connectivity between the two boundaries of an annulus. With jumps of at most √40, we found an annulus that no walk can cross. That gives an upper bound on the distance reachable from zero. The scan covered an estimated 5.45 trillion Gaussian primes.

| Read | Run | Verify |
|---|---|---|
| [Paper PDF](paper/manuscript.pdf) · [Colab notebook](notebooks/) | [Join two tiles in Python](#join-two-tiles) | Tinsman’s [walks](verification/compare-paths/) and [curves](verification/compare-curves/) |
| [Proof in Lean](formal/Read.lean) | [CPU](tiles-maxxing/cpp-campaign-v2/) · [CUDA](tiles-maxxing/cuda-campaign-v2-sqrt-36/) | [Our results, row by row](paper/evidence/) |
| [History](legacy/) · [Conversations](research-process/) | [Instructions for agents](AGENTS.md) | [How to cite](CITING.md) |

## Join two tiles

I can give you a perfectly good path across a ring of Gaussian primes.

```text
(19,44) → (19,46) → (20,47) → (20,49) → (20,51) → (20,53)
```

Your only problem is getting to the first one.

![At jump length two, the ring from 35 to 47 admits a crossing from the origin. Moving the outer radius to 48 blocks every crossing. From 46 to 58 a path crosses again, beyond the reach of zero.](paper/evidence/four/comparison.svg)

Give the impala a jump of two. In the middle picture we let it start on any of nine primes in the inner collar. It still cannot get across. So how do we know we tried every way through?

Start with just two squares. With Python 3.8 or later, run this from the repository root.

```sh
python3 -B paper/diagrams/join.py
```

Look for `[2, 3, 5]` facing `[2, 2, 3]`. The first two ports on the right belong to the same group. You can enter the right square through one and come back through the other. Which two groups on the left did you just connect?

<details>
<summary>Check your answer</summary>

Groups 2 and 3. The 3 on the right faces the 5 on the left. Numbers name groups inside a single tile. Positions tell us how to join the two reports.

</details>

Now move the outer circle from 47 to 48. The lists stay the same. The marks change. At 47 the second pair of reports already establishes a crossing. At 48 we have to check the rest of the ring.

The example prints to your terminal. You need no GPU, downloaded data or third-party libraries.

## Reproduce a result

| Start with | What you can do offline |
|---|---|
| [Six experiments](notebooks/) | Find the seven-jump walk, move the circle and check the cut. The notebook includes its data. |
| [Measurements](paper/evidence/tested-source/) | Match a result to its device, geometry, arguments, executable digest and saved output. |
| [Independent verification](verification/) | Check a walk, an exclusion calculation or the recorded checks of Tinsman’s six pairs of certificates. |
| [Connectivity beyond zero](paper/evidence/connectivity/) | Follow the disappearance of 152 starts, find 811 unavoidable jumps and investigate an island of 215,967,229 primes. |
| [Research conversations](research-process/) | Try the question two readers got wrong and inspect their original replies. |

With Python 3.12 or later and Git, run `python3 -B tools/check.py` from a full checkout. This uses the standard library and takes no GPU time. The [edition record](RELEASE.md) distinguishes these checks from reconstructing a measurement or repeating a search. The full campaign needs the [separate FJ64 input](distribution/).

## Development

The [history](legacy/) starts with Rust, visits an early mistake about what a failed search could establish and follows the work through CUDA and the paper. Original research IDs in the paper and receipts can be looked up [in this checkout](legacy/recovered/). For the research question behind each step, see [the notebook in five conversations](research-process/).

[Manuscript sources](paper/editions/) · [How to cite](CITING.md) · [License](LICENSE)
