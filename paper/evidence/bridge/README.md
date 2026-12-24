# Shortest walks between fixed port representatives

Open [index.html](index.html) locally. Start with [the two farms](../../figures/module323-real-mapping.svg) in §3.2.3. Take one step back from A to X. Suppose we can enter the sixth port anywhere. Which landing can we leave out? Now insist on visiting R. Try **Prove the minimum** and add one jump once the two searches have finished.

The representatives of the fifth and seventh ports are fixed. In the coordinates of the drawing they are (−1, 38) and (3, 74). The representative of the sixth port is R = (1, 54). Add (20,000,000, 70,206,976) to get the Gaussian integers. Each squared jump length is at most 36. See [§F.4](../../editions/appendix-f-lean.md) for the argument.

| Walk | First ten | From X to Y | Last six | Total |
| --- | ---: | ---: | ---: | ---: |
| As drawn | 10 | 4 | 6 | 20 |
| Omit A | 10 | 3 | 6 | 19 |
| Visit R | 10 | 5 | 6 | 21 |

## How far can we look for a shorter walk?

As far as we like. Split a walk of at most r + s jumps after r jumps, or at its end if it ends earlier. There would be a prime on both lists in the corresponding row below. The searches allow every Gaussian prime, even outside the two farms. For each prime from which we may still jump we check all 112 possible displacements.

| Ends | Allowances | List sizes | Common primes | Minimum |
| --- | ---: | ---: | ---: | ---: |
| Five and seven | 9 + 9 | 52 and 45 | 0 | 19 |
| Five and R | 9 + 3 | 52 and 18 | 0 | 13 |
| R and seven | 3 + 4 | 18 and 14 | 0 | 8 |

The walks give the upper bounds. The last two rows show why visiting R costs two extra jumps. The result concerns these particular primes. We needed more information than the two reports to obtain it.

## Repeat the checks

Run these commands from this directory. The Python check needs only the standard library and [data.json](data.json). It need not trust the two captured surveys.

```sh
python3 -B check.py
node build.mjs --check
node test.mjs
```

The file includes 578 recursive Lucas certificates for the norms and their supporting primes. For a proposed prime n, we check a complete factorisation of n − 1 and an element of order n − 1 modulo n. There must be at least n − 1 distinct units. For each rejected site the file supplies a proper divisor of its norm. All sites tested are strictly inside the open octant. Both the Python code and the page verify the arithmetic, the coverage of the searches and the exhibited walks.

To reproduce the small file from the two recorded inputs, run `python3 -B propose.py`. This compares the proposed bytes with the saved file. To rebuild the single-file experiment, run `node build.mjs`. The tests also read the paths in [the drawing in §3.2.3](../../figures/module323-real-mapping.svg) and compare the three distance lists with [Bridge.lean](../../../formal/farm/Bridge.lean).

The Lean proof takes a separate route. It uses the [verified surveys](../../../formal/farm/README.md), checks an enclosure of each search and verifies the walks. It does not read `data.json`. The lower bounds would still follow from disjoint enclosures if some entries in the enclosures were redundant.
