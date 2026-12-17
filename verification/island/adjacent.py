"""Find two neighbours of the reach set in the list of norms.

This is the search. verify.py checks the tiny part of it worth keeping.
Coordinates are in the order x < y, starting at the exchange of the two
coordinates in John Tinsman's Table 3, DOI 10.20944/preprints202612.0779.v1.
"""
from math import isqrt
from runpy import run_path

from outline import contains, decode
from verify import HERE, REPO, inventory, require

TIP = (33129139, 58086090)
prime = run_path(str(REPO / "verification/direct-walk/verify.py"))["prime"]


def split(n):
    """For a prime n = 1 mod 4, find its two coordinates by Cornacchia's method."""
    for a in range(2, 90):
        t = pow(a, (n-1)//4, n)
        if t*t % n != n-1:
            continue
        u = n
        while t*t > n:
            u, t = t, u % t
        v = isqrt(n-t*t)
        require(t*t + v*v == n, "failed to split")
        return min(t, v), max(t, v)
    raise ValueError("ran out of trial bases")


def search(columns):
    # Only an exploratory search. All sites here are far from the axes.
    moves = [(i, j) for i in range(-6, 7) for j in range(-6, 7)
             if 0 < i*i + j*j <= 36 and (i+j) % 2 == 0]
    order = [TIP]
    parent = {TIP: None}
    tried = {TIP}
    found = []
    for index, p in enumerate(order):
        require(index < 20_000, "search ran out")
        x, y = p
        n = x*x + y*y
        for m in (n-4, n+4):
            if not prime(m):
                continue
            q = split(m)
            if not contains(columns, q):
                continue
            path = []
            v = p
            while v is not None:
                path.append(v)
                v = parent[v]
            print(f"After {index+1:,} points, {len(path)-1} jumps to {p}, "
                  f"norm {n:,}. Inside at {q}, difference {m-n:+}.")
            found.append((path[::-1], q))
            if len(found) == 2:
                return found
        for i, j in moves:
            z = a, b = x+i, y+j
            if z in tried:
                continue
            tried.add(z)
            if 0 < a < b and prime(a*a + b*b):
                order.append(z)
                parent[z] = p
    raise ValueError("no such pair here")


def compare(name, points):
    text = "".join(f"{x} {y}\n" for x, y in points)
    require(text.encode() == (HERE / name).read_bytes(), f"{name} differs")


def main():
    inventory()
    (first, b), (second, c) = search(decode())
    require(first[:416] == second[:416], "different branch point")
    compare("neighbours.txt", [first[-1], b, c, second[-1]])
    compare("from-tip.txt", first + second[416:])
    print("Both files agree. Run verify.py to test the drawing and the walks.")


if __name__ == "__main__":
    main()
