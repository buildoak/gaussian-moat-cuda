"""Recompute the comparisons in section 6 from the saved scans. Python 3.10+."""
import gzip
import hashlib
import json
import math
import subprocess
import sys
from csv import DictReader
from fractions import Fraction
from statistics import median

from occupancy import letters, parts, prime, repository
from one import shifts

ROOT = repository()
E = ROOT / 'paper/evidence'
RELEASE = E / 'release/measurements'
CENSUS = E / 'source32/measurements'
COUNTS = E / 'k32-coverage/counts'


def read(path):
    return json.loads(path.read_bytes())


def unpack(path, digest):
    data = gzip.decompress((path / digest).read_bytes())
    assert hashlib.sha256(data).hexdigest() == digest.split('.')[0]
    return data


def full(m):
    t = m['tiles']
    assert m['region'] == 'full-octant' and not m['early_exit_taken']
    assert t['active'] == t['ingested'] == t['produced']
    return t['active']


def saved_counts(name):
    result = {}
    for line in (COUNTS / name).read_text().splitlines():
        x, one, _, axis, g = map(int, line.split())
        assert x not in result and x >= 2 and g == 1 + one + axis
        result[x] = g
    return result


def calibration(old, runs):
    f = E / 'witnesses/k36-r80000000-w15782.json'
    path = read(f)['path']
    h = hashlib.sha256(f.read_bytes()).hexdigest()
    historic = [p['source_sha256']['span_certificate'] for p in old
                if (p.get('postflight') or {}).get('status') == 'SPAN_PROOF_PASS']
    assert historic == [h]*4 and unpack(RELEASE, h+'.path.gz') == f.read_bytes()
    for group, times in [('baseline', [197.975,163.396,308.022]), ('corrected', [206.384,171.140,319.821]),
                         ('spread', [205.276,172.093,319.006]), ('a100', [383.933,332.632,626.066])]:
        trio = runs[group]['rows']
        assert trio[0]['original_sha256']['span-cert.json'] == h
        assert [round(r['measurement']['timings_seconds']['total'],3) for r in trio] == times
    xy = [(p['a'], p['b']) for p in path]
    assert len(xy) == 10332 and xy[-1] == (6707371, 79734156)
    assert xy[:3] == [(6703874, 79718621), (6703871, 79718626), (6703870, 79718631)]
    norms = [a*a + b*b for a, b in xy]
    assert all(0 < a < b for a, b in xy) and all(map(prime, norms))
    assert 80000000**2 <= min(norms) <= norms[0] <= 80000006**2
    assert 80015776**2 <= norms[-1] <= max(norms) <= 80015782**2
    assert 80000012**2 <= norms[2] <= max(norms[:3]) <= 80000018**2
    assert all(0 < (a-x)**2 + (b-y)**2 <= 36 for (a,b), (x,y) in zip(xy, xy[1:]))
    span, stop, lower = runs['spread']['rows']
    large, = runs['k40']['rows']
    for row, earlier, sec, dec in zip(
            [span, stop, lower, large], ['89b9e00ada52', '394b895796c0', 'e81190713695', '8ead76e4b060'],
            [256.438, 194.408, 351.761, 32931.843], [205.276, 172.093, 319.006, 31018.998]):
        m = row['measurement']
        prev, = [p for p in old if p['id'] == 'P-' + earlier]
        assert m['radii'] == prev['radii'] and full(m) == full(prev)
        assert m['verdict'] == prev['verdict'] == ('SPANNING' if row is span else 'MOAT')
        assert round(prev['timings_seconds']['total'], 3) == sec
        assert round(m['timings_seconds']['total'], 3) == dec
        print('Table 6.2 earlier and December', m['radii']['k_sq'], m['radii']['r_inner'], full(m), sec, dec)
    assert full(stop['measurement']) - full(span['measurement']) == 7799
    assert [round(r['peak_group_rss_bytes']/2**20) for r in (span, stop)] == [10762, 408]
    assert [round(r['measurement']['timings_seconds']['cuda_k1_k5'], 3)
            for r in (span, stop)] == [140.915, 141.086]
    rates = [full(p)/p['timings_seconds']['total'] for p in old if 'width series' in p['series']]
    assert (len(rates), round(min(rates)), round(max(rates))) == (6, 79224, 79590)
    return [stop, lower, large]


def search():
    # The campaign checker also verifies the clocks and the checkpoint at row 31.
    folder = E / 'search-cost'
    sys.stdout.flush()
    subprocess.run([sys.executable, '-B', '-S', folder / 'verify.py'], check=True)
    data = {(r['date'], int(r['row'])): r for r in DictReader((folder / 'runs.csv').read_text().splitlines())}
    for day, first, radii, times in [
            (7, 47, [73000000, 72875000, 72625000], [318.858, 318.559, 317.065]),
            (8, 30, [72739432, 72739560, 72739496], [318.364, 318.397, 318.455])]:
        rows = [data[f'2026-05-{day:02}', i] for i in range(first, first+3)]
        assert [int(r['r_inner']) for r in rows] == radii and all(r['width'] == '32768' for r in rows)
        assert [round(float(r['engine_s']), 3) for r in rows] == times
        assert [r['verdict'] for r in rows] == ['SPANNING', 'MOAT', 'SPANNING']
        print('Table 6.1', day, 'May', radii, 'yes, no, yes', times)


def reports(negative):
    a, b = shifts(E)
    print('§C.4', a['R'], b['R'], 'inside', b['inside_displacements'], 'none prime')
    row = negative[-1]
    m = row['measurement']
    assert full(m)*256 == 688592597760 and round(row['peak_group_rss_bytes']/2**20,2) == 448.65
    assert m['tiles']['columns_ingested'] == 2362351
    assert [round(m['timings_seconds'][key],3) for key in ('cuda_k1_k5','compositor')] == [25175.179,4608.562]
    assert m['device']['device_slab_tiles']*256 == 4296192
    assert (m['chunk']['app_batches'], m['chunk']['dispatcher_slabs']) == (13488, 161849)
    table = letters(RELEASE)
    for key, expected in [('spread/0', (15444897, 73.617, 118, 8)),
                          ('spread/1', (15452696, 73.617, 118, 8)),
                          ('spread/2', (28855587, 73.891, 116, 17)),
                          ('k40/0', (2689814835, 68.384, 113, 1)),
                          ('replay32/1', (47772405, 78.074, 128, 466))]:
        t = table[key]
        assert (t['N'], round(t['mean'], 3), t['max_ports'], t['above112']) == expected
        print('Table D.4', key, t['N'], f"{t['mean']:.3f}", t['max_ports'], t['above112'])
    t = table['k40/0']
    assert t['above96'] == 99795 and t['counts'] == [26, 29, 32, 26]
    assert (t['address']['i'], t['address']['j']) == (1688645, 2882105)
    print('Table D.4', t['above96'], 'above 96. The only report above 112', t['address'])
    for row, name, delta in zip(negative, ['high', 'lower', 'k40'], [446443835, 2228224923, 92590470080074]):
        cpu = read(ROOT / f'verification/direct-annulus/evidence/{name}.json')
        k, r = cpu['k_sq'], cpu['outer']
        assert cpu['result'] == 'NO_CROSSING_IN_SUPERGRAPH'
        assert (cpu['lattice_sites'], cpu['vertices']) == {
            'high': (992212885574,34711155427), 'lower': (1872441692494,65848680155),
            'k40': (176060727311663,5449751079571)}[name]
        assert row['measurement']['radii'] == dict(k_sq=k, r_inner=cpu['inner'], r_outer=r, width=r-cpu['inner'])
        assert r*r + k - math.isqrt(4*k*r*r) - cpu['max_inner_connected_norm_sq'] == delta
        print('§D.4', name, cpu['lattice_sites'], cpu['vertices'], 'squared-norm gap', delta)
    print('K = 40. Bits per prime at least', f"{full(m)*2048/cpu['vertices']:.4f}")


def may32():
    counts = saved_counts('exact-residue-counts.tsv')
    assert counts == saved_counts('meissel.tsv')
    scans = {}
    for m in read(COUNTS / 'timings.json').values():
        r = m['radii']
        assert r['k_sq'] == 32 and full(m) > 0
        stop = r['r_outer']
        assert m['verdict'] == {2823055: 'SPANNING', 2823071: 'MOAT'}[stop]
        n = counts[stop**2] - counts[r['r_inner']**2 - 1]
        scans[stop-r['r_inner'], stop] = n, round(m['timings_seconds']['total'], 3)
    assert sorted(scans) == [(w,r) for w in (150000,200000,250000) for r in (2823055,2823071)]
    assert [scans[key] for key in sorted(scans)] == [
        (13901069162, 59.342), (13901145101, 59.081), (18377348769, 78.447),
        (18377449612, 78.484), (22774773820, 98.266), (22774900233, 97.839)]
    for key in sorted(scans):
        print('Table D.5 May', *key, *scans[key])


def starts():
    def small_prime(n):
        return n > 1 and all(n % p for p in range(2, math.isqrt(n)+1))
    limit = 101**2 + 32 + math.isqrt(128*101**2)
    disk = {(a,b) for b in range(1, math.isqrt(limit)+1) for a in range(b+1)
            if a*a + b*b <= limit and (small_prime(a*a+b*b) if a else b%4 == 3 and small_prime(b))}
    jumps = [(a,b) for a in range(-5,6) for b in range(-5,6) if 0 < a*a+b*b <= 32]
    collar = sorted((p for p in disk if sum(x*x for x in p) >= 101**2), key=lambda p: Fraction(*p))
    assert len(disk) == 693 and list(parts(disk, jumps)) == [disk] and (1,1) in disk
    assert len(collar) == 59 and collar[0] == (0,103) and collar[-1] == (72,73)
    assert all((x-a,y-b) in jumps for (a,b),(x,y) in zip(collar,collar[1:]))
    return len(disk) - len(collar)


def december32(runs):
    disk = read(ROOT / 'verification/whole32/evidence/disk.json')
    g = saved_counts('replay32.tsv')
    assert starts() == g[101**2-1] == 634
    assert g[2823061**2] == disk['primes'] == 138994660740
    n = disk['primes'] - 634
    a = runs['replay32']['rows']
    b = [r for r in read(CENSUS / 'records.json') if r['id'].startswith('replay32-')]
    assert [r['id'] for r in a] == [r['id'] for r in b] == ['replay32-'+s for s in ('warmup','run1','run2','run3')]
    detail = []
    for ordinary, weighted in zip(a, b):
        assert ordinary['seed_decimal'] == weighted['seed_decimal']
        assert ordinary['original_sha256']['samples.tiles.jsonl'] == weighted['original_sha256']['samples.tiles.jsonl']
        h = weighted['original_sha256']['source32.json']
        y = json.loads(unpack(CENSUS, h + '.census.gz'))
        s = y['summary']
        assert s['shell_primes'] == n and s['source_primes'] + 634 == disk['source_primes'] == 103711268594
        assert [s['a'],s['b']] == disk['farthest'] == [1879505,2106442] and not s['meets_outer']
        detail.append(y['timings_seconds'])
    assert [round(d['device'],3) for d in detail] == [1.648,1.648,1.648,1.647]
    assert [round(d['reducer'],3) for d in detail] == [45.543,45.397,45.481,45.412]
    assert [[round(r['measurement']['timings_seconds']['total'],3) for r in group] for group in (a,b)] == [
        [510.371, 509.587, 510.584, 510.692], [563.791, 563.102, 563.064, 563.287]]
    medians = []
    for rows, size, rates, expected in [(a,256,(272.23,0.7038967),(510.584,510.669)),
                                      (b,256+1552,(246.84,4.9712706),(563.102,563.186))]:
        for row in rows:
            m = row['measurement']
            assert m['radii'] == dict(k_sq=32, r_inner=101, r_outer=2823061, width=2822960)
            assert full(m) == 47772405 and m['verdict'] == 'MOAT'
        sec = median(r['measurement']['timings_seconds']['total'] for r in rows[1:])
        ext = median(r['external_wall_seconds'] for r in rows[1:])
        medians.append(sec)
        assert (round(sec,3), round(ext,3)) == expected
        speed, bits = n/sec/1e6, full(m)*size*8/n
        assert (round(speed,2), round(bits,7)) == rates
        print(f'Table D.6  {size} bytes/tile  {sec:.3f} s  {speed:.2f} million primes/s  {bits:.7f} bits/prime')
    assert round(100*(medians[1]/medians[0]-1),1) == 10.3


if __name__ == '__main__':
    scans = read(RELEASE / 'records.json')
    negatives = calibration(read(E / 'records.json'), scans)
    search()
    reports(negatives)
    may32()
    december32(scans)
    print('PASS  Saved measurements, five rebuilt reports and the small disk agree.')
