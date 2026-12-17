# How much can I forget after the first column?

Take the experiment starting at 80,000,000. Give the impala a jump of six and the annulus a width of 15,782. There are 221,015 columns of tiles. Let us do just the first one.

What can I tell the next column? There are 1,175 entries on my right, referring to 847 groups in the 63 tiles. Having joined the tiles from bottom to top I can tell you that those entries belong to 714 different components. Two have touched the inner collar. Two others have touched the outer collar. I have to keep the other **710** too. You might yet find a use for a connection between two of their ports.

Now move the outside circle out by eight. The first column and its margin have gained 84 primes. What changes in my answer to you?

| Count | Width 15,782 | Width 15,790 |
|---|---:|---:|
| Distinct primes in the union of the first column’s halos | 144,964 | 145,048 |
| Components of this prime graph | 5,613 | 5,611 |
| Primes in its right strip | 7,333 | 7,337 |
| Components in the strip taken as one piece | 1,068 | 1,068 |
| Right ports when the 63 tiles work separately | 1,175 | 1,175 |
| Classes after putting the answers together | 714 | 714 |

The two lists agree **entry for entry**, including the marks. The same is true of the seven widths in between.

Where did the four extra primes go? Look at the very last port, number 11 on the right of tile $(0,312561)$. Its first prime is $(255,80015738)$. In the narrow annulus the port has 28 primes. One of them is $P=(254,80015781)$. In the wider one you can make two more excursions.

$$
\begin{aligned}
P &\to (251,80015784) \to (250,80015789),\\
P &\to (258,80015785) \to (256,80015789).
\end{aligned}
$$

The squared jump lengths are 18 and 26, then 32 and 20. The port now has 32 primes. The outer collar has moved past $P$, but all four new primes are in it. The last entry still says “component 713, outer collar”.

The two *whole* annuli give different answers under the paper’s execution assumptions. Changing the geometry changed which primes we meant by a port. To resume a calculation we need to agree on the geometry as well as the list.

## Try it

Run these commands from the repository root with Python 3.9 or later and a C++17 compiler supporting unsigned 128-bit arithmetic.

```sh
mkdir -p build/frontier
c++ -std=c++17 -O2 paper/evidence/frontier/column.cpp -o build/frontier/column
build/frontier/column > build/frontier/first.csv
python3 -B paper/evidence/frontier/check.py --direct build/frontier/first.csv
```

* [column.cpp](column.cpp) generates the primes directly. In this first column $0\le x\le262$. Even at $x=262$, an ordinate of 79,999,999 is too low. We can search the whole rectangle from $y=80000000$ to the outer radius and clip it to the annulus. The axis test uses trial division. For off-axis points the first twelve prime bases suffice by [Sorenson and Webster, Theorem 1.1](https://arxiv.org/pdf/1509.00864#page=2). Breadth-first searches give the components in the whole rectangle after clipping, in its right strip $250\le x\le262$, and in each tile's share of the strip.
* [check.py](check.py) starts with the saved reports. All 63 tiles on the axis fit in the sample. After matching the vertical contacts the script searches the graph of tile groups. In both programs we read right ports from bottom to top and number components from one in order of first appearance. Each CSV row gives the width, grid row, one-based port, component and mask. Bit zero means inner and bit one means outer. The script compares all $9\times1\,175$ entries byte for byte.

With just Python, run `python3 -B paper/evidence/frontier/check.py` to replay the reports and count the tower heights. The four controls in [the counting experiment](../source32/) have complete sets of 4, 9, 37 and 451 tiles. That lets us check every frontier. The maximum numbers of live classes are 1, 1, 4 and 30.

At the far end of the first calibration scan the largest possible integer $x$ is 56,579,702. The last right face is already at 56,579,840. Its entire strip is empty. The saved final census therefore tells us there are **zero** live components. We can still give you the [10,332 primes of a crossing](../witnesses/k36-r80000000-w15782.json).

The program checks this explanation of the empty final frontier in each of the 37 December records from the [release](../release/) and [counting](../source32/) measurements. In 17 of them a crossing had already been found. The records give the final count. Finding the peak in a large run would require more than the surviving samples.
