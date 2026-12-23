# A periodic sieve and the 100-prime component

Take jumps of length at most $\sqrt 2$. Cross out every lattice point whose squared distance from zero has a factor in common with 390. The pattern repeats every 390 units along either axis. [Vardi, §§6–7](https://empslocal.ex.ac.uk/people/staff/mrwatkin/zeta/vardi2.pdf#page=11) gives the first number. The [working report on problem 952, §3](https://erdosproblemaday.com/report/952) gives the second.

Run `python3 -B check.py` from this directory. The calculation uses integer arithmetic and needs no files from either reference.

## How far can we get on the squared paper?

If we land on a copy of our starting point in another square, we can repeat the very same jumps as often as we like. Try this with a period of two and a first jump from $(1,0)$ to $(2,1)$.

The program keeps the actual coordinates of the first visit to each residue pair. On coming back to the same residue it checks both coordinates. If either changes we have found such a walk. With period 390 every visit agrees. We find 36,864 surviving positions and 7,236 groups up to translation by the period. The largest has 71 points.

## Which primes did we cross out?

The ordinary prime factors of 390 are 2, 3, 5 and 13. A Gaussian prime whose norm has one of these factors must have norm 2, 9, 5 or 13, respectively. The 24 such primes include $1+i$, from which we start the second search.

Allow every Gaussian prime and follow every jump from each newly reached prime. We stop after 100 primes, including all 24. Any other component avoids the 24 and so lies entirely within one of the groups of at most 71 points. That settles the maximum for this jump limit. The general theorem in §2.2 concerns every fixed finite jump limit.

## What if we allow a jump of two?

We get 720 primes in the full plane. In the closed octant we see 92, including three on the axis and one on the diagonal. Each of those four stands for four primes in the plane. Every other one stands for eight. Thus $4\cdot4+88\cdot8=720$.

Fold the neighbours of all 720 primes into the same octant. Outside the 92 we find 363 possible landing sites. None is prime in the Gaussian integers. This independently checks the count in §2.3. See the [companion diagram](../../figures/certificates.svg).
