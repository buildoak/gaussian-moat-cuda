# I asked for the wrong column

[Start with the last column.](index.html) If 410,041 were prime the
answer would have to be 1 in every row, by Fermat's little theorem.
And it is. Can you find a reason to stop looking for a proof of
primality?

![A factor from each of the bases 2, 5 and 7. The fourth row gives no answer.](four-rows.svg)

In the first row we find 1 one step earlier too. Go back just once
more. Squaring 202,211 and dividing by 410,041 gives remainder 1.
In other words, 410,041 divides

$$
202\,211^2-1=202\,210\cdot202\,212.
$$

Neither factor is big enough. A prime which divides a product has to
divide at least one of the factors. We are done.

## Why was I interested in 410,041?

I was trying to prove that the dot after jump 3,210 on
[the walk to J](../../../verification/direct-walk/far40.json)
was a Gaussian prime. At each step I had to give the prime
factorization of one less than the number in question.

| Number | Subtract one and factor |
|---:|---|
| 731,037,238,970,990,261 | 2² × 5 × 3,631 × 10,066,610,286,023 |
| 10,066,610,286,023 | 2 × 43 × 23,789 × 4,920,493 |
| 4,920,493 | 2² × 3 × **410,041** |

My last line still needs work. Try the first, third and fourth rows of
the [experiment](index.html). Between them they give us the three
remaining factors, 73, 41 and 137. Now the proof can go ahead.

## Check it

Open `index.html` in a browser. It needs no network connection. With Node.js 20
or newer, run `node build.mjs --check` here. The page computes with remainders.
The test raises all twelve bases to all four powers as ordinary integers, then
takes the remainders. It compares the entries to
[the table checked in Lean](../../../formal/TileOp/TwelveBases.lean).
See `two_of_twelve` for the bases that still pass a strong test.

[The original proof](../../../formal/TileOp/Twelve.lean) gives the coordinates,
the factorisations and the certificate for the big prime. See
[the guide to the proofs](../../../formal/) for the command to check both files.
