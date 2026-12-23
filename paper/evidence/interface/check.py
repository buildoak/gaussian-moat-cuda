"""Try every way of adding joins to a cut with two named contacts (§E.5).

Vertex names 0, 1, 2, 3 stand for the inner terminal, the outer terminal,
x and y. A graph uses six bits, one for each unordered pair. Breadth-first
search here uses the actual edges, with no partition supplied as input.
"""
from itertools import combinations

PAIRS = list(combinations(range(4), 2))
GRAPHS = range(1 << len(PAIRS))
ALL = (1 << len(GRAPHS)) - 1


def link(a, b):
    return 1 << PAIRS.index(tuple(sorted((a, b))))


def search(graph, start):
    seen = {start}
    queue = [start]
    for x in queue:
        for j, (a, b) in enumerate(PAIRS):
            if graph >> j & 1 and x in (a, b):
                y = b if x == a else a
                if y not in seen:
                    seen.add(y)
                    queue.append(y)
    return seen


def signature(past, futures):
    return sum(1 << j for j, extra in enumerate(futures) if 1 in search(past | extra, 0))


def summary(past):
    groups = tuple(min(search(past, x)) for x in range(4))
    return (0, 0, 0, 0) if groups[0] == groups[1] else groups


def check():
    # First ask for the old answer, then mark one contact at a time, then
    # give the two different marks to the two contacts simultaneously.
    probes = [0, link(0, 2), link(1, 2), link(0, 3), link(1, 3), link(0, 2) | link(1, 3)]
    table = {g: (signature(g, GRAPHS), signature(g, probes), summary(g)) for g in GRAPHS}
    for g, h in combinations(GRAPHS, 2):
        same = [a == b for a, b in zip(table[g], table[h])]
        if same != [same[0]] * 3:
            raise ValueError(f"states {g} and {h} disagree on {same}")
    states = {(s, probes) for _, probes, s in table.values()}
    if len(states) != 11 or sum(row[0] == ALL for row in table.values()) != 48:
        raise ValueError("unexpected number of states or completed graphs")
    print(" I O x y     outcomes on the six tests")
    for names, values in sorted(states):
        print(" " + " ".join(map(str, names)) + "     " + f"{values:06b}"[::-1])
    print("PASS 64 prefixes, 64 continuations, 11 distinguishable answers, 4 fixed bits")


if __name__ == "__main__":
    check()
