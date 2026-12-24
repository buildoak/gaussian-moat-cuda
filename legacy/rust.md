# Where did six primes go?

[History](README.md) · 8 March 2026

Before the first CUDA commit in this history, the Rust project already had an archive of its own. One of the smallest pairs of test files in it disagrees about how many primes there are.

## Compare the two lists

The [8 March push](../reference/tileop-activity.json) identifies the old tree as `b233775`. Start at its `INVENTORY.md`. For the little experiment use `_archive/tui-gaussian-moat/validation/reference/`. Each row gives two coordinates and their squared distance from zero, called the norm.

```sh
rev=$(python3 legacy/resolve.py b233775) &&
python3 -B - "$rev" <<'PY'
import subprocess, sys
def read(prefix):
    path = "_archive/tui-gaussian-moat/validation/reference/" + prefix + "primes_norm_1000.csv"
    data = subprocess.check_output(["git", "show", sys.argv[1] + ":" + path])
    return {tuple(map(int, row.split(b","))) for row in data.splitlines()}
a, b = read(""), read("py_")
assert a <= b and all(x*x + y*y == n for x,y,n in b)
print(len(a), len(b), sorted((x, y) for x,y,n in b-a))
def fold(rows):
    return {(max(x,y), min(x,y)) for x,y,n in rows}
assert fold(a) == fold(b)
print(len(fold(a)), len(fold(b)))
PY
```

Expect 167 and 173. The extra points all have first coordinate zero. Their second coordinates are 3, 7, 11, 19, 23 and 31. Swap the coordinates and they are already in the shorter list. With one representative per pair we get **87 and 87**. We have reconciled the two files. Completeness would require a separate enumeration.

That distinction will matter when we try to count a whole component. A second sighting of a prime can be very useful for connecting two paths. It is a nuisance when we come to count it.

## Four programs in one tree

All paths in this chapter are relative to `b233775`.

| Place | Question and method | Where it leads |
|---|---|---|
| `_archive/tui-gaussian-moat/` | `src/compute/bfs_cpu.rs` floods a bitmap from the origin. Compare the segmented labels in `optimized/src/compute/hk_segmented.rs` with the rectangle bitmap in `optimized-v2/src/compute/shift_and_bfs.rs`. | A finite search can run out of map while a component is still growing. The old `validation/moat_verification_results.json` uses **jump lengths** in its `k` field. A row with `trapped=false` settles no question about an infinite walk. |
| `_archive/gaussian-moat-solver/src/` | `runner/lower_bound.rs` follows the component from 1+i. `runner/upper_bound.rs` also considers a virtual interior. Compare `connectivity/fullplane_band.rs` and `connectivity/octant_band.rs`. | The sieve can be tested separately. `bin/export_primes.rs` writes one space-separated triple per line. |
| `_archive/gaussian-moat-python/src/` | `hybrid_runner.py` takes that stream, passes primes to `band_processor.py` and reads component labels through `numba_kernels.py`. | Checking the stream format takes much less work than rerunning both solvers. |
| `src/` | `main.rs` picks `NormStream` through K = 20 and `Strip` above it in automatic mode. `runner.rs` feeds primes in norm order to the moving band. `strip_runner.rs` carries the left boundary and component sizes between blocks. | In this version only the norm-stream branch uses `start_distance`. A command mentioning that option alone does not tell us an upper-bound probe ran. |

Read the Python reader first. The next block runs that small archived parser with a bad triple between two good ones and no newline after the last entry.

```sh
rev=$(python3 legacy/resolve.py b233775) &&
reader=$(git show "$rev:_archive/gaussian-moat-python/src/stdin_reader.py") &&
printf '1 1 2\nbad data here\n2 1 5' |
python3 -B -c "$reader
print(list(primes_from_stdin(2)))"
```

Expect `[(1, 1, 2), (2, 1, 5)]`. The parser rejoins fragmented lines and silently skips the malformed triple. A clean-looking end of stream does not guarantee that every record arrived.

## Is a jump exactly at the limit allowed?

```sh
rev=$(python3 legacy/resolve.py b233775) &&
git show "$rev:SPEC.md" | grep 'STRICT inequality' &&
git show "$rev:src/band.rs" | grep 'if dist_sq <= self.k_squared'
```

The old design says `<`. The band actually uses `<=`. [Paper I](../paper/editions/01-problem.md) includes equality. As a quick test, (1, 1) to (2, 1) costs one squared unit. At K = 1 the two rules give different answers for that jump.

The March README reports a check at K = 20 and earlier work at 26. It explicitly leaves the six-unit reproduction unfinished. The upstream Gaussian integer sieve under the TUI's `vendor/` has its own attribution and licence.

[Next · Generate the primes on a GPU](primes.md)
