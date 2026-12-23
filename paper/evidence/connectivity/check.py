# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Check the saved records for §§6.2–6.6. See README.md for independent reruns."""
import csv
import gzip
import json
from collections import Counter
from hashlib import sha256
from statistics import mean, median

from width_check import HERE, FIG, CUT, check_widths, distance, norm

if not __debug__:
    raise SystemExit('Run with Python assertions enabled.')


def read(file):
    return json.loads(file.read_bytes())


def load(file):
    with file.open() as f:
        return list(csv.DictReader(f))


def unpack(file):
    with gzip.open(file) as f:
        return f.read()


def check_records():
    for line in (HERE / 'SHA256SUMS').read_text().splitlines():
        digest, name = line.split('  ', 1)
        assert sha256((HERE / name).read_bytes()).hexdigest() == digest, name
    runs = {(x['packet'], x['case']): x for x in load(HERE / 'summary.csv')}
    checks = {(x['packet'], x['case']): x for x in load(HERE / 'checked.csv') if x['control'] == 'False'}
    assert len(runs) == 25 and runs.keys() == checks.keys()
    for key, run in runs.items():
        check = checks[key]
        assert run['samples'] == check['checked'] == '512'
        assert run['profile_sha256'] == check['profile_sha256']
        assert run['sample_sha256'] == check['samples_sha256']
        assert int(run['report_bytes']) == int(run['tiles']) * 256
        assert check['status'] == ('SPAN_PROOF_PASS' if run['walk_jumps'] else 'TILE_SAMPLE_AUDIT_PASS')
    for row in load(FIG / 'campaign.csv'):
        if row['id'] == 'k34-disk':
            continue
        run = runs[row['packet'], row['id']]
        for key in ('k', 'inner', 'outer', 'tiles', 'reachable', 'a', 'b', 'walk_jumps'):
            assert row[key] == run[key]
        assert row['engine_s_1'] == run['engine_s'] and row['result'] == run['verdict']
    for row in load(HERE / 'histogram.csv'):
        assert row['tiles'] == runs[row['packet'], row['case']]['tiles']
        assert row['common_tiles'] == row['identical_229'] == row['same_partition']
        assert int(row['common_tiles']) + int(row['distinct_tiles']) == 1024
        if row['case'] == 'k40-principal':
            assert (row['peak_entries'], row['tiles_at_peak'], row['distinct_tiles']) == ('113', '1', '940')
    return runs


def origin(runs):
    root = HERE / 'origin'
    disk = read(root / 'disk.json')
    gpu = runs['t4-k26', 'k26-disk']
    assert disk['primes'] == int(gpu['shell_primes']) + 644 == 19374286259
    assert disk['source_primes'] == int(gpu['reachable']) == 14542615005
    assert disk['farthest'] == [376039, 943460] and not disk['meets_outer']
    for stem, k, n, x, y in [('k26', 26, 667793, 376039, 943460),
                             ('k32', 32, 1745301, 1879505, 2106442),
                             ('k32-s256', 32, 1647956, 1879505, 2106442)]:
        stream = unpack(root / (stem + '.walk.gz'))
        assert stream[0] == 72 and len(stream) == n
        # The displacement histogram checks lengths and endpoints without re-testing primality.
        steps = Counter(stream)
        lengths = Counter()
        for c, count in steps.items():
            dx, dy = c // 11 - 5, c % 11 - 5
            d = dx*dx + dy*dy
            assert 0 < d <= k
            lengths[d] += count
        assert sum((c // 11 - 5)*v for c, v in steps.items()) == x
        assert sum((c % 11 - 5)*v for c, v in steps.items()) == y
        report = (root / (stem + '.txt')).read_text().splitlines()
        assert report[0].startswith(f'PASS x={x} y={y} norm={x*x+y*y} jumps={n} distinct={n} ')
        assert report[1:] == [f'd2={d} jumps={lengths[d]}' for d in sorted(lengths)]
    attempts = [json.loads(row) for row in (root / 'measurements.jsonl').read_text().splitlines()]
    assert len(attempts) == 16
    for rec in read(root / 'summary.json')['medians']:
        series = [row for row in attempts if row['side'] == rec['side']]
        assert [row['round'] for row in series] == [0, 1, 2, 3]
        assert len({row['walk'] for row in series}) == 1
        for key, value in rec.items():
            assert value == median(row[key] for row in series[1:])
        if rec['side'] == 256:
            assert sha256(unpack(root / 'trial-0-256.walk.gz')).hexdigest() == series[0]['walk']
    tie = read(root / 'tie.json')
    a, b = tie['first_difference'].values()
    assert a[0] == b[0] == tie['common_pops'] + 1 == 68
    assert a[4:6] == b[4:6] and a[1] == b[1] == norm(a[4:6]) and a[2:4] != b[2:4]
    ordered = read(root / 'ordered.json')
    assert ordered['libc++'] == ordered['libstdc++'] and ordered['libc++']['bytes'] == 1906190
    print('K26 and K32: 3 walk lengths, step histograms and endpoints, 16 stride trials')


def split34():
    folder = HERE / 'split34'
    join = read(folder / 'joined.json')
    report = join['summary']
    for j, side in enumerate(('left', 'right')):
        part = unpack(folder / side / 'frontier.bin.gz')
        assert len(part) == join['bytes'][j] and sha256(part).hexdigest() == join['digests'][j]
        census = json.loads(unpack(folder / side / 'census.json.gz'))
        assert census['summary'] == join['parts'][j]['header']
        assert census['timings_seconds'] == join['times'][j]
    assert join['interface_ports'] == 1329392 and sum(join['bytes']) == 48251772
    assert sum(p['header']['tiles'] for p in join['parts']) == report['tiles'] == 3535361206
    assert sum(p['header']['shell_primes'] for p in join['parts']) == report['shell_primes']
    prior, = [x for x in load(HERE.parent / 'source34/measurements/runs.csv') if x['outer'] == '24289458']
    assert int(prior['in_disk']) == report['shell_primes'] + 634 == 8944826920731
    assert prior['outer_contact'] == 'False' and not report['meets_outer']
    assert all(int(prior[k]) == report[k] for k in ('tiles', 'a', 'b'))
    assert read(folder / 'chain.json')['path'][0]['maximum'] == [report['a'], report['b']]
    recovery = read(folder / 'recovery.json')
    total = recovery['strict_prefix']
    missed_left = 0
    rows = load(FIG / 'rounds.csv')
    assert len(rows) == 15 and rows[-1]['new_owned_primes'] == '7'
    for i, row in enumerate(rows):
        assert int(row['contacts']) == i and row['side'] == ('left', 'right')[i % 2]
        assert int(row['new_groups']) == recovery['groups_by_distance'][str(i)]
        add = int(row['new_owned_primes'])
        assert add == recovery['primes_by_distance'][str(i)]
        total += add
        assert total == int(row['reached_including_prefix'])
        if i and i % 2 == 0:
            missed_left += add
    assert int(prior['reachable']) == report['source_primes'] + 634 == total == 6712781530440
    assert total - int(rows[1]['reached_including_prefix']) == 667933670 and missed_left == 632553411
    clocks = load(folder / 'timing.csv')
    assert [t['warmup'] for t in clocks] == ['1'] + ['0']*5
    assert round(median(float(t['join_seconds']) for t in clocks[1:]), 2) == 6.47
    print('K34: 15 saved levels, 667933670 missed in one pass, 6712781530440 reachable')


def paired_times(runs):
    paired = read(FIG / 'comparison.json')
    count = paired['K32_paired']
    for row in count['rows']:
        saved = runs['t4-count-pairs', f"count-{row['pair']}-{row['mode']}"]
        assert row['engine_s'] == float(saved['engine_s'])
        assert row['peak_MiB'] == int(saved['peak_KiB']) / 1024
    for mode in ('census', 'ordinary'):
        for key in ('engine_s', 'dispatch_s', 'compositor_s', 'peak_MiB'):
            avg = mean(row[key] for row in count['rows'] if row['mode'] == mode)
            assert abs(avg - count[key][mode]) < 1e-8
    assert round(100*(count['engine_s']['census']/count['engine_s']['ordinary'] - 1), 2) == 9.40
    trace = read(CUT / 'trace.json')
    chain = trace['stitch_path']
    assert chain['recorded_edges'] == 54719679 and chain['final_bridge_present']
    assert len(chain['inner_path_edges']) + len(chain['outer_path_edges']) + 1 == 189
    path = paired['K36_path']
    assert len(path['pairs']) == 5 and path['timed'] == [1, 2, 3, 4]
    for i, row in enumerate(path['pairs']):
        for mode in ('decision', 'path'):
            data = runs['4090-path-cost', f'cost-{i}-{mode}']
            assert float(data['engine_s']) == row[mode]['engine_s']
            assert int(data['peak_KiB']) / 1024 == row[mode]['peak_MiB']
        assert runs['4090-path-cost', f'cost-{i}-path']['profile_sha256'] == trace['profile_sha256'][i]
    pairs = [(row['decision']['engine_s'], row['path']['engine_s']) for row in path['pairs'][1:]]
    assert round(median(b-a for a, b in pairs), 2) == 50.44
    assert round(median(100*(b/a-1) for a, b in pairs), 1) == 27.1
    print('Paired runs: K32 census +9.40%, K36 path +27.1%, 189 of 54719679 joins')


def crossings():
    release = HERE.parent / 'release/measurements'
    ref, = [r for r in load(release / 'runs.csv') if (r['run'], r['row']) == ('spread', 'k36-span')]
    raw = unpack(release / (ref['path_sha256'] + '.path.gz'))
    assert sha256(raw).hexdigest() == ref['path_sha256']
    walk = [(p['a'], p['b']) for p in json.loads(raw)['path']]
    adjacent = [tuple(map(int, row.split())) for row in (CUT / 'walk.xy').read_text().splitlines()]
    assert len(walk) == 10332 and walk == adjacent[:-1]
    assert distance(walk[-1], adjacent[-1]) == 26
    island = FIG / 'island'
    base = HERE.parents[2] / 'verification/island'
    for file in ('primes.json', 'island.cut', 'checked.json'):
        assert (island / file).read_bytes() == (base / file).read_bytes()
    census, separation = read(base / 'primes.json'), read(base / 'checked.json')
    assert separation['result'] == 'SEPARATED' and separation['outside_pairs_from_retained'] == 21176032
    assert census['seed_component']*2 - census['component_axis'] == 215967229
    assert census['component_axis'] == 95 and census['isolated']
    assert (census['x_limit'] - census['right'][0], census['bottom'][1] - census['y_lo'],
            census['y_hi'] - census['top'][1]) == (7, 8, 8)
    for key, value in [('nearest', 'min_norm_sq'), ('farthest', 'max_norm_sq')]:
        assert norm(census[key]) == census[value]
    probes = HERE.parent / 'supplement/measurements'
    probe, = [row for row in load(probes / 'runs.csv') if row['row'] == 'edge36-w65536']
    assert probe['grade'] == 'SPAN_PROOF_PASS' and probe['ingested'] == '52806644'
    raw = unpack(island / 'crossing.json.gz')
    assert sha256(raw).hexdigest() == probe['path_sha256']
    assert raw == unpack(probes / (probe['path_sha256'] + '.path.gz'))
    path = json.loads(raw)
    points = [(p['a'], p['b']) for p in path['path']]
    lo, hi = 66869528, 66935064
    assert (path['k_sq'], path['r_inner'], path['r_outer']) == (36, lo, hi)
    assert len(points) == len(set(points)) == 62636
    assert list(points[0]) == census['seed'] == separation['seed']
    assert norm(points[0]) <= (lo + 6)**2 and norm(points[-1]) >= (hi - 6)**2
    assert all(0 <= x <= y and lo**2 <= x*x + y*y <= hi**2 for x, y in points)
    assert all(0 < distance(a, b) <= 36 for a, b in zip(points, points[1:]))
    print('Island: 62635 jumps checked geometrically, 215967229 primes by reflection')


if __name__ == '__main__':
    scans = check_records()
    origin(scans)
    split34()
    paired_times(scans)
    check_widths()
    crossings()
    print('PASS (saved evidence)')
