# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Why does the walk in the first two columns have to go as far as x = 450?"""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import shutil
import sys
import tempfile

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
DATA = FORMAL.parent / 'paper' / 'evidence' / 'columns'
sys.path[:0] = [str(FORMAL), str(FORMAL / 'enclosure')]
from check import MODULE, require
from paths import verify
import replay

IMPORTS = re.compile(rf'{MODULE.pattern}|ThinData|ThinBand|Fence')
HASHES = {
    'boundary.json': '09c9a088ec24e1eea7632f8b308a9a2aee2df52aaa21f0b231bbc3f44e6febbd',
    'divisors.txt': 'c90c1752f317b96d105e6e30706b953c21a61958478a06c5b44359f9a61a6b35',
    'neighborhood.txt': '05439771d11848fe629af9c1b098ff7fdcf393bb904bbe9a6f39ba73a24e90e8',
}
BASE = 60010407
PRIMES = {'P': (449,60010446), 'Z': (450,60010451), 'Q': (449,60010454)}


def read(name):
    data = (DATA / name).read_bytes()
    require(sha256(data).hexdigest() == HASHES[name], 'unexpected file ' + name)
    return data.decode('ascii')


def pack(values, bits):
    require(all(0 <= a < 1 << bits for a in values), 'word outside its field')
    return hex(sum(a << (bits*i) for i, a in enumerate(values)))


def unpack(word, bits, count):
    n = int(word,16)
    require(n >> (count*bits) == 0, 'extra bits')
    return [(n >> (bits*i)) % (1 << bits) for i in range(count)]


def columns():
    top = json.loads(read('boundary.json'))
    a, b = top['A'], top['B']
    ds = [list(map(int,line.split())) for line in read('divisors.txt').splitlines()]
    require(len(a) == len(b) == len(ds) == 451, 'column count')
    bands = []
    for x, (lo,hi,line) in enumerate(zip(a,b,ds,strict=True)):
        require(line[0] == x and BASE <= lo <= hi < BASE+64, 'column limits')
        row = line[1:]
        if x == 450:
            require(lo < PRIMES['Z'][1] <= hi, 'position of the gap')
            row.insert(PRIMES['Z'][1]-lo-1, 0)
        require(len(row) == hi-lo, 'missing divisor')
        bands.append(row)
    require(sum(map(len,bands)) == 4112, 'border size')
    patch = []
    rows = read('neighborhood.txt').splitlines()
    for x, raw in zip(range(444,451),rows,strict=True):
        i, *row = map(int,raw.split())
        require(x == i and len(row) == 13, 'shape of the last disk')
        patch.extend(row)
    return a, b, bands, patch


def readback(text, a, b, bands, patch):
    """The low bits of each word are the first site or column."""
    def number(name):
        matched = re.search(rf'^def {name} : Nat := (0x[0-9a-f]+)$',text,re.M)
        require(matched, 'number missing ' + name)
        return matched[1]
    for name, values in [('bottom',a), ('top',b)]:
        require([BASE+d for d in unpack(number(name),6,451)] == values, name)
    rows = text.split('def proofs : List Nat :=\n',1)[1].split(']',1)[0]
    tokens = re.findall(r'0x[0-9a-f]+', rows)
    require([[*unpack(w,26,len(row))] for w, row in zip(tokens,bands,strict=True)] == bands,
            'border divisors')
    require(unpack(number('patch'),26,91) == patch, 'disk divisors')


def generate(work):
    a, b, bands, patch = columns()
    data = ['import TileOp.Walk', '', 'namespace TileOp.Thin', 'open Radial Lucas', '',
            '-- Six bits per column. Subtract 60,010,407 from each height before packing.',
            'def bottom : Nat := '+pack([h-BASE for h in a],6),
            'def top : Nat := '+pack([h-BASE for h in b],6),
            '', '-- One word per column. 26 bits per divisor, from bottom to top.',
            'def proofs : List Nat :=', '  ['+',\n   '.join(pack(w,26) for w in bands)+']',
            '', '-- The seven columns of the disk, 13 rows each.',
            'def patch : Nat := '+pack(patch,26),
            '', 'set_option maxRecDepth 4096', '']
    values = {k: x*x + y*y for k, (x,y) in PRIMES.items()}
    certs = verify.lucas(list(values.values()))
    for n, (w, fs) in sorted(certs.items()):
        args = ', '.join(f'p{q}' for q in fs)
        data.append(f'private def p{n} := certify {n} {w} [{args}] rfl')
    for key, point in PRIMES.items():
        data.extend(['', f'def {key} : Point := {point}',
                     f'theorem prime{key} : GPrime {key} :=',
                     f'  .inl ⟨by decide,by decide,p{values[key]}.certified⟩'])
    data.extend(['', 'end TileOp.Thin', ''])
    src = work / 'ThinData.lean'
    src.write_text('\n'.join(data),encoding='utf-8')
    readback(src.read_text(encoding='utf-8'),a,b,bands,patch)
    print('451 pairs of heights, 4,112 border positions and the last disk.',flush=True)
    print('Lucas certificates', len(certs),flush=True)


def run(work, sources):
    generate(work)
    for name in ['ThinBand.lean', 'Fence.lean']:
        shutil.copyfile(HERE / name, work / name)
    order = replay.prepare(work,'Fence',IMPORTS)
    if sources:
        print('Source generation and readback only. No Lean proof checked.')
        return
    replay.verify(work,order,'The compulsory jumps')
    print('PASS No crossing at x ≤ 449. At x ≤ 450 every crossing walk uses P, Z, Q in order.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,help='save the proof in a new directory')
    parser.add_argument('--sources',action='store_true',help='generate only, requires --out')
    arg = parser.parse_args()
    if arg.out:
        dst = arg.out.resolve()
        require(not dst.is_relative_to(FORMAL.parent),'save outside the repository')
        dst.mkdir(exist_ok=False,parents=True)
        run(dst,arg.sources)
    elif arg.sources:
        parser.error('--sources requires --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-thin-') as folder:
            run(Path(folder).resolve(), False)
