# What if I erase one square?

I have a [drawing](../../verification/island/island.cut) with 5,391,421,281
coloured lattice sites. I want to know whether an impala starting at
$(40589,66869520)$ can get out by jumping between Gaussian primes,
six units at a time or less.

Here is a way to break the drawing. Go to the imaginary axis and erase
the square at $66\,899\,419i$. Leave the square at $66\,899\,423i$ alone.
Both numbers on the axis are Gaussian primes. Four units apart. The
impala now has a legal jump across the boundary.

Do I know how to get the impala from my starting point to that particular
square? The checker never asks. I gave it a stronger job. **Rule out every
jump across the boundary**, including jumps from places my impala might
never visit.

## Run it

Use the complete Lean 4.22.0 toolchain, including `leanc`, and Python
3.9 or later. From the repository root run

```sh
python3 -B formal/island/verify.py
```

The script builds the imported modules and the [command-line program](Main.lean)
from source in a temporary directory. It uses the [library audit](../check.py)
for the theorem dependencies and compiles with one Lean worker. No GPU,
project build cache or Python packages are needed.

The controls include that one missing square. The script adds a trip to
the axis to the end of the packed walk, goes around the square and retraces
the trip. The trip cancels. The square changes colour. The resulting
walk is still closed and the starting prime is still inside. The
checker must reject it. The other controls test an extra byte, an open
walk, a single square around the starting prime and a square that misses it.

The last run uses the unchanged file. Its SHA-256 is
`57a96cb69818be2548144b3b4622de814bc79b08cc9ea4db8128d33bbb75d5e3`.
Look for these two lines followed by the elapsed time.

```text
columns=107865 intervals=829875 area=5391421281
TileOp.IslandCheck.check = true
```

To keep the executable, add `--save /tmp/island-check` to the same
command using a new destination path. Run the saved program with
any file in the [packed format](../../verification/island/#draw-it-yourself).
Exit 0 means the drawing passed. Exit 1 means it failed the check.
Exit 2 reports a format error or incorrect arguments.

## What Lean proves

[IslandCheck.lean](../TileOp/IslandCheck.lean) takes an array of columns,
each containing a list of half-open intervals. For each interval it asks
the same question thirteen times. If I change my horizontal coordinate
by $-6,-5,\ldots,6$, which starting heights could possibly let me leave
the drawing? It merges the resulting runs, keeping every height that
needs a test. When a starting site survives the arithmetic filter, the
checker tries all 112 possible jumps. Every landing site outside the
drawing in the folded octant must fail the filter.

A genuine Gaussian prime always survives. An occasional surviving
composite can spoil a drawing but cannot hide a jump. The
[outline argument](../TileOp/Island.lean) also explains why working in
one octant suffices to exclude a route in the full plane.

The kernel checks `IslandCheck.sound` for **every** array. Assuming
`check g = true`, it proves the boundary conditions for that drawing.
`separation` excludes a route from the origin. `finite` gives finiteness
of the starting prime's entire component. `detached` extends the exclusion
to every point of a checked walk starting there.

The run on this file supplies the Boolean result by computation.
The kernel does not evaluate the large input. The decoder, compiler
and machine are part of that measurement. Even a different decoder
would suffice for separation if it produced any drawing that passed.

## Could the kernel check the separation itself?

Yes. [Give it two drawings](shore/) and a reason for each square
on the larger one missing from the smaller. We get the separation
in §6.8 and both negative answers in §6.18. For a quick exercise
in the same spirit, [cut one jump in two](../../paper/evidence/split/).
