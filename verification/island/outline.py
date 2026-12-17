# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Read the island outline. No compiler, graph code or plotting package needed."""

from argparse import ArgumentParser
from array import array
from bisect import bisect_right
from collections import defaultdict
from collections.abc import Iterator
from pathlib import Path

CUT = Path(__file__).resolve().with_name("island.cut")
Point = tuple[int, int]
Columns = dict[int, array]
MOVES = ((1, 0), (0, 1), (-1, 0), (0, -1))


def corners(path: Path = CUT) -> Iterator[Point]:
    """Yield integer corner coordinates. For plotting, subtract 0.5 from each."""
    header, data = path.read_bytes().split(b"\n", 1)
    tag, sx, sy, count = header.split()
    x, y, n = int(sx), int(sy), int(count)
    if tag != b"gaussian-cut-v1" or not 4 <= n <= 130_000_000:
        raise ValueError("invalid outline header")
    if header != f"gaussian-cut-v1 {x} {y} {n}".encode():
        raise ValueError("noncanonical outline header")
    if len(data) != (n + 3) // 4 or n % 4 and data[-1] >> (2 * (n % 4)):
        raise ValueError("incorrect outline length or nonzero padding")
    start = x, y
    yield start
    for i in range(n):
        step = (data[i // 4] >> (2 * (i % 4))) & 3
        dx, dy = MOVES[step]
        x += dx
        y += dy
        yield x, y
    if (x, y) != start:
        raise ValueError("open outline")


def decode(path: Path = CUT) -> Columns:
    """Return the sorted interval endpoints of each nonempty column."""
    route = corners(path)
    previous, _ = next(route)
    events = defaultdict(lambda: array("I"))
    for x, y in route:
        if previous != x:
            events[min(previous, x)].append(y)
        previous = x
    result = {}
    for x, ys in events.items():
        toggles = set()
        for y in ys:
            toggles.symmetric_difference_update((y,))
        if len(toggles) % 2:
            raise ValueError(f"unpaired endpoint in column {x}")
        if toggles:
            result[x] = array("I", sorted(toggles))
    return result


def intervals(columns: Columns) -> Iterator[tuple[int, int, int]]:
    """Yield x, first included y, first excluded y."""
    for x in sorted(columns):
        ys = columns[x]
        for i in range(0, len(ys), 2):
            yield x, ys[i], ys[i + 1]


def contains(columns: Columns, point: Point) -> bool:
    x, y = point
    return bool(bisect_right(columns.get(x, ()), y) % 2)


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--column", type=int, help="print only this column")
    args = parser.parse_args()
    for x, lo, hi in intervals(decode()):
        if args.column is None or x == args.column:
            print(x, lo, hi, sep="\t")
