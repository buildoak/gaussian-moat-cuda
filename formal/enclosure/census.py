"""Propose witnesses for the 386 closed intervals in §6.19.

Census.lean checks one Lucas certificate or one proper divisor at every
position. The Python prime filter only decides which kind to propose.
"""
from __future__ import annotations

import argparse
from hashlib import sha256
from pathlib import Path
import sys

DIGEST = 'acb14aff1f2939e6186fcaa9ec2cb0aea0b07dd5ab9865a19ff5d1382166298a'
BITS = 27
FORMAL = Path(__file__).resolve().parents[1]


def emit(work: Path, formal: Path = FORMAL):
    """Write CensusData.lean. The other Lean files are independent of the proposals."""
    sys.path.insert(0, str(formal))
    from paths.verify import divisors, lucas, prime_hint, require

    raw = (formal.parent / 'verification/compare-curves/below.txt').read_bytes()
    require(sha256(raw).hexdigest() == DIGEST, 'interval list has changed')
    rows = [tuple(map(int, s.split())) for s in raw.splitlines()]
    require(len(rows) == 386, 'wrong number of intervals')
    ceiling = max(x*x + high*high for x, _, high in rows)
    trial = divisors(2 * ceiling)
    values = []
    data = []
    holes = 0
    for x, low, high in rows:
        word = 0
        hits = []
        for pos, y in enumerate(range(low, high+1)):
            n = x*x + y*y
            if prime_hint(n):
                values.append(n)
                hits.append(f"({y},p{n})")
            else:
                d = next((q for q in trial if n % q == 0), None)
                require(d is not None and 1 < d < min(n, 1 << BITS), 'bad divisor')
                word |= d << (BITS * pos)
                holes += 1
        data.append(f"(0x{word:x},[{','.join(hits)}])")
    require(len(values) == 1030 and holes == 31114, 'unexpected census')
    proposals = lucas(values)
    lines = [
        'import TileOp.TwoFarmPrime', '',
        'namespace TileOp.Enclosure', 'open Lucas', '',
        'set_option Elab.async false', 'set_option maxRecDepth 8192', ''
    ]
    for p, (a, qs) in sorted(proposals.items()):
        refs = ','.join(f"p{q}" for q in qs)
        lines.append(f"private def p{p} := TwoFarm.certifyBlock {p} {a} "
                     f"[{refs}] (by decide +kernel)")
    lines.extend(['', 'def specimens : List (Nat × List (Nat × Prime)) :=',
                  '  [' + ',\n   '.join(data) + ']', '', 'end TileOp.Enclosure', ''])
    (work / 'CensusData.lean').write_text('\n'.join(lines), encoding="utf-8")
    return len(proposals)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, required=True, help='existing work directory')
    parser.add_argument('--formal', type=Path, default=FORMAL, help='path to formal/')
    args = parser.parse_args()
    print(emit(args.out, args.formal), 'Lucas certificates including recursive factors')
