"""Generate the two side-24 drawings for ReadSeven.lean.

Start with the same grid as in the paper. The first pass proposes any
site passing Fermat at base two. Lean checks *all* sites in each halo and
a Lucas certificate for every proposed prime. It also checks the proposed
components and ports, then reads the four resulting packets.
"""
import ast
from pathlib import Path
import re
import shutil
import sys

FARMS = [('first', 'farm', (175926686, 836802521)),
         ('second', 'secondFarm', (280907479, 807638314))]
HEADER = ['', 'namespace TileOp.Landings.Side', 'open Radial', '',
          'set_option Elab.async false', 'set_option maxRecDepth 8192', '']


def norm(z):
    x, y = z
    return x*x + y*y


def halo(z):
    a, b = (q - q % 24 for q in z)
    return [(x, y) for y in range(b-6, b+31) for x in range(a-6, a+31)]


def propose(z):
    added = [p for p in halo(z) if pow(2, norm(p)-1, norm(p)) == 1]
    return [p for p in added if p != z], added


def write(work, module, lines):
    path = work / (module + '.lean')
    path.write_text('\n'.join(lines + ['', 'end TileOp.Landings.Side', '']), encoding='utf-8')
    return path.read_text(encoding='utf-8')


def lists(work, v, tables):
    lines = ['import FarmScan', *HEADER]
    for name, (old, added) in tables.items():
        for suffix, points in [('Prime', old), ('Added', added)]:
            lines += [f'def {name}{suffix} : List Point :=',
                      '  ' + v.literal([str(p) for p in points], 3), '']
    text = write(work, 'FarmData', lines)
    read = [ast.literal_eval(s) for s in re.findall(r'List Point :=\s*(\[.*?\])', text, re.S)]
    v.require(read == [ps for pair in tables.values() for ps in pair], 'halo points readback')


def prime_proofs(work, v, tables):
    certs = v.lucas([norm(p) for ps, _ in tables.values() for p in ps])
    lines = ['import FarmData', *HEADER, 'open Lucas', '']
    for p, (a, factors) in sorted(certs.items()):
        args = ', '.join(f'p{q}' for q in factors)
        lines.append(f'private def p{p} := Lucas.certify {p} {a} [{args}] rfl')
    for name, (points, _) in tables.items():
        lines += ['', f'private def {name}Proofs : List Prime :=',
                  '  ' + v.literal([f'p{norm(p)}' for p in points], 4), '',
                  f'theorem {name}_real {{p : Point}} (h : p ∈ {name}Prime) : GPrime p :=',
                  f'  Twin.match_dots {name}Prime {name}Proofs (by decide +kernel) h']
    text = write(work, 'FarmPrimes', lines)
    read = [list(map(int, re.findall(r'p(\d+)', s))) for s in
            re.findall(r'List Prime :=\s*(\[.*?\])', text, re.S)]
    v.require(read == [[norm(p) for p in ps] for ps, _ in tables.values()],
              'prime certificate order')
    return len(certs)


def coverage(work, v):
    lines = ['import FarmPrimes', *HEADER]
    for name, tile, _ in FARMS:
        rows = []
        for j in range(37):
            proof = f'{name}Row{j}'
            lines += [f'private theorem {proof} : Covered {tile} {name}Added {37*j} 37 :=',
                      '  by unfold Covered; decide +kernel']
            rows.append(proof)
        whole = v.balanced(rows, lambda a, b: f'(Covered.join {a} {b})')
        lines += ['', f'theorem {name}_inventory : Inventory {tile} {name}Prime {name}Added where',
                  '  left := by decide', f'  primes := fun _ h => {name}_real h',
                  '  keep := by decide +kernel', '  positions := by decide +kernel',
                  '  covered := by', '    have allRows := ' + whole, '    exact allRows', '']
    text = write(work, 'FarmRows', lines)
    origins = [int(i) for i in re.findall(r'Added (\d+) 37 :=', text)]
    v.require(origins == list(range(0, 37*37, 37))*2, 'halo row readback')


def components(ps, key):
    """Start each component at its least site, then follow a spanning tree."""
    ordered = sorted(ps, key=key)
    left = set(ordered)
    groups = []
    for start in ordered:
        if start not in left:
            continue
        left.remove(start)
        group = [start]
        for x, y in group:
            for u, v in ordered:
                if (u, v) in left and (x-u)**2 + (y-v)**2 <= 40:
                    left.remove((u, v))
                    group.append((u, v))
        groups.append(group)
    return groups


def partitions(z, ps):
    x, y = (q - q % 24 for q in z)
    all_groups = components(ps, lambda p: p[::-1])
    strips, visible = [], set()
    for axis, edge in ((1, y), (1, y+24), (0, x), (0, x+24)):
        strip = [p for p in ps if abs(p[axis]-edge) <= 6]
        visible.update(strip)
        strips.append(components(strip, lambda p: (p[1-axis], p[axis]-edge)))
    saved = [ps.index(g[0]) for g in all_groups if not visible.isdisjoint(g)]
    return [all_groups] + strips + [saved]


def plans(work, v, tables):
    def encode(groups):
        return '[' + ',\n      '.join(v.literal(list(map(str, g)), 3) for g in groups) + ']'

    for name, tile, z in FARMS:
        lines = ['import FarmRows', 'import FarmPlan', *HEADER, 'set_option maxHeartbeats 2000000', '']
        expected = []
        for kind, points in zip(['Prime', 'Added'], tables[name]):
            old = kind == 'Prime'
            title = name + kind
            plan = title + 'Plan'
            blocks = partitions(z, points)
            expected.extend(blocks)
            lines += [f'def {plan} : Plan where', f'  tile := {tile}', f'  points := {title}',
                      '  groups := ' + encode(blocks[0]), '  ports']
            for face, gs in zip(['bottom', 'top', 'left', 'right'], blocks[1:5]):
                lines.append(f'    | .{face} => ' + encode(gs))
            predicate = 'GPrime' if old else 'wrong'
            proof = 'before' if old else 'after'
            lines += ['  saved := ' + repr(blocks[-1]), '',
                      f'theorem {title}_checked : {plan}.Checked {predicate} where',
                      f'  halo := fun _ => {name}_inventory.{proof}',
                      '  ordered := by decide +kernel',
                      '  indices := by decide +kernel',
                      '  components := Worked.certify_jumps (by decide +kernel)',
                      '  least := by decide +kernel',
                      '  faces := by intro f; cases f <;> exact Worked.certify_jumps (by decide +kernel)',
                      '  unmarked := by unfold Annulus.innerTest Annulus.outerTest; decide +kernel',
                      '  keep := by decide +kernel',
                      '  used := by decide +kernel', '']
        text = write(work, 'Farm' + name.title(), lines)
        decoded = [ast.literal_eval(s) for s in re.findall(
            r'(?:groups :=|saved :=|=>) (\[[\d,() \n\[\]]*\])', text)]
        v.require(decoded == expected, 'groups, ports and retained roots readback')


def emit(work: Path, formal: Path):
    sys.path.insert(0, str(formal))
    from paths import verify as v
    for stem in ['FarmScan', 'FarmSieve', 'FarmPlan', 'FarmRounds', 'ReadSeven']:
        shutil.copyfile(Path(__file__).with_name(stem + '.lean'), work / (stem + '.lean'))
    tables = {name: propose(z) for name, _, z in FARMS}
    v.require([(len(a), len(b)) for a, b in tables.values()] == [(35, 36), (49, 50)],
              'unexpected Fermat survivors')
    lists(work, v, tables)
    count = prime_proofs(work, v, tables)
    coverage(work, v)
    plans(work, v, tables)
    return count
