# The week we found the moat

On 16 May 2026 we finished a calculation involving an estimated 5.45 trillion Gaussian primes. How many new AI workers did we put on the problem that day?

**None.** One conversation carried on from the day before. In it we find the dimensions of the annulus, the number of reports received, the number checked separately and, from the author, [“brilliant” followed by instructions to document it all](../sessions/hunting-for-k40/).

Five weeks earlier we were getting through hundreds of workers a week. Two programs had just agreed on every byte of fifteen little reports. When we tried to read the positions back, 159 of 375 were wrong.

We wanted to see where all those conversations had gone. We used [Gaal](https://github.com/buildoak/gaal) to follow the work across tools, project directories and changes of model. Here we put the session accounts alongside the programs, the decisions we can date and a few exchanges in the words of the people and agents involved.

[Daily records](days.csv) · [Weekly totals](weeks.csv) · [Fourteen cases](cases.csv) · [Counting rules](METHOD.md) · [Five conversations](../) · [The author's account](../../paper/editions/back.md)

![New worker sessions in green and output tokens in blue. Both rise in spring and December. The outlined Saturday, 16 May, has no new workers and 34,570 output tokens.](calendar.svg)

Each column runs from Monday to Sunday. Grey means zero in the selected records. A grey day can include an entire day of mathematics on paper, or a machine hard at work.

## Three weeks at the same desk

| Week beginning, UTC | New lead sessions | New workers | Other starts | Input tokens | Input less cache reads | Output tokens |
|---|---:|---:|---:|---:|---:|---:|
| 6 April | 28 | 356 | 2 | 424,265,090 | 24,546,900 | 5,005,480 |
| 11 May | 2 | 1 | 0 | 93,757,223 | 4,311,719 | 172,571 |
| 14 December | 1 | 284 | 0 | 4,867,566,440 | 70,882,284 | 11,982,041 |

A lead session is a conversation with the author. A worker is a session assigned a task. We count each once, when it first contributes to the account. A lead can call the same worker back. A worker can start another worker. A row tells us very little about how many were at work at once.

Take the two busiest weeks in the table. Which was busier? By worker starts, April. By input volume, December by a factor of 11.5. Take the recorded cache reads out of each and the factor falls to 2.9. We still have no measure of how much *new thinking* took place. We do have some remarkably good records of occasions on which we changed our minds.

## April · Two correct implementations of a mistake

We had divided the plane into squares. Each job could forget most of the primes in its square as soon as it had worked out which groups along the boundary were connected. How much room should we allow to describe those groups to the next program?

One side of a square measured 256 units. Include both ends and we had 257 positions to describe. We thought we could get a bit for free. Halve the position, send the integer part, recover the last bit from the parity of the coordinates of a prime.

Try 12 and 13. Both go out as 6. The prime that gives us the position may lie on the edge or a step behind it. The very fact we need to recover the missing bit has gone out with the rest of the square.

On 10 April the Python and C++ encoders agreed, byte for byte. Comparing the decoded positions with the original ones caught the mistake. [Try the repaired encoding](../../legacy/packing.md). It takes a few lines to exhaust all 32,896 combinations of group and position. We then had a separate question. Would all the groups fit?

On 13 April we stopped a run after [80,000 of 221,039 towers](../../legacy/docs-cuda-v1/supportive/2026-04-13-k36-campaign-postmortem.md), as we called the columns of tiles at the time. About 22% of the tiles processed had overflowed. A week later we could still provoke [a particularly instructive disagreement](../../tiles-maxxing/cpp-campaign-v2/docs/2026-04-21-lemma4-debug.md). A square said it had 27 contacts along one edge. Its neighbour said zero. Look at either square alone and we miss the comparison. Look at two overflowing neighbours and we can even get agreement again. Zero against zero.

The flag on the second report meant that we had failed to encode it. What would happen if the collector took it to mean that there was nothing there?

### What to ask the next agent

On 14 April [the author asked for a stronger comparison](../sessions/discovering-tile-operators/). Two calculations might well agree that we can get across the annulus. Did they agree about **which points we could get to from which others**?

We can put that question to a small instance. Give one program all the primes and all the allowable jumps. Give another program only the reports. Pick the contacts the theorem promises to preserve. For each pair, compare whether they belong to the same component. A single disagreement supplies two points worth investigating. A yes or no crossing test could have hidden it.

That last qualification about the contacts occupied us again in December. [Four primes in one square](../sessions/challenging-the-proof/) can make a crossing without ever reaching a side. Try dropping the width condition in the argument and asking a collector to recover that crossing from side contacts alone.

## May · Choosing a calculation worth nine hours

On 9 May we [asked whether the machines could tell us where to look](../sessions/hunting-for-k40/). A crossing found early could save us work. Several probes at large radii had taken nearly the full search. Perhaps we were getting close.

Stop there and make a prediction. The assistant picked out radii in the high 900 millions. A week later the inner radius in the [record of the successful scan](../../reference/archive/campaign-ledgers/k40-w524288-fine-and-855000001-audit-20260516.md) was **855,000,001**. The cost of searching also varied with radius. The timing suggestion gave us an experiment to try. It would have made a poor way of deciding where a moat lay.

Here are three numbers from the Saturday record.

| Quantity | Count | What we learn |
|---|---:|---|
| Worker sessions active that day | 0 | The conversation continued without a worker recorded in this account. |
| Tile reports collected | 2,689,814,835 | This is the volume of the calculation whose coverage we must check. |
| Tiles checked separately | 512 | We have a comparison on those particular tiles. |

The May ledger gives 32,931.8 seconds, or 9.15 hours. The **8.62 hours** in the abstract belong to the [December repeat](../../paper/editions/06-results-performance.md). With jumps of at most √40 we could find no crossing anywhere in the tested annulus. Subject to the [conditions on an actual run](../../paper/editions/05-campaign-methodology.md), that gives an upper bound on how far we can get from zero. The sample alone could never give us that bound. The last prime reachable from zero is a separate question.

One can see why the black outline in the calendar is funny. We could put the entire calculation in a single square and lose sight of it altogether.

## December · Asking two readers to do the join

We gave two AI readers the same little problem. The two lists were P F G H and F G H Q. Mark the third entry in the first list as reachable from the inside. Mark the third in the second as reachable from the outside. Have we established a crossing?

Both readers reproduced both lists. Both said yes. One went through H, the other through G.

[Open their answers side by side](../sessions/teaching-the-reader/). On a second attempt we asked them to put the marks in a four-row table. We gave them no correction. Both now placed the marks on different letters. There was too little information to decide whether a crossing existed. In the real algorithm we go to some trouble to give two jobs **exactly the same strip**.

This is a very small experiment. The second attempt was also a second reading. With two readers and no group given just another reading, we cannot tell how much credit to give the table. We can see precisely which step needed attention in the paper.

There is a harder problem for the reader who has understood the join. At K = 34 one machine had already found the farthest prime. Even after one exchange between the two machines, we were [short of 667,933,670 primes](../../legacy/counting.md) in the count of those reachable. Most of the missing primes were on the machine that had found the endpoint. Before looking up the answer, draw a path that crosses the dividing line twice.

## How long did an assignment last?

The earlier [timing census](durations.csv) ends on 20 December. We could account for 2,716 workers by then. The median recorded span was 3.4 minutes. Put all the spans end to end and they come to 391.6 hours. Just 53 of them, each over an hour, contributed 144.5 hours of that total.

| Period in the earlier census | Workers | Median minutes | Mean minutes | Spans over an hour |
|---|---:|---:|---:|---:|
| February–April | 1,807 | 3.0 | 7.7 | 30 |
| May–June | 597 | 3.4 | 4.1 | 1 |
| September–20 December | 312 | 6.6 | 23.1 | 22 |

In the last period one span alone runs to nearly 21 hours. A session can wait, be recalled, or overlap a hundred others. We also changed the way we recorded time. See the [four timing methods](METHOD.md) before comparing periods. The paper's estimate of the author's hours is a separate judgement.

## Read this with an agent

Start with [the questions](cases.csv). Each row gives a dated record, a possible mistake, a way of exposing it and a limit on what the check establishes. We chose these cases because we could follow an idea into a test. We cannot divide the number of mistakes by the number of sessions and obtain an error rate.

Give your reader one of these assignments.

1. **Audit a week.** Recompute the 11 May row from the daily records. Find the Saturday exchange. Explain how zero new conversations, one active conversation and a calculation lasting most of a working day can all be true.
2. **Try to fool the test.** Read the two April encodings. Produce a pair of inputs on which comparing two encoders would give false comfort. Specify the extra observation needed to detect it.
3. **Interrogate the island.** Start with [the conversation](../sessions/discovering-the-island/). Sort the evidence into a walk, an enclosure and a census. Which would we need to establish separation from zero? Which to count 215,967,229 primes? Explain the subtraction of 95.
4. **Challenge our interpretation.** Design a repeat of the reader experiment that separates the effect of a table from the effect of trying twice. Write down the scoring rule before looking at either answer.

Ask for the file and the observation behind each conclusion. Where the private record would be needed, say what is still unknown. A useful first question of any such reader is the one our two encoders ought to have asked of each other. **What mistake could we both have made?**
