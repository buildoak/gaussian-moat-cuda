"""Rebuild the integer-width curve from saved mergers, maxima and deletion trials."""
import csv
import gzip
import json
from bisect import bisect_left
from collections import Counter
from math import isqrt
from pathlib import Path

from widths.table import header, resolve

HERE = Path(__file__).resolve().parent
FIG = HERE.parents[1] / 'diagrams/data'
CUT = HERE / 'cuts'
WIDTHS = HERE / 'widths'
R = 80_000_000
LAST = 15_790
BINS = 'source_bins_floor_radius_components_starts_largest'
F = (6707370, 79734161)
Z = (45917485, 65529274)


def rows(file):
    with file.open() as stream:
        yield from csv.DictReader(stream, delimiter='\t')


def norm(p):
    return sum(x * x for x in p)


def distance(p, q):
    return norm((p[0] - q[0], p[1] - q[1]))


def last_width(squared):
    return isqrt(squared) - R + 6


def path(name, width, length):
    points = [tuple(map(int, line.split())) for line in name.read_text().splitlines()]
    assert len(points) == len(set(points)) == length + 1
    assert all(0 < x < y and R**2 <= x*x + y*y <= (R + width)**2 for x, y in points)
    assert all(0 < distance(p, q) <= 36 for p, q in zip(points, points[1:]))
    assert norm(points[0]) <= (R + 6)**2
    return points


def check_walks():
    a = path(FIG / 'A.xy', 15787, 9353)
    b = path(FIG / 'B.xy', 15787, 13405)
    gpu = path(CUT / 'walk.xy', 15787, 10332)
    assert a[0] != b[0] and a[-1] == b[-1] == gpu[-1] == F
    assert gpu[-2] == (6707371, 79734156) and last_width(norm(gpu[-2])) == 15782
    assert last_width(norm(F)) == 15787 and last_width(norm(Z)) == 15636
    shared = set(a) & set(b)

    def edges(points):
        return {tuple(sorted(t)) for t in zip(points, points[1:])}

    common = edges(a) & edges(b)
    assert len(shared) == 1612 and len(common) == 811
    assert len(edges(a) & edges(gpu)) == 7000
    jumps = []
    for row in rows(FIG / 'required-edges.tsv'):
        x, y, u, v, d = map(int, row.values())
        assert distance((x, y), (u, v)) == d
        jumps.append(((x, y), (u, v)))
    sites = [tuple(map(int, row.values())) for row in rows(FIG / 'required-interior.tsv')] + [F]
    for walk in (a, b, gpu):
        assert [p for p in walk if p in shared] == sites
        assert [(u, v) for u, v in zip(walk, walk[1:]) if tuple(sorted((u, v))) in common] == jumps
    assert (FIG / 'proof.log').read_text().splitlines() == [
        'PAIR_PASS', 'vertices 1035893', 'edges 2162103', 'starts 51',
        'mandatory_edges 811', 'blocks 812', 'mandatory_sites_including_finish 1612',
        'walk_jumps 9353 13405']
    return {'jump': jumps, 'prime': [(p,) for p in sites]}


def check_meeting():
    walk = path(FIG / 'meeting.xy', 6163, 7023)
    classes = {(int(x['x']), int(x['y'])): int(x['class_size']) for x in rows(CUT / 'classes.tsv')}
    assert Counter(classes.values()) == {60: 60, 119: 119}
    assert (classes[walk[0]], classes[walk[-1]]) == (60, 119)
    assert norm(walk[-1]) <= (R + 6)**2
    assert [i for i, p in enumerate(walk) if norm(p) > (R + 6162)**2] == [3784]
    p, m, q = walk[3783:3786]
    assert m == (49000506, 63245051)
    assert (distance(p, m), distance(m, q), distance(p, q)) == (36, 20, 80)
    assert min(norm(p), norm(q)) >= (R + 6157)**2
    group, = [g for g in json.loads((CUT / 'groups.json').read_text()) if g['joined_from'] == 6163]
    assert (group['inner_sites'], group['vertices']) == (179, 529996)
    assert (CUT / 'meeting.txt').read_text().splitlines()[2:] == [
        'width_6162 521673 198999 322555', 'width_6163_without_pivot 521695 199004 322564',
        'width_6163 521696 521569', 'MERGER_CHECK_PASS']


def thresholds(starts, expected=None):
    first = starts == 51
    objects = rows(FIG / 'deletions.tsv' if first else CUT / 'candidates-15636.tsv')
    trials = rows(FIG / 'flood.tsv' if first else CUT / 'second.tsv')
    report = json.loads((CUT / ('component.json' if first else 'second.json')).read_text())
    assert report['inner_sites'] == starts and report['outer_sites'] == 1
    assert report['vertices'] == (1035893 if first else 1131609)
    levels = {'jump': [], 'prime': []}
    seen = set()
    for obj, test in zip(objects, trials, strict=True):
        kind = obj['kind']
        seq = levels[kind]
        assert test['kind'] == kind and test['rank'] == obj['rank']
        assert int(test['rank']) == len(seq) + 1 and 0 < int(test['accessible']) < report['vertices']
        p = (int(obj['x']), int(obj['y']))
        if kind == 'jump':
            q = (int(obj['other_x']), int(obj['other_y']))
            assert 0 < distance(p, q) <= 36
            key = (p, q)
        else:
            assert obj['other_x'] == obj['other_y'] == '-'
            key = (p,)
        assert tuple(sorted(key)) not in seen
        seen.add(tuple(sorted(key)))
        n = int(test['max_squared_without'])
        w = last_width(n)
        assert n >= R**2 and w < (15787 if first else 15636)
        if first:
            assert key == expected[kind][len(seq)]
            assert test['max_squared_without'] == obj['max_squared_without']
            assert w == int(obj['last_width_without'])
        seq.append(w)
    assert tuple(map(len, levels.values())) == ((811, 1612) if first else (746, 1479))
    return [sorted(v) for v in levels.values()]


def read_scans():
    scans = {}
    for width in [256, 1024, 4096, 6162, 6163, 8192, 12288, 15636, 15637, 15787, LAST]:
        with gzip.open(WIDTHS / f'scans/{width}.json.gz') as f:
            scan = json.load(f)
        assert scan['scope'] == 'FULL' and scan['k_sq'] == 36
        assert scan['inner'] == R and scan['outer'] == R + width
        assert scan['x_begin'] == 0 and scan['x_end'] == isqrt((R + width)**2 // 2) + 1
        bins = scan[BINS]
        assert all(0 < c <= n <= c*m and m <= n for _, c, n, m in bins)
        assert sum(b[2] for b in bins) == scan['inner_sites'] == 13193215
        assert sum(b[1] for b in bins) == scan['inner_components']
        scans[width] = scan
    assert scans[LAST]['vertices'] == 34711154961
    assert scans[LAST]['max_inner_connected_norm_sq'] == norm(F)
    assert scans[LAST]['first_outer_without_crossing'] == R + 15788
    assert scans[8192]['inner_components'] == scans[LAST]['inner_components'] == 2242158
    assert scans[6163]['vertices'] - scans[6162]['vertices'] == 2196585
    assert [scans[15637][key] - scans[15636][key] for key in ('lattice_sites', 'vertices', 'edges')] == [
        62844107, 2197196, 4365903]
    return scans


def filtration(scans):
    # Undo the weighted unions. Reversing all ties together cancels intermediate group sizes.
    count = {}
    for record, saved in zip(resolve(WIDTHS), rows(WIDTHS / 'counts.tsv'), strict=True):
        assert record == tuple(map(int, saved.values()))
        w = record[0]
        count[w] = dict(zip(header, record, strict=True))
        if w in scans:
            for k in ('vertices', 'edges', 'components', 'inner_sites', 'inner_components'):
                assert count[w][k] == scans[w][k]
    assert list(count) == list(range(13, 8193))
    assert max(w for w in count if count[w]['mergers_at_width']) == 6163
    assert tuple(map(int, list(rows(WIDTHS / 'merges.tsv'))[-1].values())) == (6163, 60, 119, 1)
    return count


def check_widths():
    scans = read_scans()
    layers = filtration(scans)
    check_meeting()
    e51, p51 = thresholds(51, check_walks())
    e152, p152 = thresholds(152)
    table = list(rows(FIG / 'survival.tsv'))
    assert [int(row['width']) for row in table] == list(range(13, LAST + 1))
    finish = {}
    for n, end in [(51, 15787), (152, 15636)]:
        series = list(rows(CUT / f'widths-{n}.tsv'))
        assert [int(x['width']) for x in series] == list(range(13, end + 1))
        assert all(x['groups_of_starts'] == '1' for x in series[14209 - 13:])
        finish[n] = {int(x['width']): int(x['finishing_primes']) for x in series}
    # A component of maximum squared norm M can cross until floor(sqrt(M)) - R + 6.
    bins = scans[LAST][BINS]
    expiry = {r - R + 6: (c, n, m) for r, c, n, m in bins}
    assert len(expiry) == len(bins) and sorted(expiry)[-3:] == [14208, 15636, 15787]
    assert expiry[15636] == (1, 152, 152) and expiry[15787] == (1, 51, 51)
    pair_rows = {}
    for row in rows(CUT / 'pairs.tsv'):
        lo, hi, *values = map(int, row.values())
        for w in range(lo, hi + 1):
            assert w not in pair_rows
            pair_rows[w] = values
    assert list(pair_rows) == list(range(14209, 15637))
    starts = wide = biggest = 0
    for row in reversed(table):
        w = int(row['width'])
        groups, mass, peak = expiry.get(w, (0, 0, 0))
        wide += groups
        starts += mass
        biggest = max(biggest, peak)
        actual, largest = wide, biggest
        if w <= 8192:
            entry = layers[w]
            actual, largest = entry['crossing_components'], entry['largest_successful_group']
            assert entry['successful_starts'] == starts
            assert actual - wide == entry['inner_components'] - scans[LAST]['inner_components']
        if w in scans:
            scan = scans[w]
            assert (starts, actual) == (scan['successful_starts'], scan['crossing_components'])
            assert largest == max((m for r, c, n, m in scan[BINS] if r >= R + w - 6), default=0)
        finishes = '-' if w < 14209 else sum(x.get(w, 0) for x in finish.values())
        a, b = bisect_left(e51, w), bisect_left(p51, w)
        if w in pair_rows:
            c, d = bisect_left(e152, w), bisect_left(p152, w)
            assert min(a, b, c, d) > 0 and pair_rows[w] == [a, c, a*c, b, d, b*d]
        if w <= 15636:
            # Truncating the disjoint walks in the last two components still gives two crossings.
            jumps, primes = 0, 0
        elif starts:
            jumps, primes = a, b
        else:
            jumps, primes = 'NA', 'NA'
        expected = [w, starts, actual, largest, finishes, jumps, primes, wide]
        assert list(row.values()) == list(map(str, expected)), (w, row, expected)
    print('K36: 15778 widths, 11 direct scans, 2423 + 2225 deletion records, 590832 cut pairs')
