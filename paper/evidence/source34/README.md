# What would the next line cost?

At [K = 32](../source32/) we got the two numbers at the end of Tsuchimura's table back. How far could we go? How many primes could we get to?

For K = 34 I know where to put the outside circle, thanks to [John Tinsman's preprint](https://doi.org/10.20944/preprints202612.0779.v1). One jump past his endpoint, rounded up. It is going to take rather more work to answer the second question.

Here we counted the whole disk on one RTX 4090. In [§6.3](../../editions/06-results-performance.md) we cut it in two and gave each half to a separate machine. To compare the saved answers, run from the repository root with Python 3.10 or later and its standard library.

```sh
python3 -B paper/evidence/source34/count.py
```

Look for **6,712,781,530,440** in both calculations. The [script](count.py) checks the files in [measurements](measurements/), compares the two census summaries and checks the arithmetic. It takes the searches as inputs.

## First, does the counting work?

Give the impala a little disk. No leaving the disk. The first time I ask the GPU to wait for the CPU to finish putting the reports together. The second time we do the two jobs at once. I also give the problem to a CPU program working directly with the primes.

| Radius | Primes in the octant | Reachable | Missed |
|---:|---:|---:|---:|
| 478 | 10,179 | 10,179 | 0 |
| 768 | 24,220 | 24,220 | 0 |
| 2,048 | 148,096 | 148,095 | 1 |
| 8,192 | 1,979,012 | 1,978,793 | 219 |
| 11,319 | 3,639,120 | 3,638,515 | 605 |

The three answers agree in each row. At 768 we used to miss one. Can you find the new jump to the prime on the axis? Have a look at [Appendix D.5](../../editions/appendix-d-additional-results.md). And if you think the two programs might agree beautifully on small disks and disagree on the real one, try [the two primes on port three](REPLAY.md#historical-files).

## Now give it a disk of radius 24,289,458

[Here is what the GPU and the program joining the reports told me.](measurements/runs.csv)

* The farthest point is (3,587,889, 24,023,000), with the smaller coordinate first.
* Of the 8,944,826,920,731 Gaussian primes in the closed octant of the disk, **6,712,781,530,440** are reported reachable. This includes 634 strictly inside radius 101. Zero is free.

For the first answer, compare [a walk to it](../../../verification/origin-walk/) with [the upper bound from a separate search](../supplement/sweeps/tip34.json) in §D.4.2. Both censuses found the same maximum. For the population we can even [dispense with the graph](../k32-coverage/#counting-without-estimating-density). The [three rows](disk34.tsv) count all primes through the endpoint's norm, one jump farther out and at the rounded radius.

The **reachable count is a measurement**. The single GPU run took 32,833.432 engine seconds. We can independently regenerate the weights of 512 of its 3,535,361,206 tiles. Its annulus audit passed with two warnings about missing distributions. I have kept the status `DIAGNOSTIC_NON_CLAIM` on the count.

In the [two-machine calculation](../connectivity/split34/joined.json) the left half alone gave us the right farthest prime. A single passage from left to right still missed **667,933,670** primes. Follow [the returns across the cut](../../diagrams/data/rounds.csv) to see where they were. Even the complete join relies on the reports from the two halves.

## What you can repeat

* [Repeat both joins at the cut](../connectivity/) from the saved frontiers (§D.7).
* [Rebuild four selected tiles](REPLAY.md#four-tiles) or [check the samples and five controls on a CPU](REPLAY.md#the-cpu-audit). These use the archived checker for K = 34.
* [Read the original CUDA instructions and the conditional proof in Lean](REPLAY.md#historical-files). The [records](measurements/records.json) identify the source, executable, inputs, individual clocks and results.
