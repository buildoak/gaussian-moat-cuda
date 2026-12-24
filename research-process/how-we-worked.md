# How we worked

What did we ask the next agent to do when the previous one had come back with an answer?

In April a crossing verdict seemed too small a target. We could have two programs agreeing about the existence of a crossing for quite different reasons. [Nick asked whether the groups themselves agreed](sessions/discovering-tile-operators/). Months later, as we tried to explain what survived in a report, [four primes in one square](sessions/challenging-the-proof/) exposed just how carefully we had to state the answer.

The same problem came up in code. A positive answer let us ask another program to check every landing. A negative gave us no path to inspect. We kept counts of the tiles delivered, checked the coverage, recorded overflows, sampled reports and, for selected searches, [tried a different upper-bound calculation](../verification/direct-annulus/). The [search record](sessions/hunting-for-k40/) shows the difference between asking where to look and asking what a calculation establishes.

When we tried teaching the join we could give two readers the same task independently. We kept their first answers, including the wrong ones. A second assignment asked for the intermediate table. [Read both attempts](sessions/teaching-the-reader/). The table let us see which two objects each reader had identified.

These are three uses of a second calculation. Change the question until a hidden assumption matters. Change the implementation so that it can fail in a different way. Ask for an intermediate result that makes the mistake visible.

For Nick's account of how this started, read [On the use of AI](../paper/editions/back.md). For the implementation history, start with [the day a moat became a candidate](../legacy/candidate.md).
