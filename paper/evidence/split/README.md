# Can you do it in two?

[Open the experiment](index.html) in a browser. One self-contained
file. If you are on GitHub, download the file first.

![The four primes and all 41 possible intermediate squares](../../figures/split.svg)

I am at U. I would like to get to V. Six to the left. Two down.
The square of the distance is 40 and I am allowed 36.

All right. I can see 41 perfectly good places to land on the way.
We have even picked one for you. Go four squares to the left.

Try a different square. Then give yourself as many jumps as you
like. How much more of the plane are you going to have to check?

## Where did the picture come from?

We followed a walk from a prime on the imaginary axis. The last
two lines of [the file](../../../formal/island/shore/exit.txt)
are U and V. If you want to know how the impala got to U, read
[the account of the search](../../../formal/island/shore/).

[The small proof](../../../formal/island/shore/Pebble.lean)
takes it from here. The picture and the experiment read its table
of divisors. To check the arithmetic again, [data.mjs](data.mjs)
uses trial division on the five prime norms and tests every proposed
factor directly. With Node 18 or later, from the repository root

```sh
node paper/evidence/split/build.mjs --check
```

The build visits each of the four disks separately. It also starts
again at U and tests all the squares within six units of both U
and V. The page works without Node once built.
