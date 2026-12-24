# How the tiles came to agree

[Paper I](../paper/manuscript.pdf) · [Branch guide](branches.md) · [Experiments](../paper/evidence/) · [Checks](../verification/) · [Research process](../research-process/) · [Repository](../README.md)

The first problem was how to produce enough Gaussian primes. The harder problem was how to forget them.

Imagine cutting a map in half. On your half, two roads disappear over the cut. I have to tell you whether they meet somewhere on mine. I can give you that answer and throw away my whole map. What if there are a thousand roads? What if you come back across the cut three times? And what if, after I have thrown away the map, you want to know **how many places** you could have visited?

That is the history of TileOp in three questions.

## Try a mistake

We found a walk in 75 jumps. We made the search faster and lost all 40 possible starting points. Both checks of the boundaries still passed.

From the repository root, with Python 3.11 or later and assertions enabled, run

```sh
python3 -B paper/evidence/lost-crossing/check.py
```

Look for `40 starts` followed by `0 starts`. Square the coordinates of the first landing, (10, 53), and add. The sieve is crossing out multiples of 2909. One of them is [2909 itself](../paper/evidence/lost-crossing/).

## Follow a question

The jump limit is √K. A collar is the part of the ring within one jump of a circle, including its edges. A **crossing** may start at any prime in the inner collar of a ring and must finish in its outer collar. Reaching the first of those primes **from zero** is a separate problem. Try [moving the two circles](../paper/evidence/four/) if that distinction feels academic.

| 2026 | Question | What to try |
|---|---|---|
| 8 March | [Where did six primes go?](rust.md) | Reconcile two prime lists from the original Rust project. |
| March | [Where do we put all the primes?](primes.md) | Recover the Rust solver's little test at (11, 4). |
| March | [Where do we restart the walk?](wedges.md) | Compare two quite different uses of an artificial start. |
| March | [Can we fold up a rectangle?](rectangles.md) | Join two sheets at one prime, then let the impala return. |
| March | [When did a moat become a candidate?](candidate.md) | Widen the strip and watch the answer move. |
| March | [Do 32 narrow strips make one wide one?](stripes.md) | Spot a duplicated experiment and a misplaced circle. |
| March | [Can the GPU do the joining?](gpu.md) | Compare two implementations with the same filename. |
| April | [How much fits in 128 bytes?](packing.md) | Get two programs to agree on a wrong answer. |
| April–May | [What does port number three mean?](alignment.md) | Match the same strip from both sides and inspect the grid. |
| May | [Where should we put the circles?](search.md) | Separate a timeout, an early answer and a complete scan. |
| May–June | [What crosses a cut?](continuation.md) | Compare one ring with two bands. Then ask which starts are reachable. |
| September–December | [What would let someone else check?](repetition.md) | Compare recorded builds, a repaired search and two halves of an endpoint claim. |
| December | [What did the report forget?](counting.md) | Find a missing prime, then 667,933,670 missing primes. |

## Looking up an old file

There are two kinds of exercise here. A calculation using the files on this branch works in a source snapshot. A block with `git show` needs the archived commits locally, Git, and a POSIX shell as well as Python. Three illustrated checks use Node.js 20 or later. The source reconstruction needs the complete source inputs described in its chapter. No exercise requires a GPU or a change of branch. All commands start at the repository root. Examples that read a log reproduce a reading from that log. Examples that model a rule test just that rule.

Short identifiers in these articles name historical revisions. Use the [revision table](revisions.tsv) and [resolver](resolve.py) to find the corresponding object here. For example, find the first Rust report's four lists.

```sh
rev=$(python3 legacy/resolve.py 64efd42) &&
git show "$rev:tile-probe/src/tile.rs" | grep 'pub face_'
```

Expect `face_inner`, `face_outer`, `face_left` and `face_right`. The part after the colon is the path **at that revision**. If resolution fails, check the table and the history available in your copy. Never substitute a nearby build when attributing a measurement.

| Earlier location | Where to look |
|---|---|
| `src/`, `solver/`, `prototype/`, `tile-probe/` | Use the March revision in the relevant chapter. `96ad924` moved `solver/` and `prototype/` under `_archive/`. The [8 March tree](rust.md) has a separate `_archive/` of its own. |
| `tiles-maxxing/tile-cpp/`, `tiles-compositor/`, `tiles-maxxing/tile_cuda_multi_kernel/` | The [old √40 campaign](campaign-sqrt-40/) preserves later versions of these three parts. |
| `tiles-maxxing/docs/`, then `docs/` | [Old specifications and investigations](docs-cuda-v1/), including [the rejected April sweep](docs-cuda-v1/supportive/2026-04-23-hard-negative-sweep-postmortem.md). |
| `reference/` campaign notes | [Dated ledgers](../reference/archive/campaign-ledgers/) and [archived plans](../reference/archive/). Read their verdicts with the corrections in [the search chapter](search.md). |
| `tiles-maxxing/cpp-campaign-v2/` and `tiles-maxxing/cuda-campaign-v2-sqrt-36/` | [Implementation](../tiles-maxxing/) and [exact sources for the paper measurements](../paper/evidence/tested-source/). |
| `tiles-maxxing/lb-source-propagation/` | [Band stitching](../methodology/source-propagation-band-stitching.md) and [a saved comparison](../paper/evidence/bands/). |

## Three dates can all be right

A commit tells us which lines were together. The [record of pushes](../reference/tileop-activity.json) tells us when GitHub recorded particular updates. A [measurement](../paper/evidence/tested-source/rows.csv) belongs to the executable and inputs that ran. For example, the aligned grid was developed in April, appeared on the recorded main branch on 2 May and was used again in the December comparisons. Read [the chronology](../reference/tileop-history.md) for dates and attribution, and [§6](../paper/editions/06-results-performance.md) for the results.

The old reports disagree with one another in places. That is one reason to keep them.

[Revision map and omissions](recovered/) · [Historical branch tips](branches.tsv) · [Earlier working copies](archaeology/)
