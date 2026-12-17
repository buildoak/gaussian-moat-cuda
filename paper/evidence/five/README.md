# How much is a five worth?

Start at (1, 4). I give you four jumps, at most six units each. Get to (5, 26). Find two ways of doing it. Now find another.

Open [index.html](index.html) locally. You can play offline. If you would like to do it on paper, read the next two paragraphs and leave the picture till the end.

I pay you one for going right and three for going up. You need 70. Six up gives you 18. So does three to the right and five up. Write down all the jumps which pay at least 16. There are five, and you cannot afford to make any others.

If you are on a prime with these two coordinates positive and your balance is above seven, can it be a multiple of five? Try multiplying $x+3y$ by $x-3y$ and comparing the result with $x^2+y^2$.

![The three journeys and the two impossible last jumps](../../figures/five.svg)

The two red crosses are what you get if you try to make 18 four times in succession. In §6.15 this little obstruction costs us 329,186 jumps on the way to a prime sixty-six million units away.

Run `node build.mjs --check` here. It checks the menu of jumps, tries all five choices at each position on every possible history, compares the result to three known walks and checks the offline page against the source. [The drawing](../../figures/build-five.mjs) starts with the whole disk of displacements. [The Lean proof](../../../formal/TileOp/Five.lean) also rules out other walks anywhere in the plane.
