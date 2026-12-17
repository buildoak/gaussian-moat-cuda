# Nine questions for an impala

You have just spent the better part of a day drawing me a path which crosses a ring of Gaussian primes. I am being difficult. I want you to show me how to get to the first prime.

**[Download the little book](index.html)** with the download button on GitHub and open the saved file in a browser. Everything is in it. There is nothing to install. You can switch to the drawings or print all nine questions and answers.

![Moving the circle by a single unit takes the furthest accessible prime out of the finishing band. A different ring has a crossing the impala cannot reach.](../evidence/four/comparison.svg)

If you prefer, take the nine problems one at a time. These links take you to the drawings, the programs that made them and ways of checking my answers.

| | What happens if I… | Paper |
|--:|---|---|
| 1 | [give you the first prime for free?](../evidence/four/) | §1.5 |
| 2 | [let one composite number through?](../evidence/errors/) | §1.5 |
| 3 | [read only the two letters on my desk?](../evidence/letters/) | §§3.2.5, 3.4.2 |
| 4 | [save six bytes on each side of a fence?](../evidence/release/ports/) | §3.4.1 |
| 5 | [test for primality only once?](../evidence/witness-table/) | Appendix C.2 |
| 6 | [forget the primes I couldn't reach?](../evidence/seam/) | §7.3 |
| 7 | [borrow just one more unit from the farmer on my left?](../evidence/turn/) | §6.13 |
| 8 | [forget all but the last of 162,856 primes?](../evidence/exit/) | §6.10 |
| 9 | [take away a compulsory jump?](../evidence/finish/) | §§6.11–6.12 |

## How it works

The book copies [the nine original experiments](questions.mjs) into a single file. Only the one you are reading runs. Turning the page starts the next experiment from scratch. For printing, it uses the drawings in the paper and the accompanying notes.

With Node.js 20 or later, run the following from the repository root. The first command compares every byte with a new copy made in memory. The second writes a new copy.

~~~sh
node paper/experiments/build.mjs --check
node paper/experiments/build.mjs
~~~

The check covers the assembly of the book. The links in the table take you to the mathematical checks.
