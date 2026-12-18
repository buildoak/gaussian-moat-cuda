"""Suggest the splits, Lucas certificates and strong-test inputs for Appendix C.2."""
from __future__ import annotations

from hashlib import sha256
from math import prod, isqrt
from pathlib import Path
from collections import Counter
import re

from paths.verify import lucas, require, balanced

FACTORS = '3f2236bb247fb2d88e2dc21e8fd017cc53bc3b071a18030e9dcd4db901398763'
LOW = 855000001**2
END = 855262145**2 + 1
SPECIAL = 731188657998898037


def split(p):
    # A hint for the kernel, checked by squaring and adding.
    for k in range(2, p):
        x = pow(k, (p-1)//4, p)
        if x*x % p == p-1:
            break
    a, b = p, x
    while b*b > p:
        a, b = b, a % b
    c = isqrt(p - b*b)
    require(c*c+b*b == p, 'incomplete split')
    return f'({b},{c})'


def key(n):
    for mult in [0x45d9f3b3335b369, 0x3335b36945d9f3b]:
        n = (n ^ n >> 32) * mult % 2**64
    return (n ^ n >> 32) % 262144


def power(n):
    s = ((n-1) & (1-n)).bit_length()-1
    return (n-1) >> s, s


def mult(row):
    return 0 if any(p % 4 == 3 for p in row) else 2**(len(row)-1)


def fill(core, name, body):
    path = core/(name+'.lean')
    require(not path.exists(), 'overwriting ' + name)
    path.write_text('\n'.join(body)+'\n',encoding='utf-8')
    return path


def pre(*imports):
    return ['import '+k for k in imports] + [
        '', 'namespace TileOp.Landings', 'open Radial',
        'set_option maxRecDepth 8192', 'set_option Elab.async false', '']


def theory(work, rows):
    factors = lucas(sorted({p for row in rows for p in row}))
    lines = pre('TileOp.PrimeCertificate')
    for n, (a, ps) in sorted(factors.items()):
        args = ','.join(f'⟨{p},fac{p}⟩' for p in ps)
        lines += [f'theorem fac{n} : IsPrime {n} := Lucas.check_sound {n} {a} '
                  f'[{args}] (by decide +kernel)']
    fill(work,'Factors',lines+['','end TileOp.Landings'])
    print(len(factors),'recursive Lucas certificates',flush=True)


def join(names):
    return balanced(names, lambda a,b: f'(add {a} {b} (by decide))')


def one(name, lo, hi, row, table):
    n, k = prod(row), mult(row)
    d, s = power(n)
    a = table[key(n)]
    counts = '1 0 0' if k == 0 else '0 1 0' if k == 2 else '0 0 1'
    proof = 'missing' if k == 0 else f'present (b:={int(k==2)}) (c:={int(k==4)})'
    ps = ','.join(f'⟨{p},fac{p}⟩' for p in row)
    body = [f'theorem {name} : Batch witnesses {lo} {hi} [({n},{k})] {counts} :=',
            f'  {proof} (tested (n:={n}) (d:={d}) (s:={s}) (a:={a})',
            f'    [{ps}] (by decide +kernel)',
            f'    rfl {row[0]} (by decide) (by decide +kernel))']
    if k == 0:
        p = next(p for p in row if p%4 == 3)
        body.append(f'    (by decide) {p} fac{p} (by decide)')
    else:
        points = [split(p) for p in row]
        body += [f'    (by decide) {points[0]} [{",".join(points[1:])}] (by',
                 '      simp only [List.mem_cons, List.not_mem_nil, or_false]',
                 '      rintro z (' + ' | '.join('rfl' for _ in row) + ')']
        body += [f'      · exact fac{p}' for p in row]
        body[-1] += ') rfl (by decide +kernel) (by decide)'
    return body+['']


def totals(rows):
    counts = Counter(map(mult,rows))
    return ' '.join(str(counts[n]) for n in (0,2,4))


def emit(work, formal, table):
    raw = (formal.parent/'paper/evidence/witness-table/k40-factors.txt').read_bytes()
    require(sha256(raw).hexdigest() == FACTORS, 'wrong product list')
    rows = [tuple(map(int, l.split())) for l in raw.splitlines()]
    ns = [prod(row) for row in rows]
    require(len(ns)==1595 and totals(rows)=='282 1304 9', 'wrong counts')
    require(ns == sorted(set(ns)) and ns[0]>=LOW and ns[-1]<END, 'order')
    require(all(len(r) in (2,3) and min(r) > 10000 and sorted(set(r)) == list(r)
                for r in rows), 'malformed row')
    require([n for n in ns if key(n)==70807]==[SPECIAL], 'key collision')
    theory(work, rows)
    bounds = [LOW]+ns[1:]+[END]
    modules, proofs, lists, inputs, cases, labels = [], [], [], [], [], []
    for start in range(0,len(rows),40):
        stop = min(len(rows),start+40)
        tag = f'{start//40:02}'
        lines = pre('Rows','Table','Factors')
        names, entries = [], []
        for i in range(start,stop):
            names.append('row'+str(i))
            entries.append(f'({ns[i]},{mult(rows[i])})')
            lines += one(names[-1], bounds[i], bounds[i+1], rows[i], table)
        modules.append('Numbers'+tag)
        lists.append('entries'+tag)
        proofs.append('proof'+tag)
        lines += [f'def {lists[-1]} : List Entry :=', '  ['+',\n   '.join(entries)+']','',
                  f'theorem {proofs[-1]} : Batch witnesses {bounds[start]} {bounds[stop]} '
                  f'{lists[-1]} {totals(rows[start:stop])} :=', '  '+join(names), '',
                  'end TileOp.Landings']
        path = fill(work, modules[-1], lines)
        # Extract the inputs from the generated text on disk, independent
        # of the algebraic and arithmetic checks in Lean.
        code = path.read_text(encoding='utf-8')
        cases += [(int(n),int(k)) for n,k in re.findall(r'^   ?\[?\((\d+),([024])\)',code,re.M)]
        inputs += [tuple(map(int,re.findall(r'⟨(\d+),fac',line)))
                   for line in code.splitlines() if line.startswith('    [⟨')]
        labels += [tuple(map(int,m)) for m in re.findall(
            r'tested \(n:=(\d+)\) \(d:=(\d+)\) \(s:=(\d+)\) \(a:=(\d+)\)',code)]
    require(inputs==rows, 'factor readback')
    require(cases==[(prod(row),mult(row)) for row in rows], 'multiplicity readback')
    require(labels==[(n,*power(n),table[key(n)]) for n in ns], 'arithmetic readback')
    print('Read back all 1,595 rows and their proposed tests.',flush=True)
    lines = pre(*modules)
    lines += ['def entries : List Entry :=',
              '  '+balanced(lists, lambda a,b: f'({a} ++ {b})'), '',
              f'theorem on_paper : Batch witnesses {LOW} {END} entries 282 1304 9 :=',
              '  '+join(proofs),'', 'end TileOp.Landings']
    fill(work,'EveryRow',lines)
