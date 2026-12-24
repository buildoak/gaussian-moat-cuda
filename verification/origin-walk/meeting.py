"""Do the two computations meet? Compare the records, without redoing the walks.

See verify.py for membership and paper/evidence/supplement/ for sweep records.
A retained site can be composite. The walk on primes must reach the bound.
"""
from hashlib import sha256
import json
from math import isqrt
from pathlib import Path

from verify import require, TARGETS, unpack

HERE = Path(__file__).resolve().parent
EVIDENCE = HERE.parents[1] / 'paper/evidence/supplement/sweeps'


def upper(k, scan):
    """The first outer mark is at ceil((outer - sqrt(k)) ** 2)."""
    require(scan['k_sq'] == k and scan['scope'] == 'FULL', 'wrong search')
    r, R = scan['inner'], scan['outer']
    require(1 < r < R and (R-r)**2 > 4*k, 'bad radii')
    first = R*R + k - isqrt(4*R*R*k)
    t = scan['max_inner_connected_norm_sq']
    require(t == sum(z*z for z in scan['farthest']) and t >= r*r, 'bad maximum')
    require(t < first, 'a retained component reaches the outer collar')
    require(scan['result'] == 'NO_CROSSING_IN_SUPERGRAPH', 'no exclusion')
    return t, first


def compare(k, scan, walk):
    tip, n, _ = TARGETS[k]
    top, first = upper(k, scan)
    require(walk['k'] == k and walk['end'] == list(tip), 'wrong destination')
    require(n == sum(z*z for z in tip) == top, 'bounds do not meet')
    require(scan['farthest'] == walk['end'], 'different points at this norm')
    return first - top


def main():
    print("What if we let the impala start anywhere in the inner collar?")
    hashes = {name: h for h, name in
              (s.split() for s in (EVIDENCE/'SHA256SUMS').read_text().splitlines())}
    for k, name in ((34, 'tip34.json'), (36, 'wide36.json')):
        blob = (EVIDENCE/name).read_bytes()
        require(sha256(blob).hexdigest() == hashes[name], 'changed record')
        doc = json.loads(blob)
        scan = doc['record'] if k == 34 else doc
        walk = json.loads((HERE/f'k{k}.json').read_bytes())
        data = unpack(HERE/f'k{k}.steps.gz')
        require(sha256(data).hexdigest() == walk['sha256'], 'different jump file')
        require(len(data) == walk['facts']['jumps'], 'wrong length')
        margin = compare(k, scan, walk)
        print(f"K = {k}, width {scan['outer']-scan['inner']:,}. "
              f"The walk and the sweep both give {tuple(walk['end'])}.")
        print(f"The first outer mark is {margin:,} higher in squared norm.")
    print("This compares records. Check the jumps with verify.py --k 34 and verify.py --k 36. "
          "The upper bounds depend on the complete sweeps.")


if __name__ == '__main__':
    main()
