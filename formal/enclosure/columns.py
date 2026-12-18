"""Turn the drawing and the proper divisors into small, separately checkable statements.

Each green column supplies possible takeoffs. Each outer column has to
contain all the landings from those takeoffs. The Lean checker uses only
the decoded numbers. It knows nothing about the program that drew the map.
"""
from hashlib import sha256
from itertools import groupby
from pathlib import Path

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
INPUT = FORMAL.parent / 'verification/compare-curves/below.txt'
INTERVALS = 'acb14aff1f2939e6186fcaa9ec2cb0aea0b07dd5ab9865a19ff5d1382166298a'
FACTORS = '7603d4197298b9da1ffe1a90f6180f6211a7e3ad02719d55d88df20184342a03'
HEADER = '''
namespace TileOp.Enclosure

set_option Elab.async false
set_option maxHeartbeats 8000000
set_option maxRecDepth 8192
'''
END = '\nend TileOp.Enclosure\n'


def need(ok, why):
    if not ok:
        raise ValueError(why)


def windows(work):
    """The list in the conclusion is literal, with the same order as the input."""
    raw = INPUT.read_bytes()
    need(sha256(raw).hexdigest() == INTERVALS, 'changed intervals')
    rows = [tuple(map(int, s.split())) for s in raw.decode().splitlines()]
    need(len(rows) == len({x for x, lo, hi in rows}) == 386, 'expected one interval per column')
    s = '''import Enclosure
import TileOp.Below

/-! The 386 closed intervals in verification/compare-curves/below.txt.
    We check them as given. Their relation to the much larger line is
    a separate computation. -/
namespace TileOp.Enclosure
open Radial
set_option maxRecDepth 8192

def windows : List (Nat × Nat × Nat) :=
  [''' + ',\n   '.join('(%s,%s,%s)' % row for row in rows) + ''']

def Here (p : Point) : Prop :=
  ∃ t ∈ windows, p.1 = (t.1 : Int) ∧ (t.2.1 : Int) ≤ p.2 ∧ p.2 ≤ (t.2.2 : Int)
'''
    (work / 'Windows.lean').write_text(s + END, encoding='utf-8')


def divisors(rows, recompute=False):
    raw = (HERE / 'divisors.txt').read_bytes()
    need(sha256(raw).hexdigest() == FACTORS, 'changed divisor list')
    result = {}
    if recompute:
        from paths.verify import divisors as primes_below
        # divisors(n) supplies the ordinary primes through sqrt(n/2).
        primes = primes_below(2 * 66869528**2)
    for line, (x, inside, outside) in zip(raw.splitlines(), rows, strict=True):
        col, *ds = map(int, line.split())
        need(x == col and col not in result, 'unexpected column in divisor list')
        result[x] = ds
        if recompute:
            takeoffs = {y for lo, hi in inside for y in range(lo, hi+1)}
            gaps = (y for lo, hi in outside for y in range(lo, hi+1) if y not in takeoffs)
            for y, d in zip(gaps, ds, strict=True):
                norm = x*x + y*y
                need(d == next((p for p in primes if norm % p == 0), None),
                     f'first divisor at {(x, y)}')
    return result


def pack(values):
    """26 bits suffice for every ordinate and every factor in this file."""
    word = 0
    for n in reversed(values):
        need(0 <= n < 2**26, 'overflow packing a list')
        word = (word << 26) + n
    return hex(word)


def encoded(spans):
    return str(len(spans)) + ' ' + pack([n for seg in spans for n in seg])


def search(pairs):
    """A lookup tree on a consecutive run. The enclosing if checks its extent."""
    if len(pairs) == 1:
        return pairs[0][1]
    i = len(pairs) // 2
    return f'(bif Nat.blt x {pairs[i][0]} then {search(pairs[:i])} else {search(pairs[i:])})'


def join(names):
    if len(names) == 1:
        return names[0]
    i = len(names) // 2
    return f'(join {join(names[:i])}\n    {join(names[i:])})'


def runs(rows):
    for _, group in groupby(enumerate(rows), key=lambda r: r[1][0] - r[0]):
        yield [row for _, row in group]


def image(work, rows):
    lines = ['import Check', HEADER]
    trees = []
    for i, run in enumerate(runs(rows)):
        sections = []
        for k in range(0, len(run), 32):
            chunk = run[k:k+32]
            name = f'strip{i}_{k}'
            pairs = [(x, f'column {encoded(a)} {encoded(b)}') for x, a, b in chunk]
            lines.append(f'private def {name} (x : Nat) : Column :=\n  {search(pairs)}\n')
            sections.append((chunk[0][0], name+' x'))
        trees.append((run[0][0], run[-1][0]+1, search(sections)))
    lines.append('def atlas (x : Nat) : Column :=')
    for lo, hi, expr in trees:
        lines.append(f'  if {lo} ≤ x ∧ x < {hi} then {expr} else')
    lines += ['  blank', END]
    (work / 'Atlas.lean').write_text('\n'.join(lines), encoding='utf-8')


def block(work, subset, ds, k):
    lo, hi = subset[0][0], subset[-1][0]+1
    name, tag = f'Proof{k:03}', f'part{k}'
    lines, claims = ['import Atlas', HEADER], []
    for x, _, _ in subset:
        th = f'c{x}'
        lines.append(f'private theorem {th} : Good atlas {x} :=\n'
                     f'  admits_sound {len(ds[x])} {pack(ds[x])} (by decide +kernel)')
        claims.append(f'(one {th})')
    lines.append(f'theorem {tag} : Band atlas {lo} {hi} :=\n  {join(claims)}')
    lines.append(END)
    (work / (name+'.lean')).write_text('\n'.join(lines), encoding='utf-8')
    return name, tag


def emit(work, rows, recompute=False):
    windows(work)
    need([x for x, _, _ in rows] == sorted({x for x, _, _ in rows}), 'column order')
    ds = divisors(rows, recompute)
    image(work, rows)
    names, joins, ranges = [], [], []
    for i, group in enumerate(runs(rows)):
        lo, hi = group[0][0], group[-1][0]+1
        ranges.append((lo, hi))
        chunk = []
        for k in range(0, len(group), 48):
            name, tag = block(work, group[k:k+48], ds, len(names))
            names.append(name)
            chunk.append(tag)
        joins.append(f'private theorem range{i} : Band atlas {lo} {hi} :=\n  {join(chunk)}')
    lines = ['import '+n for n in names] + [HEADER] + joins
    lines.append('theorem checked (x : Nat) : Good atlas x := by')
    for i, (lo, hi) in enumerate(ranges):
        lines.append(f'  by_cases e{i} : {lo} ≤ x ∧ x < {hi}')
        lines.append(f'  · exact range{i} x e{i}.1 e{i}.2')
    lines += ['  apply blank_good', '  unfold atlas',
              '  rw ['+', '.join(f'if_neg e{i}' for i, _ in enumerate(ranges))+']', END]
    (work / 'Boundary.lean').write_text('\n'.join(lines), encoding='utf-8')
    return len(names)
