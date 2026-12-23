# Why a label can occur twice on one face

Here are two actual reports. The first square is the one in the full-size example, the other is immediately below it. There are 118 primes in the strip they share, in 22 groups. The two farmers independently number these groups in the same order.

Now let each farmer use the rest of the land. Several of the 22 groups turn out to be connected. Each farmer has only 16 different labels left on this side. It seems silly to write down the same number twice.

![Matching the two lists, first with all 22 positions and then with each label kept only on its first appearance. The fifth match is now wrong.](comparison.svg)

Download [index.html](index.html) and open it offline. Try removing the repeats. The two lists still have the same length. On the upper list, which port is now across from the fifth port of the lower list?

You have just joined groups 2 and 22 and lost a connection between groups 13 and 2. There is nothing special about the number 9. Where you wrote it down matters.

With Python 3.10 or later, from this directory run

```sh
python3 -B ../repeats.py
python3 -B build.py
```

The first program regenerates the geometry, checks the reports against the [captures](../HARDWARE.md) and tests every pair of primes in the strip. The second recreates the pictures and interactive page. The bad encoding in this exercise is deliberately applied to these two lists. It shows why simply keeping the first occurrence of each label fails.
