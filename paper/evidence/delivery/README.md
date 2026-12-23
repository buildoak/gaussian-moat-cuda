# How delivery order affects storage

[Take the collector’s place](index.html). Save the HTML file and open it locally. For a start he has received 1, 0 and 3. Have a look at the desk. Column 3 contains a crossing. Why is he still waiting?

In §7.2 we let [four workers](../letters/README.md#what-if-the-reports-arrive-backwards) deliver the columns in three orders.

![The same 28 letters arrive in order, in reversed pairs and backwards. The largest pile of unopened letters has size 5, 9 or 28.](../../figures/delivery.svg)

Here we can try any of the 5,040 orders. The little ring goes from radius 35 to radius 47. We want to make the collector wait for the very last delivery before he can answer. Can we do this if his desk holds just 16 letters?

<details>
<summary>How I would do it</summary>

Send him 0, 1 and 2. Then 4, 5 and 6. Then 3.

The last column he receives puts 4 + 5 + 4 + 3 letters on the desk. Whatever order we choose, we must hold back one of the columns from 0 to 3. Otherwise he could read column 3 and discover the crossing. So columns 3 through 6 must all be on the desk together at the last delivery. This proves that 16 is the best we can do.

There are four choices for the last delivery and we can arrange the other six columns any way we please. That gives 4 × 6! = 2,880 orders in which the collector has to wait until the end. Only some fit on a desk of size 16.

Now try radius 48. The new outer collar makes all the difference. We need all 30 letters to return a negative by the rule of §7.2. Deliver the columns in order and we need room for only five.

</details>

The rule is important. We let him read the next column whenever he can, beginning at zero. If you let him open any two letters he pleases, there is a [much quicker way](../letters/README.md#two-reports-or-27) to see the crossing at 47.

The desk also appears in [the Lean proof](../../../formal/TileOp/Delivery.lean). For the lower bound see `sixteen`. For an order attaining it see `tight`. The theorem `packets` applies to any number of complete columns with correct reports.

## Check every order

From this directory, with Node.js 20 or later, run

~~~sh
node build.mjs --check
node test.mjs
~~~

The [builder](build.mjs) combines the [survey and collector](../letters/model.js) with [the desk](delivery.js) and the [page](page.html). Run it without the flag to regenerate the standalone file. The interactive example computes the groups and the letters locally in a single thread.

The [test](test.mjs) compares the three orders on both rings with the worker threads. It then checks every delivery of every order against a separate count. Just look at the columns that have yet to arrive. The collector has read exactly those columns whose numbers are smaller than the least missing number. Compare the groups after each step with the original computation in order.
