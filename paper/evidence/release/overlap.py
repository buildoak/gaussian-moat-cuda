"""How many *different* places did we check? Read only saved samples.

Run from any directory with Python 3.10+. A place includes the entire
annulus specification. Labels at a fixed address may change with a circle.
"""
from collections import Counter
import csv
import gzip
import hashlib
import json
from pathlib import Path


BASE = Path(__file__).resolve().parent
DATA = BASE / 'measurements'
MAY = BASE.parent / 'samples/k40-r855000001-w262144.jsonl.gz'
ORIGINAL = '603b1bbafb3a5aaaa89d5eed731e39bf328c0c582a4e7f13149a16bb26f122a4'
GEOMETRY = (40, 855_000_001, 855_262_145)


def require(test, why):
    if not test:
        raise ValueError(why)


def load(path, digest, case):
    payload = gzip.decompress(path.read_bytes())
    require(hashlib.sha256(payload).hexdigest() == digest, path.name)
    seen = {}
    for line in payload.splitlines():
        row = json.loads(line)
        require((row['k_sq'], row['r_inner'], row['r_outer']) == case, "wrong geometry")
        t = row['tile']
        q = t['i'], t['j']
        require(q not in seen, "tile sampled twice")
        seen[q] = row
    require(len(seen) == 512, "wrong sample size")
    return seen


def compare(a, b):
    common = a.keys() & b.keys()
    same = Counter()
    for key in common:
        for field in ('sample_class', 'tile', 'tileop'):
            require(a[key][field] == b[key][field], f"changed {field} at {key}")
        same[a[key]['sample_class']] += 1
    require(same == dict(high_pressure=67, axis=9, diagonal=9), "unexpected overlap")
    require(len(a.keys() | b.keys()) == 939, "unexpected union")
    print("K=40, 85 common reports agree. 67 high pressure, 9 axis, 9 diagonal.")
    print("939 distinct locations in the two samples.")
    for name, rows, expected in (('May', a, 16), ('December', b, 87)):
        xs = [i for (i, _), r in rows.items() if r['sample_class'] == 'deterministic_random']
        require(len(xs) == 87 and len(set(xs)) == expected, "changed coverage")
        print(f"{name}, 87 general selections in {expected} columns, {min(xs)} to {max(xs)}.")


def main():
    with (DATA / 'runs.csv').open(newline='') as f:
        table = list(csv.DictReader(f))
    positions = set()
    cases = set()
    runs = Counter()
    paths = set()
    count = 0
    for row in table:
        case = tuple(int(row[k]) for k in ('k_sq', 'r_inner', 'r_outer'))
        digest = row['samples_sha256']
        saved = load(DATA / (digest + '.samples.gz'), digest, case)
        positions.update((case, q) for q in saved)
        cases.add(case)
        count += len(saved)
        runs[row['verdict']] += 1
        if row['path_sha256']:
            paths.add(row['path_sha256'])
        if case == GEOMETRY:
            compare(load(MAY, ORIGINAL, case), saved)
    require(sum(int(row['k_sq']) == 40 for row in table) == 1, "K40 control")
    require((len(table), len(cases), count, len(positions)) == (29, 14, 14848, 10041),
            "release sample counts")
    require(runs == dict(MOAT=16, SPANNING=13) and len(paths) == 8, "release results")
    print("December, 29 runs on 14 annuli. 14,848 reports at 10,041 distinct locations.")
    print("13 positive runs, 8 different paths. 16 negative runs with sampled audits.")


if __name__ == '__main__':
    main()
