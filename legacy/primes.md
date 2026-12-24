# Where do we put all the primes?

[History](README.md) · March 2026

Give the impala a jump of √2. The Rust solver has a small test we can do by hand. It asks for the last prime it can get to, then tests the answer by squaring the distance. We can do the same search with a few lines of Python.

## Get to (11, 4)

Work in one eighth of the plane, with the larger coordinate first as in the old test. Order the two absolute coordinates of each landing this way and no jump gets longer. Away from the axis, test the sum of the squares. On the axis, test the coordinate itself and require remainder three on division by four.

```sh
python3 -B - <<'PY'
from math import isqrt
def prime(n):
    return n >= 2 and all(n % d for d in range(2, isqrt(n) + 1))
def norm(p):
    x, y = p
    return x*x + y*y
landings = {(x, y) for x in range(15) for y in range(x+1)
            if norm((x,y)) <= 200 and
            (prime(norm((x,y))) if y else x % 4 == 3 and prime(x))}
seen = {(1, 1)}
todo = list(seen)
while todo:
    a, b = todo.pop()
    for x, y in landings - seen:
        if (x-a)**2 + (y-b)**2 <= 2:
            seen.add((x,y))
            todo.append((x,y))
p = max(seen, key=norm)
print(p, norm(p))
PY
```

Expect `(11, 4) 137`. We stopped enumerating at norm 200. Does that leave an escape route? Even a jump directly outwards from radius √137 falls short of √200. Any first jump to a point we omitted would have to be longer than allowed.

The test at `d45612b` is in `solver/src/band.rs`, named `k2_2_detects_moat_with_expected_farthest_point`. This little search independently recovers its endpoint. It does not exercise Rust's bookkeeping.

## Work backwards to the generator

The [activity record](../reference/tileop-activity.json) has a Rust push on 8 March at `b233775`. See [the original solvers](rust.md) for the two modes at that date. The later Rust import at `d45612b` keeps the same endpoint test and adds the angular code.

* At `06c59c9`, `src/kernel.cu` assigns candidate norms of the form 4m + 1 to GPU threads on the Jetson Orin Nano. For a prime, `src/cornacchia.cuh` supplies coordinates. The axis case and the prime of norm two need separate treatment.
* At `1ed29f9`, `src/sieve_kernel.cu` sieves ranges of norms. At `4e8021b`, `src/gprf_writer.cuh` writes the binary prime file. An overflow in bucket offsets needed a repair at `beb00d4`. At `7812861` an output overflow became an explicit error. A truncated list can make a real route disappear.
* At `d45612b`, `solver/src/angular.rs` reads primes from the file or generates them, collects them in memory and divides the work into wedges. The combined program appears in the 15 March push at `1372703`.

The generator can run ahead. If the solver needs the whole list before it starts, where does the next batch go?

[Next · Send a stream of primes through wedges](wedges.md)
