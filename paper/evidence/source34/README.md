# What would the next line cost?

At [32](../source32/) we got the two numbers at the end of Tsuchimura's table back. How far could we go? How many primes could we get to?

For 34 I know where to put the outside circle, thanks to [John Tinsman's preprint](https://doi.org/10.20944/preprints202612.0779.v1). One jump past his endpoint, rounded up. It is going to take rather more work to answer the second question.

## First, does the counting work?

Give the impala a little disk. No leaving the disk. The first time I ask the GPU to wait for the CPU to finish putting the reports together. The second time we do the two jobs at once. I also give the problem to a CPU program working directly with the primes.

| Radius | Primes in the octant | Reachable | Missed |
|---:|---:|---:|---:|
| 478 | 10,179 | 10,179 | 0 |
| 768 | 24,220 | 24,220 | 0 |
| 2,048 | 148,096 | 148,095 | 1 |
| 8,192 | 1,979,012 | 1,978,793 | 219 |
| 11,319 | 3,639,120 | 3,638,515 | 605 |

The three answers agree in each row. At 768 we used to miss one. Can you find the new jump to the prime on the axis? Have a look at Appendix D.6. And if you think the two programs might agree beautifully on small disks and disagree on the real one, [here is one way of making that happen](../../../verification/source32/wrap/).

## Now give it a disk of radius 24,289,458

[Here is what the GPU and the program joining the reports told me.](measurements/runs.csv)

* The farthest point is (3,587,889, 24,023,000), with the smaller coordinate first.
* Of the 8,944,826,920,731 Gaussian primes in the closed octant of the disk, **6,712,781,530,440** are reported reachable. This includes 634 strictly inside radius 101. Zero is free.

We have three ways of getting at the first answer. There's [a walk to it](../../../verification/origin-walk/), [an upper bound from a separate search](../../../verification/direct-annulus/#suppose-somebody-has-told-me-the-answer), and the maximum returned along with the count. For the population we can even [dispense with the graph](../k32-coverage/#what-would-the-next-line-of-tsuchimuras-table-cost).

The **reachable count is a measurement**. We have one run covering 3,535,361,206 tiles on an RTX 4090. We can independently regenerate the weights of 512 of them. I would particularly like somebody to try the second question another way. I have kept the status `DIAGNOSTIC_NON_CLAIM` on the count.

Try `python3 -B count.py`. This small script reads the numbers in the files and checks the arithmetic in D.6. The [conditional proof in Lean](../../../formal/TileOp/Disk34.lean) spells out what we would have to know about all the local reports to use the count. Here the part that took just over nine hours is a hypothesis.

## What you can repeat

* [Rebuild the samples and replay the controls on a CPU](REPLAY.md). The full run's static annulus check passed with two warnings about missing distributions. It did not validate the global count.
* [Start the CUDA experiment again](../../../verification/source32/#the-large-disk-at-34). The large disk is a considerable job. The five controls should come first. See the [records](measurements/records.json) for the source, executable, inputs, individual clocks and results.
* [Take two farms next to the reported endpoint](../../../verification/source32/turn/). For these small examples we can work out exactly what each report should contain. The experiment includes these two windows and the two which straddle the limit of the old packing scheme.
