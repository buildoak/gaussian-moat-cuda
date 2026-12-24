"""Reproduce the lost crossing with exact integers and Python's standard library."""

from collections import deque
from math import isqrt
from pathlib import Path


INNER, OUTER, STEP = 48, 450, 6
LIMIT = 10_000


def require(condition, message):
    if not condition:
        raise ValueError(message)


def prime(n):
    """Ordinary trial division, including the square-root endpoint."""
    return n >= 2 and all(n % d for d in range(2, isqrt(n) + 1))


def norm(point):
    x, y = point
    return x * x + y * y


def gaussian_prime(point):
    x, y = point
    return prime(norm(point)) if x else y % 4 == 3 and prime(y)


def prime_norm(n):
    q = isqrt(n)
    return (n == 2 or (n % 4 == 1 and prime(n))
            or (q * q == n and q % 4 == 3 and prime(q)))


def check_boundaries():
    # The jump length is an integer here. Both radial collars are closed.
    k, side = STEP**2, 256
    require(INNER**2 > 2 * k, "adjacent octant bound")
    upper = 2 * side**2 + 4 * side * (1 + isqrt(2 * k - 1)) + 4 * k
    require((OUTER - INNER)**2 > upper, "width bound")

    def q(n):
        return isqrt(4 * k * n)

    a, b = INNER**2, OUTER**2
    inner_band = list(range(a + k + q(a - 1), a + k + q(a) + 1))
    outer_band = list(range(b + k - q(b), b + k - q(b + 1) + 1))
    require(inner_band == [2915, 2916] and outer_band == [197136], "band endpoints")
    require(not any(map(prime_norm, inner_band + outer_band)), "dirty boundary band")


def sieve_mask():
    """Make the two residue lines for each split prime explicit."""
    primes = [p for p in range(3, LIMIT + 1, 2) if prime(p)]
    inert = [p for p in primes if p % 4 == 3]
    split = []
    for p in primes:
        if p % 4 == 1:
            root = next(t for t in range(1, p) if (t * t + 1) % p == 0)
            split.append((p, root))
    require((len(split), len(inert)) == (609, 619), "sieving primes")

    def survives(point):
        x, y = point
        if (x + y) % 2 == 0:
            return False
        for p, root in split:
            if (y - root * x) % p == 0 or (y + root * x) % p == 0:
                return False
        # On the axis, an inert prime can itself be a Gaussian prime.
        return x == 0 or all(x % p or y % p for p in inert)

    return survives


def shortest_crossing(graph, starts, ends):
    """The search starts from every remaining inner vertex simultaneously."""
    queue = deque(sorted(graph & starts))
    parent = dict.fromkeys(queue)
    moves = [(a, b) for a in range(-STEP, STEP + 1)
             for b in range(-STEP, STEP + 1) if 0 < norm((a, b)) <= STEP**2]
    while queue:
        p = queue.popleft()
        if p in ends:
            path = []
            while p is not None:
                path.append(p)
                p = parent[p]
            return path[::-1]
        for a, b in moves:
            q = (p[0] + a, p[1] + b)
            if q in graph and q not in parent:
                parent[q] = p
                queue.append(q)
    return []


def check_path(graph, starts, ends, path):
    require(path and path[0] in starts and path[-1] in ends, "path endpoints")
    require(all(p in graph for p in path), "path contains an invalid vertex")
    for (x, y), (u, v) in zip(path, path[1:]):
        require(0 < (x - u)**2 + (y - v)**2 <= STEP**2, "invalid jump")


def main():
    check_boundaries()
    graph = {(x, y) for y in range(OUTER + 1) for x in range(y + 1)
             if INNER**2 <= norm((x, y)) <= OUTER**2 and gaussian_prime((x, y))}
    starts = {p for p in graph if norm(p) <= (INNER + STEP)**2}
    ends = {p for p in graph if norm(p) >= (OUTER - STEP)**2}
    require((len(graph), len(starts), len(ends)) == (8948, 40, 230), "graph counts")
    path = shortest_crossing(graph, starts, ends)
    check_path(graph, starts, ends, path)
    lines = Path(__file__).with_name("path.txt").read_text(encoding="ascii").splitlines()
    witness = [tuple(map(int, line.split())) for line in lines]
    check_path(graph, starts, ends, witness)
    require(len(witness) == len(path) == 76, "shortest crossing length")

    survives = sieve_mask()
    filtered = {p for p in graph if survives(p)}
    require(len(filtered) == 8506 and not filtered & starts, "filtered graph")
    require(not shortest_crossing(filtered, starts, ends), "unexpected crossing")
    # Even a later primality test that lets composites through cannot repair this.
    for y in range(INNER + STEP + 1):
        for x in range(y + 1):
            if INNER**2 <= norm((x, y)) <= (INNER + STEP)**2:
                if x or y % 4 == 3:
                    require(not survives((x, y)), "possible landing site in inner collar")
    edge = (57, 82)
    require(norm(edge) == 9973 and gaussian_prime(edge) and not survives(edge),
            "radius 99 witness")

    print("Both boundary bands are clean.")
    print("8948 primes, 40 starts, 230 ends. Shortest crossing in 75 jumps.")
    print("After the sieve, 8506 primes and 0 starts. No crossing.")


if __name__ == "__main__":
    main()
