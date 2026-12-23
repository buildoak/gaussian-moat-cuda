# A longer route with identical tile reports

[Put a pin through a prime](index.html). Save the file and open it locally. You can cover any one of the six primes from the first walk in §1.5. Its primality is quite safe. The pin simply means that our impala may no longer land there.

Try the second prime.

![Two copies of the first walk in §1.5. Once we cover the second prime, the impala has to go round by the two primes on the right. Four of the 34 surveys change. All the letters agree.](../../figures/pin.svg)

You are the collector. I give you all 34 letters, each 256 bytes long. Can you tell me if there is a crossing? Now, using those very same letters, can you tell me if five jumps will do?

<details>
<summary>Which farmer has to write a new letter?</summary>

Have a look at the little green square. The three neighbours of (19, 46) can still get to one another by way of (21, 44) and (21, 46). Every farmer who sees the pin can see all of the square. Even if he is working on just the strip of land he shares with his neighbour, he can still make the detour.

What about the order of the groups? The prime under the pin was never first. And it was too far from either circle to carry a mark.

All four farmers can send the original letter. The other thirty farmers never saw the pin. The collector will give us the same answer on both boards, whatever clever thing we ask him to do with the letters. For the question about five jumps one of those answers must be wrong.

Now cover (19, 44) instead. We still have a crossing. This time three farmers change one bit each. Open the letters and look up byte 196 in Appendix A. What did we lose?

Finally, try (20, 53).

</details>

## Check it

The letters answer the existence question for these boards. A separate calculation with the actual primes measures the distances. In §7.4 we allow a choice of occupied sites. If you already know the rule for making the board and the location of the pin you can always make the board again.

Run the following here with Python 3.10 or later and Node.js 20 or later.

~~~sh
python3 -B check.py
node build.mjs --check
node test.mjs
~~~

* [Python](check.py) sieves the norms, joins neighbouring primes, finds the least point of each group and writes the 8,704 bytes. It also finds shortest walks by breadth-first search. Add `--json` for all the sites, tile addresses, letters, walks and changes.
* The [interactive example](controls.js) uses the [survey and collector of §3.2.5](../letters/model.js) and a [separate search](readings.js). The [test](test.mjs) checks all six choices of pin against Python. Run the [builder](build.mjs) without the flag to regenerate the standalone file.
* [Lean](../../../formal/TileOp/Pin.lean) checks the 79 sites, the two minima for the example in the paper and the equality of the reports with the coordinates of the representatives included. See `same` and `no_distance`. The comparison of actual bytes is made by the first two programs.
