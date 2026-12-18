# Eight visits, seven primes

The impala is allowed to jump two units. I gave it the following
instructions.

~~~text
  visit   1        2        3        4        5        6        7        8
         19,44    19,46    20,47    21,46    20,47    20,49    20,51    20,53
~~~

It went to the same prime twice. Can I cross out the second visit to
that prime and hand it the new instructions?

![Visits 3 and 5 are on top of each other. Visit 4 is one unit up and one unit to the left.](visits/still.svg)

[Try crossing things out.](visits/index.html) Open the file locally.

Remove visit 5. We now have to go from 4 to 6. One unit in one direction
and three in the other. The square of the distance is 10. We can afford 4.

Remove 4 as well. The impala goes from 3 to 6, exactly two units.
We have the six primes from the opening example in the paper. One of the
seven different primes has disappeared altogether.

Now put everything back and cross out **3**. Can we go from 2 to 4?
Two units straight up. We get to keep all seven primes. And we have
just invented a jump that the impala never made on the original walk.

There are 64 ways of crossing out some, all or none of the six middle
visits. Four work. Keep everything, cross out 3, cross out 3 and 4,
or cross out 4 and 5. The last two give the same road.

## On a somewhat longer walk

Take the last jump of piece 005 and the first of piece 006 of John
Tinsman’s [√40 walk](https://doi.org/10.5281/zenodo.24600452).

~~~text
  (57980079,33120830) → (57980079,33120824) → (57980079,33120830)
~~~

The middle point is the end of one file and the beginning of the next.
We have already merged those two copies. We still go down six and up six.
I wanted to see what would happen if I took a pencil to the whole thing.

| What did I count? | How many? |
| --- | ---: |
| Positions listed in the 62 pieces | 550,562,884 |
| Positions after joining the 61 common ends | 550,562,823 |
| Different primes visited | 550,363,361 |
| Positions left after erasing loops | 550,111,852 |

The second line is the value of `n_points_distinct` in `pieces.json`.
For the third I compared the coordinates. Exactly 199,462 primes occur
twice. None occurs three times. Every piece on its own is simple. Each
repeat is across two consecutive pieces. The five other walks in the
deposit, from $K=20$ through $K=36$, have no repeated points.

For the last line I started at the beginning. At each prime I put my
finger on the **last** occurrence of that prime and followed the next
jump from there. The last occurrence can be the one I am looking at.
If there is no next jump, I am done.

This took out [20 loops](visits-40.cuts.csv), 450,971 jumps in all.
The first prime is still $(1,1)$. The last is still $(825296609,125815370)$.
Either walk is good evidence of reachability. I have no idea how many
jumps the shortest one takes.

## Where would you put the pencil?

Here are two places to start looking. All indices in the files and in
the tables below start at zero.

| Piece | First index | Last index | Coordinates at the two ends |
| --- | ---: | ---: | --- |
| 059 | 2,048,225 | 2,059,120 | (823371994,125254765) to (823357977,125266900) |
| 060 | 225,759 | 236,654 | (823371994,125254765) to (823357977,125266900) |

**All 10,896 points agree, in order.** The second copy starts
450,835 jumps after the first. Pick any point in the first stretch and
continue immediately after its counterpart in the second.

How many different walks do these 10,896 choices give?

One. Write the original list as `A B C B D`. Put the pencil anywhere
in the first `B`. Keep that much of it and get the rest of it from the
other copy. You always end up with `A B D`, and you always save
10,896 + 439,939 = 450,835 jumps.

The [Lean proof](../../formal/paths/Revisit.lean) checks all 64 choices
and the six-prime crossing. It proves the rule for erasing
loops on any checked walk, and the argument about two copies of a list.
The lengths of the two stretches and their equality in the deposit
come from the calculation below. [Run the proof](../../formal/paths/README.md#did-we-visit-10333-different-primes).

## Count them

First [check the original paths](README.md). Keep the same `DATA`
directory. Use a fresh output directory on each run.

~~~sh
work=$(mktemp -d)
c++ -std=c++17 -O3 visits.cpp -o "$work/visits"
python3 -B test_visits.py "$work/visits"
python3 -B visits.py "$DATA" "$work/visits" "$work/output" --match
cmp visits-40.cuts.csv "$work/output/visits-40.cuts.csv"
~~~

The [reader](visits.py) checks the hashes of the deposited files again.
It uses the same decoder as the [primality check](README.md). This
second pass counts visits. It does no primality testing. Allow about
600 MB of memory for the counter and 400 MB of temporary storage.

I kept one byte per jump and a pair of coordinates every 512 positions.
Divide the plane into squares of side 4,096. A block of 512 positions can
span at most $511 \cdot 6 = 3066$ units along either axis. Thus its
bounding box meets at most four squares. List the block under each of
them. Now take one square, read only its blocks and keep only the
positions in that square.

The square tells us the high bits of both coordinates. Sort by the
remaining 12 bits of each, then by position in the walk. Two visits to
the same prime have to meet here, however far apart they were. The
busiest square had 6,170 visits.

[visits.cpp](visits.cpp) writes every return to `visits-40.csv`.
Each row gives the first and last index on the joined walk, the point,
the two locations in the deposit and a `cut` flag. A selected row
$(i,j)$ keeps position $i$ and removes positions $i+1$ through $j$.
The program checks both ends of each cut, the new adjacency and the
absence of any surviving repeats.

The [short table](visits-40.cuts.csv) lists only the selected rows.
`common_positions` counts consecutive pairs $(i+t,j+t)$ starting at
that row. `--match` compares the regenerated [counts and hashes](visits.json)
with the ones here.

The √40 coordinates are from John Tinsman,
[Gaussian Prime Moat Certificates, K20–K40](https://doi.org/10.5281/zenodo.24600452),
27 November 2026, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The counts of revisits, cut table and shorter route are derived here.
