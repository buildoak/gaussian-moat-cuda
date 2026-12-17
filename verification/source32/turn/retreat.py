# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Every walk from Z to E has to make at least eleven inward jumps."""

import argparse
from collections import Counter
from heapq import heappop, heappush
from itertools import groupby
import json
from pathlib import Path
import replay

HERE = Path(__file__).resolve().parent
S = (0, 0)
Z = (-48, -54)
CHAIN = [(-34, -38), (-32, -42), (-34, -46), (-32, -48), (-28, -50)]
ENTRIES = [(-39, -37), (-38, -34), (-34, -36), (-34, -34)]


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def n(p):
    x, y = p
    return (3587889+x)**2 + (24023000+y)**2


def jump(p, q):
    return 0 < (p[0]-q[0])**2 + (p[1]-q[1])**2 <= 34


def data(source):
    labels, primes = replay.read_sites(source / 'landings.csv')
    replay.verify_primes(primes)
    d, _ = replay.distances(labels, primes)
    check(len(d) == 261 and d[S] == 0 and d[Z] == 43, 'wrong ball')
    g = {p: sorted(q for q in primes if jump(p, q)) for p in primes}
    for p in primes:
        check(labels[p][0] == d[p] and n(p) == replay.norm(p), 'bad distance or norm')
        if d[p] == 43:
            continue
        # Test every possible exit, even those heading away from the origin.
        x, y = p
        nearby = {(x+i, y+j) for i in range(-5,6) for j in range(-5,6)
                  if 0 < i*i+j*j <= 34}
        check(len(nearby) == 108 and nearby <= labels.keys(), 'uncovered exit')
        check(set(g[p]) == nearby & primes, 'missing edge')
    return g, d


def prices(g, d):
    # Walk BACKWARDS from E. End a search the first time it hits layer 43.
    cost, prev, todo = {S: 0}, {}, [(0, S)]
    while todo:
        u, p = heappop(todo)
        if u != cost[p] or d[p] == 43:
            continue
        for q in g[p]:
            v = u + (n(p) < n(q))
            if q not in cost or cost[q] > v:
                cost[q], prev[q] = v, p
                heappush(todo, (v, q))
    check(cost.keys() == d.keys() and cost[S] == 0, 'missing prices')
    # The inequalities alone certify the lower bounds, including on walks
    # with repetitions. The parent chains separately prove attainability.
    for p in g:
        if d[p] < 43:
            for q in g[p]:
                check(cost[q] <= cost[p] + (n(p) < n(q)), 'invalid price')
        q, used = p, 0
        while q != S:
            r = prev[q]
            check(q in g[r] and d[r] < 43 and cost[q] == cost[r]+(n(r)<n(q)),
                  'bad parent')
            q, used = r, used+1
            check(used <= len(g), 'parent cycle')
    last = sorted(p for p in g if d[p] == 43)
    cheap = [p for p in last if cost[p] == 10]
    check(len(last) == 18 and min(cost[p] for p in last) == 10, 'wrong last layer')
    check(len(cheap) == 6 and max(n(p) for p in cheap) == n(Z)-523512876,
          'a ten-jump budget might suffice')
    check(cost[Z] == 11, 'wrong price at Z')
    # At and beyond the last layer the two-valued function b below
    # already suffices. It also satisfies the edge inequality globally.
    def b(p):
        return 10 + int(n(p) >= n(Z))

    clipped = {p: min(cost[p], b(p)) for p in g}
    check(all(clipped[p] == b(p) for p in last), 'bad boundary values')
    check(clipped[Z] == 11 and clipped[S] == 0, 'wrong endpoint prices')
    for p in g:
        for q in g[p]:
            check(clipped[q] <= clipped[p] + (n(p) < n(q)), 'bad clipped prices')
    return cost, prev, cheap


def component(g, d):
    a, b, c, f, z = CHAIN
    island, todo = {S}, [S]
    for p in todo:
        check(d[p] < 43, 'unknown neighbours')
        for q in g[p]:
            if q != a and q not in island:
                island.add(q)
                todo.append(q)
    check(len(island) == 164 and max(d[p] for p in island) == 34, 'wrong cut')
    check({q for p in island for q in g[p]} - island == {a}, 'exit besides cut vertex')
    check(set(g[a]) & island == {b} and sorted(set(g[a])-island) == ENTRIES,
          'wrong neighbours at the gate')
    check(set(CHAIN[1:]) <= island and Z not in island, 'cut on wrong side')
    for p, q, r in zip(CHAIN, CHAIN[1:], CHAIN[2:]):
        check(set(g[q]) == {p, r}, 'side exit from the chain')
    for q in ENTRIES:
        path = [q]+CHAIN
        check(all(n(x)>n(y) for x,y in zip(path,path[1:])), 'non-decreasing step')
        # sqrt(n(q))-sqrt(n(z)) > 11.23 by two exact comparisons.
        delta = 100**2*(n(q)-n(z))-1123**2
        check(delta>0 and delta**2>4*1123**2 * 100**2*n(z), 'retreat too small')
    return island


def shortest(g, d, q):
    if q == S:
        yield [q]
    for p in g[q]:
        if d[p]+1 == d[q]:
            for suffix in shortest(g, d, p):
                yield [q]+suffix


def score(walk):
    marks = [n(x)>n(y) for x,y in zip(walk,walk[1:])]
    return sum(marks), max([0]+[len(list(v)) for k,v in groupby(marks) if k])


def certificate(source):
    g, d = data(source)
    cost, prev, cheap = prices(g, d)
    island = component(g, d)
    ways, streaks = Counter(), Counter()
    room = Counter()
    best = None
    for walk in shortest(g, d, Z):
        steps, streak = score(walk)
        depth = -49-min(x for x, _ in walk)
        room[depth, steps] += 1
        ways[steps] += 1
        streaks[streak] += 1
        check(walk[15:20] == CHAIN and walk[14] in ENTRIES, 'lost forced steps')
        if steps == 11:
            check(streak == 5, 'unexpected streak on a cheapest shortest route')
            if best is None:
                best = walk
    check(ways == {11:135, 12:315, 13:225, 14:45}, 'shortest prices')
    check(room == {(depth, p): count // 3 * (19-depth)
                   for depth in (17, 18) for p, count in ways.items()}, 'prices by depth')
    check(streaks == {5:432, 6:144, 7:144}, 'shortest streaks')
    back = [Z]
    for p,q in zip(best,best[1:]):
        if n(p)>n(q):
            back.extend([q,p])
        back.append(q)
    check(back[-1]==S and all(q in g[p] for p,q in zip(back,back[1:])) and
          score(back)==(22,2), 'failed to interrupt the streak')
    return dict(base=[3587889,24023000], k_sq=34, Z=Z, rows=[
        dict(x=p[0], y=p[1], n=n(p), layer=d[p], outward=cost[p],
             parent=prev.get(p), inside=p in island)
        for p in sorted(g,key=lambda p:(d[p],p))],
        ten_at_layer_43=cheap, entries=ENTRIES, chain=CHAIN,
        shortest_by_inward=dict(sorted(ways.items())), shortest_by_longest=dict(sorted(streaks.items())),
        witness=best, with_repeats=back)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', type=Path, help='save a fresh copy to a new file')
    args = parser.parse_args()
    doc = certificate(HERE)
    raw = (json.dumps(doc, separators=(',', ':')) + '\n').encode('ascii')
    if args.write:
        with args.write.open('xb') as f:
            f.write(raw)
    else:
        check(raw == (HERE / 'retreat.json').read_bytes(), 'certificate differs')
    print('Of 18 primes at distance 43, six cost ten. All six have smaller norm than Z.')
    print('Z to E, at least eleven inward jumps. Of 720 shortest paths, 135 attain it.')
    print('Ninety of these 135 also have minimum depth.')
    print('A single gate protects 164 primes. Five consecutive inward jumps on every simple path.')
    print('Counterexample with repeats, 65 jumps. Longest inward streak is two.')
