# Gaussian Moat CUDA

**Global Connectivity in Implicit Graphs via Independent Local Computations**<br>
*The Gaussian Moat Problem at Trillion-Prime Scale*

On the number line we can get from 2 to 89 by jumping from prime to prime, at most six units at a time. The next prime is 97.

The **Gaussian primes** lie on a square grid. Now we can go round a gap. If we start at (0, 0) and every jump must land on a Gaussian prime, **how far can we get?**

We built a CUDA algorithm to find a **moat**, a barrier that stops every route. For jumps of at most √40 units (about 6.32), we searched a ring containing an estimated **5.45 trillion Gaussian primes**. No path crossed it. Every walk from zero therefore stays inside radius **855,262,145 − √40**.

To avoid storing the whole graph, we divide the ring into square tiles. Each GPU job independently examines one tile and its surroundings and returns a **256-byte report**. We prove that the reports alone tell us whether any path crosses the ring.

| Read | Run | Verify |
|---|---|---|
| [Paper PDF](paper/manuscript.pdf) · [Colab notebook](notebooks/) | [Join two tiles in Python](#join-two-tiles) | Check Tinsman’s [walks](verification/compare-paths/) and [curves](verification/compare-curves/) |
| [Proof in Lean](formal/Read.lean) | [CPU](tiles-maxxing/cpp-campaign-v2/) · [CUDA](tiles-maxxing/cuda-campaign-v2-sqrt-36/) | [Our results, row by row](paper/evidence/) |
| [History](legacy/) · [Conversations](research-process/) | [Instructions for agents](AGENTS.md) | [How to cite](CITING.md) |

## A path we cannot reach

For a smaller example, let us jump at most **two units** at a time. Which points can we land on?

Away from the axes, (x, y) is a Gaussian prime exactly when x² + y² is an ordinary prime. Our first two jumps could be (0, 0) → (1, 1) → (1, 2). The sums are 2 and 5. On either axis the distance from zero must be a prime that leaves remainder 3 on division by 4, such as 3, 7 or 11.

Take a ring centred on zero. Mark a band two units wide along each edge. A walk from zero to the far side must visit both bands, since no jump can skip either one.

Now give ourselves a head start. We may start at **any prime in the inner band** (green). Can we reach the outer band (blue) while staying in the ring? We call such a path a *crossing*. By symmetry we need only draw one eighth of the plane.

![With jumps of at most two, we cross the ring from radius 35 to 47. At 35 to 48 all nine starts fail. At 46 to 58 we can cross again, starting beyond the reach of zero.](paper/evidence/four/comparison.svg)

Move the outer circle from radius 47 to 48. From the same nine starts we can still reach the same 34 primes. The farthest, (17, 42), is about 45.31 units from zero. In the first picture the blue band begins at 45. In the second it begins at 48 − 2 = 46. We have lost the crossing without losing a single prime.

Now move **both** circles out. The third ring has radii 46 and 58. We can give a perfectly good path across it.

```text
(19,44) → (19,46) → (20,47) → (20,49) → (20,51) → (20,53)
```

**Our only problem is getting to the first prime.** It is already about 47.93 units from zero, and we have just proved that we cannot even get to 46.

The same subtraction gives the upper bound at the top of this page. The outer circle had radius 855,262,145 and the blue band was √40 units wide. [John Tinsman](verification/) later found the farthest prime reachable from zero, about 834,831,720 units away.

[Try all three rings](paper/evidence/four/) or [follow the calculation on paper](paper/editions/01-problem.md).

## Join two tiles

For the middle picture we can try every jump by hand. What do we do with five trillion primes?

Each prime is a vertex of a graph and each allowed jump an edge. We generate the graph for one tile and a narrow margin around it. We can throw it away before the job next door has even begun. What must we keep?

Two neighbouring jobs examine the same strip along their common side. Each finds the groups of primes connected by jumps **within the strip**. We call each such group a *port*. Both jobs list the ports in the same order. A job then records which ports it can connect using the whole area it examined.

With Python 3.8 or later, run this from the repository root. We need no GPU, downloaded data or third-party libraries.

```sh
python3 -B paper/diagrams/join.py
```

Look for `[2, 3, 5]` and `[2, 2, 3]` in the output. The two tiles number their groups independently. Put the lists one above the other.

```text
             Port     1   2   3
Left tile    group    2   3   5
Right tile   group    2   2   3
```

Each column refers to the same port in both tiles. Equal numbers in a row mean that we can get from one port to the other inside that tile.

On the right, ports 1 and 2 both belong to group 2. We can go in through one and come back through the other. Which two groups on the left have we just connected?

<details>
<summary>Check the join</summary>

Groups 2 and 3 on the left connect through group 2 on the right. The third port connects group 5 on the left to group 3 on the right. The two 3s alone tell us nothing about a connection between them.

</details>

The program calls the two bands *collars*. It marks groups that touch the inner one with `I` and the outer one with `O`. In the **second pair** of tiles, joining groups `A2` and `B2` brings both marks together (`IO`) at outer radius 47. That one connection proves a crossing. At 48 the outer mark disappears. To rule out a crossing we must finish joining the rest of the ring.

We call the report for one tile its **Tile Operator**. We can join the reports without a single prime coordinate or another edge test.

## Reproduce a result

| Start with | What we can check offline |
|---|---|
| [Six experiments](notebooks/) | Recover the seven jumps across the first ring and see why moving the circle stops us. The notebook includes its data. |
| [Measurements](paper/evidence/tested-source/) | Match a result to its device, geometry, arguments, executable digest and saved output. |
| [Independent verification](verification/) | Check a path, test a barrier or inspect the recorded checks of Tinsman’s six pairs of certificates. |
| [Connectivity beyond zero](paper/evidence/connectivity/) | Follow the disappearance of 152 starts, find 811 unavoidable jumps and investigate an island of 215,967,229 primes. |
| [Research conversations](research-process/) | Try the question two readers got wrong and inspect their original replies. |

With Python 3.12 or later and Git, run `python3 -B tools/check.py` from a full checkout. This uses the standard library and takes no GPU time. The [edition record](RELEASE.md) distinguishes these checks from reconstructing a measurement or repeating a search. To repeat the large GPU searches we also need the [FJ64 primality test table](distribution/).

## Development

The [history](legacy/) follows our experiments from the first Rust program to CUDA. In March 2026 we changed `moat_found` to `candidate_found`. [What had we actually proved?](legacy/candidate.md)

We keep a [map of historical revisions](legacy/recovered/) so that we can trace a measurement back to the code that produced it.

[Manuscript sources](paper/editions/) · [How to cite](CITING.md) · [License](LICENSE)
