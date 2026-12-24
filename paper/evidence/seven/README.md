# A path requiring seven crossings of one cut

[Try landing 437](index.html) · [The two pieces](../../../verification/direct-annulus/CUTS.md) · [The proof](../../../formal/seven/)

At the end of jump 437 we are on the very first column of the right farmer's land. Six units to the left is a perfectly good place to land, as far as the length of our legs is concerned.

Look at the last digit of each coordinate.

![The seven jumps across the cut. In the enlarged part of the walk the impala lands on the right at jump 437. Two more jumps on that side and it returns to the left.](../../figures/seven.svg)

<details>
<summary>What stopped us?</summary>

The squares of the last digits, 8 and 1, end in 4 and 1. The sum ends in 5. The norm is 6,400,190,589,939,785. Both coordinates are nonzero. We cannot have a Gaussian prime.

Try **Step back**. Landing 436 is on the other side as well. This time there really is a prime for the impala to stand on.

</details>

We can choose any starting prime within six units of the inner circle of the ring in §D.4.1. We want to reach one particular prime $Q$. Can we arrange things so that the farmers only have to pass the pencil across this line six times?

Start at $Q$ and work backwards. For each of the seven jumps at which we changed sides you can try all 112 possible displacements. A number tells you which set we can use for the argument in §D.4.1. **Membership alone does not imply primality.** To rule out all walks with six changes we can let the impala stand on a great many extra points. A cross gives you an actual divisor. At 7 we have already spent too much.

## Check it

Save [the page](index.html) and open it locally. The page contains the picture and all seven neighbourhoods. Use the arrow keys or select a landing directly. The two step buttons show the previous and next primes of the [actual walk](walk.json) relative to the selected jump.

Run the following here with Python 3.10 or later and Node.js 20 or later.

~~~sh
python3 -B check.py
node build.mjs --check
node test.mjs
~~~

* [check.py](check.py) checks the walk and all 426,644 exclusions. It reconstructs the displayed [neighbourhoods](windows.json) from the [full certificate](../../../formal/seven/rows.xz). Use `--write` to save them.
* [build.mjs](build.mjs) puts the picture, neighbourhoods and [controls](controls.js) into one file. Omit `--check` to rebuild it. The [test](test.mjs) exercises all 784 choices.
* [Lean](../../../formal/seven/) proves that seven changes of side are possible and necessary. The point came from a much larger search. You can check the proof without having to repeat that search.
