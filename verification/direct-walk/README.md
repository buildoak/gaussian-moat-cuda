# Can the impala actually get there?

I have a rather suspicious answer from the [other computation](../direct-annulus/).

Take $K=36$. Start anywhere in the inner collar at radius 72,739,560. The farthest point I can get to in the larger graph is $(2\,533\,144,72\,728\,205)$. Fine. Except that in that computation I allowed the impala to land on some composites.

So let us put the impala on that very point and make it walk back. This time, primes only.

It worked. Here are [all 24,197 points](lower.json), in the usual order from the inner collar outwards. Of the 24,196 jumps, **7,823 take the impala closer to zero**. I like this number. One tempting optimization, “let the impala jump only outwards”, would have thrown this particular walk away 7,823 times.

## Check it

Run these commands in this directory with Python 3.10 or newer. The checker uses only the standard library.

```sh
python3 verify.py
python3 test_verify.py -v
```

The first command checks every point, every jump and both collars. It checks for repeated points. Finally it moves the outer radius out by one and requires **the same walk** to fail the outer-collar test.

| Walk | $K$ | Inner radius | Last integer outer radius for this tip | Points | Jumps towards zero |
|---|---:|---:|---:|---:|---:|
| [Calibration](calibration.json) | 36 | 80,000,000 | 80,015,787 | 9,093 | 2,502 |
| [Lower shell](lower.json) | 36 | 72,739,560 | 72,772,312 | 24,197 | 7,823 |
| [To T](k40.json) | 40 | 855,000,001 | 855,184,848 | 162,856 | 58,061 |
| [To J](far40.json) | 40 | 855,000,001 | 855,208,013 | 184,313 | 67,136 |

For the two $K=36$ rows we also check that the last prime attains the maximum reported by the full sweeps out to [80,015,790](../direct-annulus/evidence/high.json) and [72,772,328](../direct-annulus/evidence/lower.json). The [earlier calibration walk](../../paper/evidence/witnesses/k36-r80000000-w15782.json) is still there, with its original outer radius of 80,015,782. The [separate GPU probe](../../paper/evidence/supplement/) at width 15,787 used 10,333 points. Compare that with the 9,093 above.

For $K=40$ you can check the positive result on its own.

```sh
python3 verify.py --case k40
```

It establishes a crossing at width **184,847**. Can you cross at 184,848? The last line of the table ought to give you an idea of where to look.

Can I send the six-unit impala along this walk? It gets stuck on the **seventh jump**. From $(599\,521\,906,609\,588\,829)$ to $(599\,521\,908,609\,588\,835)$ it has to go two units to the right and six units up. That costs $2^2+6^2=40$. Count the jumps that use all 40 and you get 38,672.

## Why one more unit matters

At $K=36$ the outer collar is six units wide. If the largest norm on our walk is $M$, the largest integer outer radius it can reach is

$$
T=\lfloor\sqrt M\rfloor+6.
$$

Take the lower shell. Its last point has norm $M=5\,295\,808\,621\,046\,761$. For the two adjacent widths we get

| Width | Norm required to reach the outer collar |
|---:|---:|
| 32,752 | $72\,772\,306^2$ |
| 32,753 | $72\,772\,307^2=M+45\,055\,488$ |

Could another walk get farther? That is exactly where the larger graph earns its keep. Every prime walk in either nested shell is also a walk in the full sweep, starting in the same inner collar. The sweep reports that **no** such component gets beyond $M$, even with the extra landing sites. The coordinates here attain $M$ using genuine primes. Together these give the cut at widths 32,752 and 32,753. The same argument gives 15,787 and 15,788 for calibration.

Checking the coordinates alone establishes the positive half. The other half depends on the [full sweep](../direct-annulus/#repeat-a-full-sweep), whose reported bound is read here. Whether the impala can get from zero to the starting collar is a separate question.

## How do I remove 146,177 jumps?

At $K=40$ I had a walk of 309,033 points. Here is a very reasonable thing to do. Take point 1 and see how far down the list I can jump. Then do the same at point 2. And so on.

This saves exactly zero jumps.

Why? I found the walk by starting at the far end and remembering the first jump that got me to each new point. Imagine that on the resulting chain I can jump straight from point 100 to point 107. When I was going backwards, I would have found 100 from 107 already. How could 101 be its first link?

So I need **new primes**.

I draw a grid of squares of side 8,192. The point `(a, b)` belongs to square `(a // 8192, b // 8192)`. I keep every square touched by the first walk and all eight neighbours of each such square. That gives me 162 squares.

Inside them I start again from the very same prime, $(599\,595\,644,609\,775\,515)$. This time I visit the points one jump away, then two jumps away, then three. I stop when I reach the inner collar.

The [second walk](k40.json) has 162,856 points. It happens to start on the very same prime as the first one, $(599\,521\,883,609\,588\,812)$. How many of the original 309,033 points survived? **56,573.**

Take the stretch from $(599\,554\,808,609\,677\,187)$ to $(599\,569\,178,609\,681\,245)$. I used to take 21,975 jumps. Now I take 7,052.

There are two shortcuts in the computation itself.

1. While looking for a route, I let a cheap test discard obvious composites. A site that survives trial division and a strong base-two test can still be composite. Before I write the answer I check every point on the final walk with the full primality test. If any point fails I repeat both searches with the full test everywhere.
2. I look for the shorter walk in those 162 squares. This is why I can afford the breadth-first search. A better walk could leave the squares.

All of this fuss is about getting a shorter list of coordinates to check. To verify that the impala can get across, you can ignore how I found the list.

The last prime has norm $M=731\,341\,114\,997\,289\,961$. Add one jump to its distance from zero and you get

$$
\sqrt M+\sqrt{40}=855\,184\,848.9154948149\ldots
$$

At outer radius 855,184,849 the least integer norm in the collar exceeds $M$ by 144,535,107. That explains why this particular walk stops working.

## Find the walks again

On Linux or macOS with a C++17 compiler supporting unsigned 128-bit integers, try

```sh
python3 verify.py --replay
python3 test_search.py
```

The first command builds [reverse36.cpp](reverse36.cpp) in a temporary directory, runs the searches on one CPU thread and compares the JSON byte for byte. The same program handles both jump lengths. To try just one walk, add `--case lower`, `--case calibration` or `--case k40`. Allow several minutes for $K=40$.

The second command checks the arithmetic and compares the search with a very simple small graph. I try every pair of primes. It also deliberately breaks the cheap test by letting every point through and checks that the program catches the mistake.

You can also start with four integers and run the search yourself.

```sh
c++ -O3 -std=c++17 reverse36.cpp -o /tmp/reverse36
/tmp/reverse36 72739560 72772328 2533144 72728205 > /tmp/lower.json
cmp /tmp/lower.json lower.json
/tmp/reverse36 --k-sq 40 --corridor 8192 \
  855000001 855262145 599595644 609775515 > /tmp/k40.json
cmp /tmp/k40.json k40.json
/tmp/reverse36 --k-sq 40 --corridor 8192 \
  855000001 855262145 98423873 849525442 2048 > /tmp/far40.json
cmp /tmp/far40.json far40.json
```

The first four numbers are the two radii of the search region and the coordinates of the proposed tip. The optional fifth number sets the memory budget in MiB. The program reads no path or edge list. It works backwards, staying at norms at most $M$. For $K=40$ the search region extends out to 855,262,145. The two walks certify the smaller outer radii in the table.

To recover the longer walk, replace `--corridor 8192` with `--greedy`. The greedy search tries the waiting point closest to zero first. The corridor search uses that order on its first pass and breadth-first order on its second. With neither option the program runs one breadth-first search over the whole allowed region.

<details>
<summary>Check the 56,573 common points and the 21,975-jump detour</summary>

This takes another search. The longer walk is about 11 MB.

```sh
/tmp/reverse36 --k-sq 40 --greedy \
  855000001 855262145 599595644 609775515 > /tmp/long.json
python3 verify.py --candidate /tmp/long.json --tip 599595644 609775515
python3 - <<'PY'
import json
from pathlib import Path

def points(file):
    rows = json.loads(Path(file).read_bytes())["path"]
    return [(p["a"], p["b"]) for p in rows]

long = points("/tmp/long.json")
short = points("k40.json")
print(len(set(long) & set(short)))  # 56573
for walk in long, short:
    i = walk.index((599554808, 609677187))
    j = walk.index((599569178, 609681245))
    print(j-i)  # 21975, then 7052
PY
```

</details>

## The extra unit at $K=40$

How do I lose an entire unit? I take the integer parts of two numbers a little too early. Here is a small example you can run.

```sh
/tmp/reverse36 --k-sq 40 --greedy 855000001 855262145 400000252 755662277 > /tmp/walk40.json
python3 verify.py --candidate /tmp/walk40.json --tip 400000252 755662277 --replay
```

This point comes from just 256 columns of the larger graph. Its norm is $731\,025\,678\,480\,888\,233$. How far does the impala reach?

$$
\begin{aligned}
\sqrt M &=855\,000\,396.772357\ldots \\
\sqrt{40} &=6.324555\ldots \\
\sqrt M + \sqrt{40} &=855\,000\,403.096912\ldots
\end{aligned}
$$

Take the integer parts first and you get 855,000,402. **At 855,000,403 the tip is still in the outer collar.** The search tests the extra unit by squaring. The checker gets the same answer by taking integer square roots in a different order,

$$
T=\operatorname{isqrt}\bigl(M+K+\operatorname{isqrt}(4MK)\bigr).
$$

Now remove `--greedy` and try the search again. The two walks even start on the same prime, $(400\,000\,098,755\,661\,917)$.

| Which point do I try next? | Points expanded | Points in the walk | Inward jumps |
|---|---:|---:|---:|
| Closest to zero among those waiting | 251 | 124 | 13 |
| Fewest jumps from the tip | 3,210 | 116 | 10 |

It took me fewer attempts to find a longer walk. The greedy option changes **which point I try next**. I still let the impala jump in every direction.

To reproduce the tip itself, run the [other program](../direct-annulus/) on those 256 columns, then bind the walk to its output.

```sh
(cd ../direct-annulus && sh build.sh 40)
../direct-annulus/direct40 --inner 855000001 --outer 855262145 \
  --x-begin 400000000 --x-end 400000256 --slab 64 > /tmp/slice40.json
python3 verify.py --candidate /tmp/walk40.json --slice /tmp/slice40.json
```

The coordinates establish a crossing. The search can leave those 256 columns. Could an impala starting in a completely different part of the octant go farther? The slice gives us no upper bound for the whole ring.

## Can you guess one of my jumps?

I'll tell you the last prime in my walk. Its coordinates are $(599595644,609775515)$. Call it $T$.

Give me any starting prime in the first $\sqrt{40}$ units of an annulus starting at radius 855,000,001. I'll take as many detours as I like. If I manage to get to $T$, is there a particular jump you can be sure I made?

[Try to find it here.](../../paper/evidence/supplement/exercises/exit.html) The whole argument fits in [274 lines of data](exit.csv). Count how many ways there are of entering the group containing $T$.

Now take that jump away. I am still going to cross the ring.

![The paths split at F and again at G. Each can cross at width 184847.](../../paper/evidence/supplement/figures/last-metre.svg)

Keep the first 162,835 jumps of [the original walk](k40.json). That gets us to $F$. The drawing shows each remaining prime on the way to $T$, $U$ or $V$. Use the [extra coordinates](last-metre.json) to follow the other branch through $G$. Each pair in that file is an offset from $T$.

| Destination | Offset | Jumps after F | Jumps towards zero in the full walk | Last integer width this walk crosses |
|---|---|---:|---:|---:|
| T | (0, 0) | 20 | 58,061 | 184,847 |
| U | (41, −41) | 35 | 58,068 | 184,847 |
| V | (56, −56) | 29 | 58,065 | 184,847 |
| D | (48, −50) | 31 | 58,066 | 184,845 |

Where did the fourth row come from? Stop one jump short of $V$. From there you can visit $(46,-58)$, $(48,-52)$ and $(48,-50)$, all relative to $T$. The last point, $D$, gets us tantalisingly close to width 184,846.

```sh
python3 -B last_metre.py --search
```

This finds the three branches again by breadth-first search inside a small box. It joins each to the common beginning and checks the resulting prime-by-prime walks. They have no repeated vertices. The walks to $U,V,D$ never even visit $P$. Each fails at the next integer width. To keep the four complete files for another program, give a new directory with `--out DIR`. To run the independent C++ checker too, add `--span-checker /path/to/span_cert_check`.

[Move the outer circle a fraction of a unit.](../../paper/evidence/supplement/exercises/finish.html) The first three walks stop working at three distinct widths. The fourth row answers another question. How far could we get if we allowed ourselves to jump on all three primes but insisted on finishing somewhere else? This walk gives a lower bound. [Finding an upper bound](../../paper/evidence/supplement/sweeps/one-jump.json) takes more work.

## Suppose I let you finish anywhere

There is a catch in the question about the fourth row. I have asked you to finish near $T$. To be precise, after folding I want the first coordinate of the last prime to be at least 595,312,262. The rest of the walk can go wherever it pleases in the ring.

Now go to a completely different part of the ring. [Walk to J](far40.json) at $(98\,423\,873,849\,525\,442)$. Seven hundred and thirty-one quadrillion is rather a lot to write down every time, so on the right we just show you the last few primes relative to J.

![The 64 local maxima. Near J we have a choice of three endings.](../../paper/evidence/supplement/figures/ends.svg)

Stop three jumps before J. You are at $(2,-14)$ in the picture. Go right five and up three, then right four and up four. Where would you like to go next?

| Destination | Offset from J | Jumps after the fork | Inwards in the whole walk | Last integer width |
|---|---|---:|---:|---:|
| J | (0, 0) | 3 | 67,136 | 208,012 |
| L | (14, −2) | 3 | 67,136 | 208,012 |
| H | (20, −4) | 4 | 67,137 | 208,010 |

The route to J goes left at the fork. The other two begin with the pair of jumps we just made.

~~~sh
python3 -B verify.py --case far40 --match-k40-sweep
python3 -B three_jumps.py --match-sweep
~~~

For three files containing every coordinate, give `three_jumps.py` a new directory with `--out DIR`. These are witnesses. The [modified computation](../../paper/evidence/supplement/sweeps/except-two.json) asks whether any fourth destination, after folding, could get us across at width 208,011. Give the impala every landing in the larger graph and ask it to finish anywhere except J or L. The highest it can get is H, subject to the large scans.

There is a rather good objection to this. I can show you [a prime only eight units away from J in the archived example](../../paper/evidence/supplement/README.md#historical-checks) that gets into the outer collar and lies farther out than H. Try getting to it.

## How can the answer change if we get no new jumps?

[Try the second experiment.](../../paper/evidence/supplement/exercises/finish.html) Fix the outer radius at 855,184,849. Move the inner radius in by one unit, to 855,000,000. The first prime in the file is still in the inner collar even at $K=40$. Increase $K$ through 49. All 68 jump vectors stay the same. The end of the original walk first comes within reach of the circle at 42. At 48 we can finish at $U$ and avoid $P$ altogether.

`python3 -B moving_collar.py --match-sweep` checks both collars and all four routes, and repeats the calculation with an inner radius one unit smaller still. The comparisons use integer square roots. With the large scans, the answers above cover every finish in the last piece.

Now move the outer circle to 855,208,014. Leave the inner one at 855,000,000. You may finish **anywhere**. From 40 to 47 you can't cross. At 48 and 49 you can finish at J. The same proof works with the bound on the entire octant.

Why move the inner circle? We want to use the original upper bound at $K=40$. If a new walk starts above the old inner circle, its start lies at most $7-1=6$ beyond it. If it comes from below, the jump by which it enters the original ring still has length at most $\sqrt{40}$. Either way the old inner collar covers the beginning of the part of the walk we need to consider.

## On which jump can you tell I gave the impala a lift?

Give it six units. I am going to set it down at
$(12\,421\,548,65\,438\,905)$ and let you see its distance from zero
after every jump. [Tinsman's endpoint](https://doi.org/10.20944/preprints202612.0779.v1)
is about 66,869,527.457 units from zero.

For the first 280,807 jumps we stay within that distance. Let it make the next one.

![Distance to the outer circle on the last four primes](../../paper/evidence/supplement/figures/guest.svg)

```sh
python3 -B guest.py --match
python3 -B guest.py --replay
```

The first command reads [the walk](guest36.json.gz), checks its primes,
both collars, every jump and the extra five units of width. It compares
the result with the [short sweep](../../paper/evidence/supplement/sweeps/tip36.json). Omit
`--match` if all you want is the walk. The other command repeats the
search from the far end. It needs a C++17 compiler and about 2 GiB.

There is a small puzzle in the drawing. The jump from $B$ to $C$ costs
34. Put the inner circle at 66,869,521 and the outer one at 66,869,534.
Why does it take **36** to cross in that particular jump?
See the archived [Guest.lean](../../paper/evidence/supplement/README.md#historical-checks). You can throw away
the other 280,808 jumps to answer this one.

## What gets checked

* `--candidate FILE` checks one K=40 walk against either `--tip X Y` or `--slice FILE`. Add `--sha256 HASH` to require specific bytes. This mode never reports a full sweep.
* `--case k40` and `--case far40` check the [recorded bytes](SHA256SUMS), all the coordinates, the jump count, the two endpoints and both collars. They need no sweep record. The former matches the last piece. The latter matches the full octant.
* The optional `--match-k40-sweep` comparison requires a matching full record and merge manifest in [direct-annulus/evidence](../direct-annulus/evidence/). It fails if they are missing or if the reported maximum differs. It checks their hashes, the ordered intervals, the tip, its norm and the first clear radius. The [sweep verifier](../direct-annulus/verify.py) checks the execution records. Even a match leaves the upper bound conditional on the correctness of the full sweep.
* The prime of norm two lies below these annuli. All remaining primes have odd coordinate sum. This leaves 60 jumps to try at $K=36$ and 68 at $K=40$.
* An off-axis site requires the norm to be prime. On the axis, the coordinate must be a prime congruent to 3 modulo 4.
* Each 128 by 128 square visited by the search needs 1,024 bytes of site data. One bit per odd-sum site records whether we have tried it. We keep the chain of jumps for each point waiting to be tried. If no such chain uses a link anymore, we reuse its storage.

The search uses a conservative memory budget of 768 MiB by default. Set `--memory-mib` on the verifier or append the number after the four positional arguments of the search. To bound a trial, add `--max-expanded 2000000`. The standalone search also limits output to one million points by default. Change that with `--max-points N`. A search that exhausts its budget exits with code 3. Code 2 means the component ran out within the supplied norm cap. Neither result rules out a crossing elsewhere.

The C++ search uses seven Miller–Rabin bases with Montgomery multiplication. The Python checker uses the first twelve prime bases and Python's modular exponentiation, all within the 64-bit range. For the repository's separate C++ check, pass `--span-checker /path/to/span_cert_check` to `verify.py`. [WalkArithmetic.lean](../../formal/TileOp/WalkArithmetic.lean) proves why the integer tests agree. The [Lean path checker](../../formal/paths/) explains how to check primality by recursive Lucas certificates.

## Inwards

Fix the **outer** circle this time. Its radius is 66,869,534. I want to know how close to zero the impala can start and still get to the last six units. I found [this walk](inlet36.json.gz). It has 860,104 distinct primes.

Try the first jump.

~~~text
(39,436,262, 53,289,077)  →  (39,436,265, 53,289,076)
~~~

With the inner circle at 66,294,372 I can start on the left. With the inner circle at 66,294,373 I can start on either. Put it at 66,294,371 and neither will do. How do we know somebody else cannot get there from a better starting point? There are [two rather different checks in the archive](../../paper/evidence/supplement/README.md#historical-checks).

~~~sh
python3 -B inlet.py --match
python3 -B test_inlet.py
~~~

The first command decompresses the file and tests every landing, every jump and both marks. It checks that the first prime has the least norm on the walk. Hence the whole route also fits in the second annulus. It then requires rejection of the first prime on moving the inner radius down by one. For a second checker add `--span-checker /path/to/span_cert_check`. With `--replay` it compiles [the search](reverse36.cpp) and reproduces the uncompressed file byte for byte. This uses more memory and time than just reading the walk.

With `--match` it compares the first prime to the minimum reported by [the completed join](../../paper/evidence/supplement/sweeps/wide36.ends.json). The ordinary check only needs the [two recorded coordinates](../../paper/evidence/supplement/sweeps/below.json) from the other computation. Matching either file does not verify how that computation found its bound.
