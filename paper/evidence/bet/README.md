# Where would you like me to put your impala?

![The three starting bands cover 81 possible primes on the outside. At width 575,162 I can deliver an impala to P but not to Q.](selection.svg)

Open [index.html](index.html) locally. No server or network needed. Pick **Q** and change the width. Then pick **P**. If you let me choose the width, I can insist on knowing your starting prime in advance.

I have taken the primes on the outside of [John Tinsman’s line](../../../verification/compare-curves/#outside), in the octant with the smaller coordinate first. At each of three widths I have to consider every prime in the starting collar on that side of the line. The same prime can appear in more than one of these lists. Together they give [81 dots](../../../verification/compare-curves/starts.csv). I have put them in order of their distance from zero. The dots are stacked to keep them apart on a small screen.

| Width | Outside primes in the starting collar | Those which work |
|---:|---:|---|
| 575,163 | 54 | None |
| 575,162 | 53 | P |
| 575,161 | 62 | P and Q |

How do I know there is no good start **inside** the line? Every prime in there falls short of the outer collar and there is no jump over the line. That takes a calculation on the [deposited curve](https://doi.org/10.5281/zenodo.24600452). We pass from the last two columns of the table to the [actual walk](../../../verification/direct-walk/#inwards) by making or omitting the first jump. Section 6.19 of the [paper](../../main-appendix/paper.pdf) tells the story.

Run `node build.mjs --check` for a test of all 243 choices, comparing the integer collar decisions with arbitrary precision squares and the three recorded answers. Run without `--check` to rebuild the page and illustration. Node.js 20+ suffices. The page reads the results of the searches. It does not perform those searches again.

For the proof, start at [`Below.three`](../../../formal/TileOp/Below.lean). For the sizes and greatest norms of the components run `python3 -B verification/compare-curves/below.py` from the repository root. To reproduce the complete outside lists, follow the [archive instructions](../../../verification/compare-curves/#outside).
