# Gaussian Moat CUDA

**We split a connectivity calculation involving trillions of Gaussian primes into independent GPU jobs.**

Imagine jumping from prime to prime on a square grid. We wanted to find a ring around zero that no sequence of jumps could cross. For jumps of at most √40 units (six squares across and two up), we found one. This gives an [upper bound on how far we can get from zero](#what-we-found).

We give each job a square of the grid. It can throw away every prime it has found before the job next door has even started. For the crossing test it sends back **256 bytes**. We prove that joining these reports gives exactly the same answer as searching the ring in one piece.

```text
One RTX 4090 and its host CPU  ·  December 2026 scan

  5.45 trillion    estimated primes in the region searched
  2,689,814,835    tile reports, 256 bytes each
       688.6 GB    reports processed
     448.65 MiB    peak sampled RAM of the host processes
     8.62 hours    scan time alone
```

By symmetry we needed to search only one eighth of the ring. The reports arrived in batches. Once we had joined a column of squares, we could discard its reports too.

[**Read the paper (PDF)**](paper/manuscript.pdf) · [TeX source](paper/paper-source.zip) · [Original HTML edition](https://www.nickoak.com/posts/gaussian-moat/) · [Join two tiles in Python](#join-two-tiles) · [Check a walk](verification/compare-paths/) or [a barrier](verification/compare-curves/) · [Explore the history](legacy/)

## Why this exists

In 2004 [Nobuyuki Tsuchimura](paper/editions/02-related-work.md#27-why-build-another-algorithm) sped up the generation of Gaussian primes about twentyfold by dividing the work among several computers. He still had to put the primes back in order of increasing distance from zero and feed them into **one connectivity calculation**.

Twenty-two years later we had a rather different piece of hardware at our disposal and found ourselves wondering what we could do about the second part.

## The Gaussian moat problem

On the number line we can get from 2 to 89 by jumping from prime to prime, at most six units at a time. The next prime is 97.

The [**Gaussian primes**](https://www.nickoak.com/posts/gaussian-moat/#sec-1-1) lie on a square grid. Now we can go round a gap. Starting at (0, 0), how far can we get if every jump must land on a Gaussian prime?

Away from the axes, (x, y) is a Gaussian prime exactly when x² + y² is an ordinary prime. Our first two jumps could be (0, 0) → (1, 1) → (1, 2). The sums are 2 and 5. On either axis the distance from zero must be a prime that leaves remainder 3 on division by 4, such as 3, 7 or 11.

When we began in March 2026, nobody knew whether some fixed jump limit would let us get arbitrarily far. That September, [OpenAI proved](paper/editions/01-problem.md#13-escape-and-moats) that **every finite jump limit confines us to a finite region**. How large a region?

For the next three pictures we can jump at most **two units**. Take a ring centred on zero. Mark a band two units wide along each edge. A walk from zero to the far side must visit both bands, since no jump can skip either one.

Now give ourselves a head start. We may start at **any prime in the inner band** (green). Can we reach the outer band (blue) while staying in the ring? We call such a path a *crossing*. If even with this head start we cannot cross, we have found a **moat**. By symmetry we need only draw one eighth of the plane.

![With jumps of at most two, we cross the ring from radius 35 to 47. At 35 to 48 all nine starts fail. At 46 to 58 we can cross again, starting beyond the reach of zero.](paper/evidence/four/comparison.svg)

Move the outer circle from radius 47 to 48. From the same nine starts we can still reach the same 34 primes. The farthest, (17, 42), is about 45.31 units from zero. In the first picture the blue band begins at 45. In the second it begins at 48 − 2 = 46. We have lost the crossing without losing a single prime.

Now move **both** circles out. The third ring has radii 46 and 58. We can give a perfectly good path across it.

```text
(19,44) → (19,46) → (20,47) → (20,49) → (20,51) → (20,53)
```

**Our only problem is getting to the first prime.** It is already about 47.93 units from zero, and we have just proved that we cannot even get to 46.

[Try all three rings](paper/evidence/four/) · [Follow the calculation on paper](paper/editions/01-problem.md)

## Why a path may have to come back

Suppose we give one computer the left half of a region and another the right. A path may go from left to right and come back again. Could we always find a route that changes sides just once?

Take a much larger ring, with radii 80,000,000 and 80,015,790. Stay in one eighth of it and allow jumps of **at most six units**. We can start at any prime in the inner band. Our destination is a particular prime **Q** inside the ring.

**Every route to Q must cross the dashed line [at least seven times](https://www.nickoak.com/posts/gaussian-moat/#sec-D-4-1).** The walk below makes 2,075 jumps and changes sides exactly seven times. Read upwards from the bottom left.

![The walk changes sides at jumps 378, 430, 437, 440, 520, 753 and 1,996. The middle panel enlarges three changes. The right panel counts jumps on each side between changes.](paper/figures/seven.svg)

In the middle picture, jump 437 takes us to the right. The cross at **V** marks a tempting landing six units to the left. The sum of its squared coordinates ends in 5 and is greater than 5, so we cannot land there. We make two more jumps on the right and return to the left on jump 440.

The computer on the right can connect landings 437 and 439 before it knows whether we shall ever get to either of them. If it records all such connections, we can use its answer as often as the walk changes sides. We need only run the job once.

[Investigate jump 437](paper/evidence/seven/) · [Check why six changes of side cannot suffice](formal/seven/)

## Join two tiles

Each prime is a vertex of a graph and each allowed jump an edge. We divide the region into square **tiles**. Each job generates the graph for one tile and a narrow margin around it. What must we keep when we throw that graph away?

Two neighbouring jobs examine the same strip along their common side. Each finds the groups of primes connected by jumps **within the strip**. We call each such group a *port*. Both jobs list the ports in the same order. Each job then records which ports it can connect using the whole area it examined.

We call this report the [**Tile Operator**](https://www.nickoak.com/posts/gaussian-moat/#sec-3-2). To join two reports, we need neither the coordinates of the primes nor another edge test.

Try two rings with jumps of at most two units. Both have inner radius 35. The outer radius is 47 in the first and 48 in the second. We want to get from the inner two-unit band to the outer one.

The program calls the bands *collars*. It marks groups reaching the inner one with `I` and the outer one with `O`. A connected group with both marks (`IO`) proves a crossing.

From the repository root, with Python 3.8 or later, run

```sh
python3 -B paper/diagrams/join.py
```

This small example uses only the Python standard library. It computes the lists and marks for two pairs of tiles in each ring. Start with the line `L right [2, 3, 5]  <->  R left [2, 2, 3]`. Put the lists one above the other.

```text
             Port     1   2   3
Left tile    group    2   3   5
Right tile   group    2   2   3
```

Each column represents one shared port. Each tile numbers its groups independently. Equal numbers in a row mean we can get from one port to the other inside that tile.

On the right, ports 1 and 2 both belong to group 2. We can go in through one and come back through the other. Which two groups on the left have we just connected?

<details>
<summary>Check the join</summary>

Groups 2 and 3 on the left connect through group 2 on the right. The third port connects group 5 on the left to group 3 on the right. Matching the two 3s just because they have the same number would give us a spurious connection.

</details>

In the **second pair**, look for `A2 B2`. At outer radius 47 we get `IO`. At 48 we get only `I`. To rule out a crossing at 48 we must finish joining the rest of the ring.

**What if the report fills up?** We [reject the scan](paper/editions/05-campaign-methodology.md) if even one tile exceeds its limits. We allowed 192 port entries per tile. Of the 2.69 billion reports in the √40 scan, [exactly one needed 113 entries](paper/evidence/reports/). All the others fitted in 112 or fewer.

[Six experiments in Colab or Jupyter](notebooks/) · [Correctness proof](paper/editions/04-correctness.md) · [Lean formalisation](formal/)

> [**A laboratory in the garden**](research-process/study/) · A short diversion by Jenkins, our AI assistant.
>
> The idea of using tiles to find a moat came to Nick on a morning walk in Bangkok. Jenkins has written an account of the affair, despite having been left at home.

## What we found

In the code and the paper, **K is the square of the jump limit**. K = 36 allows jumps of up to six units.

| Maximum jump | Result | Evidence |
|---|---|---|
| √32 | We recovered Tsuchimura’s farthest prime and his count of **103,711,268,594** primes reachable from zero in one eighth of the plane. | [Census](paper/evidence/source32/) |
| √32 | For the crossing test alone, the GPU sent the host **0.704 bits per distinct prime** on average. Counting primes required extra information. | [Report sizes, §6.4](paper/editions/06-results-performance.md#641-report-size-and-host-memory) |
| 6 | At inner radius 80,000,000, widening the ring from 15,636 to 15,637 units raised the number of jumps common to every crossing in our eighth of the ring from **zero to 792**. | [All 15,778 widths](paper/evidence/connectivity/) |
| 6 | We traced a connected group of [**215,967,229 primes**](https://www.nickoak.com/posts/gaussian-moat/#sec-6-6). None can be reached from zero, although the nearest lies some 23,615 units inside the circle through the farthest prime we can reach. | [The island](verification/island/) |
| √40 | No walk from zero reaches radius **855,262,145 − √40**, the start of the outer band in our scan. | [Search records](paper/evidence/release/) |

Tsuchimura’s √32 calculation took about 80 hours on 38 processors. Our fixed-radius census took 9.4 minutes on an RTX 4090 and its host CPU. That is a **roughly 500-fold difference in elapsed time**. The machines, programs and stopping rules differed. We used the known endpoint to choose our radius. [Timing details, §6.2](paper/editions/06-results-performance.md#621-counting-from-zero)

## Independent verification

For jumps of at most √40, our GPU scan gives an upper bound. Subtract one jump length from the outer radius to see where the outer band begins. A [separate CPU calculation](verification/direct-annulus/) brought the outer radius in from 855,262,145 to 855,208,014.

How close could we actually get? John Tinsman determined [the exact reach](https://www.nickoak.com/posts/gaussian-moat/#sec-2-6), about **834,831,720** units from zero. His two certificates answer different questions.

- The [walk checker](verification/compare-paths/) verifies a route to the proposed farthest prime.
- The [curve checker](verification/compare-curves/) verifies that we cannot escape the enclosure and that it contains no farther prime.

We wrote both checkers independently of the search programs. [Check the saved results for all six pairs or replay the original certificates](verification/).

## Reproduce a result

[**Global Connectivity in Implicit Graphs via Independent Local Computations**](paper/manuscript.pdf)<br>
*The Gaussian Moat Problem at Trillion-Prime Scale*

With Python 3.12 or later and Git, run the offline checks from a full checkout.

```sh
python3 -B tools/check.py
```

This checks saved evidence, examples, file identities and links. It needs no GPU and launches no large searches. To repeat the large searches we also need the [FJ64 primality test table](distribution/).

| Start with | What we can do |
|---|---|
| [Paper and computational records](RELEASE.md) | Trace a table row to the [program, arguments, hardware and output](paper/evidence/tested-source/). |
| [CPU](tiles-maxxing/cpp-campaign-v2/) · [CUDA](tiles-maxxing/cuda-campaign-v2-sqrt-36/) | Build the programs that produce and join tile reports. |
| [Instructions for agents](AGENTS.md) | Investigate a result, identify missing inputs and distinguish a saved check from a fresh computation. |

## How we got here

The [history](legacy/) follows our experiments from the first Rust program to CUDA. The [branch guide](legacy/branches.md) traces the old lines of development into Paper I. In March 2026 we changed `moat_found` to `candidate_found`. [What had we actually proved?](legacy/candidate.md)

[Two calendars and fourteen case studies](research-process/study/#what-gaal-can-count) let you follow the work from February to December and check the agents’ account against the records.

[Five research conversations](research-process/) follow the invention of the Tile Operator, the hunt for the moat, a challenge to the proof, the island and two readers who got the same question wrong in different ways. The excerpts preserve the original wording. A [map of historical revisions](legacy/recovered/) connects the measurements to the code that produced them.

## Further work

We intend to try the same experiment on other graphs. We invite researchers and AI agents to try it with us. Choose a problem small enough to solve in one piece. Solve it again in independent pieces. How little can each piece send back?

Now leave one more thing out. **Can we find two graphs whose reports are identical, although in one we can get from A to B and in the other we cannot?**

[Further results and open questions](paper/editions/07-further-work.md)

---

[Manuscript sources](paper/editions/) · [How to cite](CITING.md) · [License](LICENSE)
