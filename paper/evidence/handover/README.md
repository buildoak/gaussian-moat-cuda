# Could I have the pencil back?

You start at (8599, 8656). I finish at (8608, 8667). You can draw on your sheet. I can draw on mine. There are ten primes where I could take the pencil from you.

[Pick one](index.html). On a phone use the arrows or the list of coordinates. It works offline.

I want to go from **u** to **w** with the shortest jumps possible. For each possible meeting place $v$ find the least jump bound that gets you from $u$ to $v$ on your own land. Do the same for me starting at $w$. We have one impala between us, so take the larger answer. Here are all ten calculations in squared units.

| Meeting place | Yours | Mine | Impala needs |
|---|---:|---:|---:|
| 8600, 8657 | 2 | 16 | 16 |
| 8603, 8658 | 10 | 16 | 16 |
| 8606, 8659 | 10 | 16 | 16 |
| 8600, 8663 | 26 | 16 | 26 |
| 8602, 8663 | 26 | 16 | 26 |
| 8605, 8664 | 26 | 16 | 26 |
| 8602, 8667 | 26 | 10 | 26 |
| 8603, 8668 | 26 | 10 | 26 |
| 8605, 8668 | 26 | 10 | 26 |
| 8600, 8669 | 26 | 10 | 26 |

At the fourth prime, look at our last and first jumps. I turn round and go straight back to the dot you have just come from. Each of us chose the fewest jumps at **our own** least jump bound. There can be a shorter walk at the larger of the two bounds.

Now let me return the pencil.

![The two surveys contain 23 primes. Passing the pencil at ports 1, 2 and 3 brings the largest squared jump down from 16 to 10.](../../figures/handover.svg)

The problem with the [formula I had in March](../../../reference/tileop-history.md) is the number of times we are allowed to change hands. With just one change the table gives 16. With three changes we can manage with 10. Leave the paper exactly the same size for both questions. See §3.4.1 of [the paper](../../main-appendix/paper.pdf).

## Three ways to check

* [The little program](survey.mjs) finds all 23 Gaussian primes by trial division. It tries longer and longer jumps until it can reach the destination by breadth-first search. Select **Give it back** to see a shortest walk in the union. The port numbers always refer to the partition at $K=10$.
* Run `node build.mjs --check` in this directory. This [second calculation](build.mjs) lets each dot in turn serve as an intermediate stop. The new price between two dots is the smaller of the old price and the larger of the two prices via the intermediate dot. It checks the whole table and every step the reader can see. Use `node build.mjs` to rebuild the standalone file.
* [MeetingPrices.lean](../../../formal/farm/MeetingPrices.lean) verifies the least possible cost to get to every prime in each survey. Try to invent a price which is too high. Can you reach the prime at the lower price without breaking the rule in `cap`? The build script compares its results to the numbers in this source file. [Run Lean separately](../../../formal/farm/) to check the proofs, including the one for the same question on the two farms in Figure 17.
