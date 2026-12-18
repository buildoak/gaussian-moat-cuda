"""Which two primes did I ask the impala to keep?

At S a single extra landing makes 121 jumps' difference. Go back a
little farther and the difference is one jump. All lengths in this
experiment are minima over the plane, between fixed endpoints.
"""
from __future__ import annotations

from argparse import ArgumentParser
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path

from bypass import S, X, A, B, neighbours, admissible, ball, marked, delta, square
from verify import require, unpack

HERE = Path(__file__).resolve().parent
U = (10_618_072, 18_503_035)
V = (10_618_178, 18_503_403)
I = 6_147_924
J = 6_148_038
FAILURE = 6_147_977
TURN = (10_618_094, 18_503_271)
ONLY = (U, (10_618_076, 18_503_039), (10_618_076, 18_503_045),
        (10_618_177, 18_503_398), V)
RECORD = HERE/"change.json"
# The two rejected stretches. These are NOT legal walks. They allow the
# reader to make the exact comparison without repeating the long search.
FIRST = bytes.fromhex("6672")
SECOND = bytes.fromhex(
    "8c5a668c64664c8094987e868c806430065a8a8a767aa26c98987c727e808c7c"
    "94946498668a7232242e305a663e22808a648c24642472666464728070889670"
    "7e805a5832668c8a807e4a663e58728032983e2e3e3e4c226680a24c222e3230"
    "3298723024304c7e663e22323058667266")
REJECTED = "92033d15a74ee7e463b9b4984846a9467abd25a09b09ce491254a2f9c21315a1"
CORRECTED = "d91c61817577b92f5112f6f5e1a6f9a408f98bc60bdc51de33dc2a35be9a7936"


def extra(p):
    return neighbours(p) + ((X,) if p in (S, A, B) else ())


def displacement(steps):
    counts = Counter(steps)
    return tuple(sum(n * (divmod(c, 13)[j] - 6) for c, n in counts.items())
                 for j in (0, 1))


def decode(start, data, exception=None):
    seq = [start]
    for c in data:
        dx, dy = divmod(c, 13)
        a, b = seq[-1]
        p = a+dx-6, b+dy-6
        require(0 < square(delta(p, seq[-1])) <= 36, "overlong jump")
        require(admissible(p) or p == exception, "bad dot")
        seq.append(p)
    return seq


def comparison(data):
    """Bind both digests. verify.py checks the rest of the landings."""
    require(len(data) == 29_341_098 and sha256(data).hexdigest() == CORRECTED, "wrong walk")
    h = sha256()
    for piece in (data[:177], FIRST, data[179:I], SECOND, data[J:]):
        h.update(piece)
    require(h.hexdigest() == REJECTED, "wrong proposal")
    require(displacement(data[:177]) == (408, 813), "first takeoff")
    first = (409, 814)
    bad = (410, 819)
    require(not admissible(bad), "earlier composite")
    require(decode(first, FIRST, bad) == [first, bad, (412, 823)], "first error")
    require(decode(first, data[177:179]) == [first, (413, 818), (412, 823)], "first repair")
    require(displacement(data[:I]) == delta(U, (1, 1)), "wrong start")
    old, new = decode(U, SECOND, X), decode(U, data[I:J])
    require(len(old) == 114 and old[-1] == new[-1] == V, "wrong finish")
    require(old[52:55] == [S, X, A] and old.count(X) == 1, "other proposal")
    require(SECOND[0] != data[I] and SECOND[-1] != data[J-1], "shorter patch possible")
    require(set(old) & set(new) == {U, V}, "internal meeting")
    return old, new


def paths(edges, length, split, middle, counts):
    left, pre = ball(U, split, edges)
    right, post = ball(V, length-split, edges)
    require(left.keys() & right.keys() == {middle}, "unexpected intersection")
    require((left[middle], right[middle]) == (split, length-split), "shorter walk")
    require((pre[middle], post[middle]) == counts, "counts at meeting")
    d, w = ball(U, length, edges)
    require((d[V], w[V]) == (length, counts[0]*counts[1]), "disagreement at finish")
    return marked(d, V, edges)


def compute():
    require(admissible(U) and admissible(V) and not admissible(X), "bad inputs")
    require(set(neighbours(X)) == {S, A, B}, "changed neighbourhood")
    old, real = comparison(unpack(HERE/"k36.steps.gz"))
    first = paths(extra, 113, FAILURE-I, X, (2816, 48384))
    second = paths(neighbours, 114, 72, TURN, (22464000, 144))
    require(all(p in row for p, row in zip(old, first, strict=True)), "different 113")
    require(first[52:55] == [[S], [X], [A, B]], "different crossing")
    require(len(real) == len(second) and all(p in row for p, row in zip(real, second)),
            "segment is not optimal")
    proposed = {p for row in first for p in row}
    corrected = {p for row in second for p in row}
    require(proposed & corrected == set(ONLY), "different overlaps")
    require(proposed & set(real) == {U, V}, "actual walk retains an interior dot")
    require(len(proposed) == 175 and len(corrected) == 170, "different layer sizes")
    return dict(start=U, end=V, i=I, j=J, rejected=X,
                extra=[[delta(p,U) for p in row] for row in first],
                prime=[[delta(p,U) for p in row] for row in second],
                used=[delta(p,U) for p in real])


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, help="write a new record")
    args = parser.parse_args()
    data = compute()
    raw = (json.dumps(data, separators=(",", ":")) + "\n").encode()
    if args.out:
        with args.out.open("xb") as f:
            f.write(raw)
    else:
        require(raw == RECORD.read_bytes(), "record differs")
    print("One composite allowed    52 + 2 + 59 = 113   ways", 2816*48384)
    print("Primes only             72 + 42     = 114   ways", 22464000*144)
    print("Two stretches changed. The other 29,340,982 jumps agree byte for byte.")
    print("Of the 115 dots actually used, only U and V lie on any 113-jump route.")
    print("Drawing data", sha256(raw).hexdigest())


if __name__ == "__main__":
    main()
