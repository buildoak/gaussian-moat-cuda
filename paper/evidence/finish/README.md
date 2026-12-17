# How far can I move the finish?

I can tell you exactly which jump I have to make if I want to finish at $T$. Say I am not allowed to make it. Am I stranded?

[Save this page](index.html) and open it locally. The page works offline. Start at **+0** with the jump forbidden. Now give the outer circle an extra half a unit. What changes when you give me the jump back?

![Three finishes from the same fork and their last possible extra width at K40.](../../figures/last-metre.svg)

At $F$ I have already made 162,835 jumps. Going on to $T$ would cost me another twenty. Going to $U$ takes 35, to $V$ only 29. The three points lie on the same straight line. They are all Gaussian primes and they are at slightly different distances from the origin. Let $T=(599595644,609775515)$. To get the coordinates of $U$ add $(41,-41)$, for $V$ add $(56,-56)$.

The slider runs from width 184,847 through 184,848, in thousandths. For a point of norm $n$ the finish is possible up to and including width

$$
\sqrt n+\sqrt{40}-855000001.
$$

Press the button for a point and the control stops **at** that value, even if the slider would step right over it. We display a few digits. The comparisons use integer bounds. Every threshold here lies strictly between two consecutive multiples of $10^{-12}$. The plotted circle uses floating point to position the ink.

The drawing shows three walks. We need [a separate calculation](../../../verification/direct-annulus/) to exclude other possible finishes.

## Give me a longer jump

Use the second button at the top. Here the circles have radii 855,000,000 and 855,184,849. The first prime is still a legal start. The last one on the original path is about 6.409060 units short of the outside circle. Go from 41 to 42. Which jumps have we changed?

All the primes in this ring have odd norm. The squared length of a jump between them is even and a sum of two squares. The admissible jumps stay exactly the same through $K=49$. The shaded strip grows.

For outer radius $R$, the first integer $K$ that covers the gap to a prime of norm $n$ is $R^2+n-\lfloor\sqrt{4R^2 n}\rfloor$. The three answers are 42, 48 and 51. New jumps become possible at 50, so the third number tells us only when $V$ enters the strip. The second experiment stops at 49.

## Check it

From this directory run

```sh
node build.mjs --check
cd ../../../verification/direct-walk
python3 -B last_metre.py --search
python3 -B moving_collar.py
```

The first command checks the recorded branch points, independently tests all 3,003 slider comparisons and brackets the three gaps in millionths. The second finds both detours again and verifies the full paths. It also takes a third detour at the point immediately before $V$. That gives a fourth finish, $D$, for a ring two units narrower. The third checks the new starting and finishing conditions, the jump sets and the routes. To rebuild the page run `node build.mjs` from this directory.
