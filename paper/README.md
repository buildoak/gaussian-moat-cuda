# Independent Tile Operators for Gaussian Moat Computation

Nick Oak · 18 December 2026 · [Read the paper](main-appendix/paper.pdf) · [How to cite](../CITING.md)

Suppose I have a very large piece of graph paper and a very large number of friends. I cut the paper into little squares and post each of them a square. I would like to know if an impala can get from one end of my sheet to the other.

One important detail. By the time the first answer arrives in the post, its author is quite entitled to have thrown away the square.

What should I ask them to write in the letter?

![Find the 50 primes, mark paths through them, note which groups meet the green band and write a short list for each side.](figures/module32-intuition.svg)

## Where to start

If you have ten minutes, take [Nine questions for an impala](experiments/). Try the first one and skip straight to number six. Knowing everything I can reach from zero turns out to be a remarkably bad way of remembering where I got to.

The PDF has a linked table of contents and a separate index of the pictures. Figures keep their numbers when we return to them in the appendices. Click **Figures** at the top of a page to jump back to the index.

- **I have never heard of Gaussian primes.** Start at §1. Try [these three rings](evidence/four/) when you get to the impala at radius 46. Then try making [one mistake](evidence/errors/). It is a mistake I made in the [first draft](../reference/tileop-history.md).
- **I want to build it.** Sections 2 and 3 are the route I have in mind. Watch the same fifty primes travel through Figures 11, 14, 15, 16, 18 and 47. The last one is in Appendix A. There is a real 2,506-prime tile in Figure 48. Appendix B puts the reports together.
- **I don't believe you can forget that much.** Start at Figure 24. Try removing the component in the picture that has touched neither band. Then read §4.5. The [first column of an actual run](evidence/frontier/) contains 710 such components. Section 4.7 and Appendix E ask how big this list can get. [Lean proofs](../formal/).
- **What did we find?** Sections 5 and 6. The answer changes if I give you the first prime for free. The most satisfying example, for me, is [a walk of 62,636 primes with no way to get to the start](../verification/island/). Appendix D follows the money, memory and individual jumps.
- **Is this reproducible?** Start with [one path and an ordinary computer](evidence/). Then [look at what changed in December](evidence/release/). The [second computation](../verification/direct-annulus/) gives the impala extra places to land. It makes the negative answer harder to get.

If you have read a much earlier version, [here is the sequence of drafts, public code and experiments](../reference/tileop-history.md). The experiments up to October and the ones prompted by the subsequent results are separated in the paper.

## Source and evidence

[Build the paper](main-appendix/) · [Regenerate the pictures](figures/) · [Bibliography](main-appendix/references.bib) · [Experiments and independent checks](evidence/) · [Proof guide](../formal/)

There is a formula from March that I would like you to try for yourself. [Two farmers, one pencil.](evidence/handover/) Which word is missing from the instruction “give the pencil to your neighbour”? See §3.4.1.

The paper answers a finite question. [OpenAI's general theorem](https://github.com/openai/math/blob/adc7f1241b42e322a6451854ab7e4b4c146bf78a/preprints/Bounded-Step-Walks-on-Gaussian-Primes-September-26-2026/paper.pdf) and [John Tinsman's endpoint calculations](https://doi.org/10.20944/preprints202612.0779.v1) answer two other questions. Section 6.4 explains why you might want all three.

For the independent check of all six of Tinsman's answers in §6.17, start with [one jump from the wrong prime](figures/escape.svg). The two programs for [following his paths](../verification/compare-paths/) and [checking his boundaries](../verification/compare-curves/) take their inputs from [his deposit](https://doi.org/10.5281/zenodo.24600452).

In §6.19 we turn around. Start near an outer circle and try to get in. [Choose a starting prime](evidence/bet/) and move the other circle one unit at a time. I know which prime you need for width 575,162 even if I have never seen your walk.

At the end of Appendix C.2 one integer gives the impala two extra places to stand. [Can you spot the mistake](evidence/witness-table/letters/) with all 512 bytes of the two reports in front of you? Look at Figures 53 and 54. Then [try a different size of tile](../formal/locations/TwentyFour.lean).

I went back to an experiment which had stopped after just 259 reports. [Try giving the impala one more unit on the right](evidence/columns/index.html). Now erase Z. How did a question about the speed of an H100 give me the resolution of a VGA screen? [See the proofs for Appendix F.3.](../formal/corners/)

[Try to split the jump in Figure 66](evidence/split/). This one lands on an island with four primes. To understand how we can tell, [read the 17 rows of numbers](../formal/island/shore/Pebble.lean). To see how we get from the long walk to those four primes, [start on the mirror](../formal/island/shore/).

Remember P in Figure 28? In Figure 67 we find [three ways into a pair of primes](../formal/island/tickets/). I can use any one of them if you give me two long jumps. Give me just one and I can tell you where I will take it.

One last exercise in Appendix F. The nearest prime on the list doesn't have a neighbour. The next nearest can get to 86,868 other primes. [Try erasing one landing](evidence/runner/) on the way to the farthest one. Then [check that you can't do any better](../formal/enclosure/price/).

Or start with §6.15. [Give me four bytes.](evidence/bypass/) I’ll show you one of 4,245,696,000 shortest walks around a single bad dot. The next picture in the paper explains why it cost just one extra jump on the long road from zero.

## What can I check right now?

From the repository root, try the first line with Python 3.10 or later. The second does the same work and checks each point of the long walks in [the independent search](../verification/direct-walk/). Both use the standard library.

~~~sh
python3 -B paper/check.py
python3 -B paper/check.py --walks
~~~

This little [guide in Python](check.py) prints the commands it runs. Try taking out just the one that interests you. For example, `python3 -B verification/source32/turn/replay.py` shows why all 720 shortest walks have to leave the farm.

For the CPU checks of recorded GPU results, add CMake 3.22+, a C++20 compiler with 128-bit integers, and the usual Unix tools including `patch`. On Linux or macOS, run

~~~sh
cmake -S verification -B build/verify -DCMAKE_BUILD_TYPE=Release
cmake --build build/verify --parallel 2 --target bz_exact_check \
    tile_sample_check span_cert_check postflight_check source32_check exact_global_uf
python3 -B paper/check.py --walks --native build/verify
~~~

CMake fetches nlohmann/json 3.11.3. For an offline build add `-DFETCHCONTENT_SOURCE_DIR_NLOHMANN_JSON=/path/to/unpacked/source` to the first line. The checks themselves need no network or GPU.

Three further options work with either command.

- `--origin` starts at $1+i$ and checks every jump to the [two proposed endpoints](../verification/origin-walk/) for $\sqrt{34}$ and $6$. Allow considerably longer for this one. The Python version uses twelve bases for primality. With `--native` the C++ version uses seven and checks for repeated primes as well.
- `--pictures` rebuilds [the figures](figures/) in a temporary directory and compares [the book](experiments/) with its sources. Add Node.js 20+ and a C++17 compiler with 128-bit integers.
- `--lean` rebuilds [the mathematical library](../formal/) and checks its axiom dependencies. Install Lean 4.22.0. The [long path certificates](../formal/paths/), the [four shortest walk counts of §6.15](../formal/bypass/), the [walk from the other end in §6.19](../formal/inlet/) and the [executable island check](../formal/island/) have separate instructions.

What does a clean run tell you? A path can be checked one jump at a time. The CPU checker can also reconstruct a sample of what the GPU sent. It cannot read a letter we did not keep. To redo the exhaustive computations see [the direct annulus search](../verification/direct-annulus/) and [the disk at K = 32](../verification/whole32/).
