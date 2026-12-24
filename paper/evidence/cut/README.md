# Can the impala get to the jump?

In §2.3 we draw a vertical line at $x=4{,}000{,}000$. The impala may jump up to $\sqrt{26}$. Here are two primes on opposite sides of the line.

$$
P=(3{,}999{,}999,3{,}999{,}964),\qquad Q=(4{,}000{,}001,3{,}999{,}964).
$$

The jump from $P$ to $Q$ costs only two units. Both primes are farther from zero than the upper bound in Table 1 of [Gethner, Wagon and Wick](https://doi.org/10.1080/00029890.1998.12004889). Why can we be quite sure that this fails to disprove their result?

## Start at the other end of the question

Instead of trying to get here from zero, start at $P$ and try to get away.

Take one step to $c=(4{,}000{,}000,3{,}999{,}959)$. Its squared length is $1^2+5^2=26$, exactly the allowance. Here are the six primes we can reach, including the one we started on. Write down coordinates relative to $c$.

| Prime | Offset | Squared distance from $c$ |
|---|---|---:|
| $c$ | $(0,0)$ | 0 |
| $P$ | $(-1,5)$ | 26 |
| $Q$ | $(1,5)$ | 26 |
| | $(4,2)$ | 20 |
| | $(0,-2)$ | 4 |
| | $(-1,-3)$ | 10 |

Every row is within one jump of the first. Have we left anything out?

Try a point one unit to the right and one up from $P$. It is $(4{,}000{,}000,3{,}999{,}965)$. Both coordinates are divisible by five. Its norm is composite. In the entire neighbourhood of the six there are 213 distinct sites to check outside the table. None lies on an axis and each has composite norm. There is no way out. Since jumps can be reversed and zero itself is too far away to reach any of the six in a single jump, there is no way in.

## Check every landing

Run from the root of the repository.

~~~sh
python3 -B paper/evidence/cut/check.py --verbose
python3 -B formal/paths/check_cut.py
~~~

[The first calculation](check.py) uses trial division and prints a proper factor for every exclusion. A jump can change each coordinate by at most five, so the small box around the table covers the whole search.

[The Lean proof](../../../formal/paths/Cut.lean) uses primality certificates for the six, proves that the list of possible exits is complete and excludes each exit. The theorem named **component** identifies the entire component of $P$ in the plane. The theorem **unreachable** admits the origin as an extra vertex.

This calculation explains why the greatest radius seen in an unrestricted search from a cut need not be reachable from the origin. It does not recover the authors' numerical bound.
