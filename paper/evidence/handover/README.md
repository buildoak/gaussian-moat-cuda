# Paths across two overlapping tiles

Start at (8599, 8656) and finish at (8608, 8667). Each farmer can draw only on one sheet. Ten primes appear on both sheets.

[Pick one](index.html). On a phone use the arrows or the list of coordinates. It works offline.

We want to go from **u** to **w** while making the longest jump as short as possible. For each possible meeting place $v$ find the least jump bound that gets you from $u$ to $v$ on the first sheet. Do the same on the second sheet starting at $w$. We have one impala between us, so take the larger answer. Here are all ten calculations in squared units.

| Meeting place | First sheet | Second sheet | Impala needs |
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

At the fourth prime, look at our last and first jumps. The second farmer goes straight back to the dot the first farmer has just left. Each chose the fewest jumps at a separate least jump bound. There can be a shorter walk at the larger of the two bounds.

Now let the second farmer return the pencil.

![The two surveys contain 23 primes. Passing the pencil at ports 1, 2 and 3 brings the largest squared jump down from 16 to 10.](../../figures/handover.svg)

When the two farmers can change hands only once, the best cost is 16. With three changes we can manage with 10. See §3.4.1 [on joining reports](../../editions/03-algorithm.md).

## Two ways to check

* [The little program](survey.mjs) finds all 23 Gaussian primes by trial division. It tries longer and longer jumps until it can reach the destination by breadth-first search. Select **Give it back** to see a shortest walk in the union. The port numbers always refer to the partition at $K=10$.
* Run `node build.mjs --check` in this directory. This [second calculation](build.mjs) lets each dot in turn serve as an intermediate stop. The new price between two dots is the smaller of the old price and the larger of the two prices via the intermediate dot. It checks the whole table and every step the reader can see. Use `node build.mjs` to rebuild the standalone file.
