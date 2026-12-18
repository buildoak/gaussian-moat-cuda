# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Move the two ends farther away from Z. How much did that one prime buy us?"""

import argparse
from dataclasses import dataclass
from pathlib import Path
import re
import shutil
import tempfile

from step49 import HERE, FORMAL, Z, data, sheets, require, MODULE, replay

A, B = (444, 60010405), (442, 60010533)
U, V = (497, 60010428), (497, 60010432)
MODULES = r'Counter|Bend(?:34|42)(?:Walk|Check|Parts|Book|Sheets|Page[1-6])?'
IMPORTS = re.compile(rf'{MODULE.pattern}|{MODULES}')


@dataclass(frozen=True)
class Case:
    length: int
    erased: bool
    candidates: int
    sites: int
    width: int
    cut: int
    takeoff: tuple
    landing: tuple
    approaches: int
    finishes: int

    @property
    def name(self):
        return f'Bend{self.length}'

    @property
    def walks(self):
        return self.approaches * self.finishes


PRESENT = Case(34, False, 1229, 73, 459, 15, Z, (449, 60010454), 48, 1616)
MISSING = Case(42, True, 1608, 58, 497, 16, U, V, 20, 160)


def specialize(work, case, proposals):
    """Reuse the 49-jump argument. Supply the instance constants as literals.

    The emitted data are in exactly the format of step49.py. Do not
    substitute numbers into the data. Only change the module names there.
    Counter.lean gives the statements with the actual endpoints, number of
    jumps, and permitted landings, independently of these substitutions.
    """
    name = case.name
    for src in sorted(proposals.glob('Step49*.lean')):
        body = src.read_text(encoding='utf-8').replace('Step49', name)
        (work / src.name.replace('Step49', name)).write_text(body, encoding='utf-8')

    values = {
        49: case.length,
        50: case.length + 1,
        497: case.width,
        29: case.cut,
        30: case.cut + 1,
        19: case.length - case.cut - 1,
        640: case.approaches,
        480: case.finishes,
        307200: case.walks,
        73: case.sites,
    }
    for part in ['Walk', 'Check', '', 'Screen']:
        body = (HERE / f'Step49{part}.lean').read_text(encoding='utf-8')
        # Only the two halves of a walk are needed. No display or colours.
        if part == 'Screen':
            body = body.split('/-! ## Number the screen')[0] + 'end TileOp.Step49.Screen\n'
            body = re.sub(r'theorem bands :.*?(?=theorem distinct)', '', body, flags=re.S)
            body = body.replace('.Screen', '.Parts')
            # The predecessor argument works at every sheet, including D
            # beyond the compulsory jump.
            body = body.replace('(bound : i ≤ 29)', '(bound : i ≤ 49)')
            body = body.replace('private theorem', 'theorem')
            part = 'Parts'
        if part == '':
            body = body.split('/-- Use one such walk')[0] + 'end TileOp.Step49\n'
            body = body.replace('private theorem known', 'theorem known')
        body = re.sub(r'/-(?:!|-).*?-/\n+', '', body, flags=re.S)
        body = body.replace('Step49', name).replace('jump30', 'required')
        body = re.sub(r'\b\d+\b', lambda m: str(values.get(int(m[0]), m[0])), body)
        if part == 'Walk':
            body = re.sub(
                r'^def ([PQUV]) : Point := .*$',
                lambda m: (
                    f'def {m[1]} : Point := '
                    + str(dict(P=A, Q=B, U=case.takeoff, V=case.landing)[m[1]])
                ),
                body,
                flags=re.M,
            )
            body = body.replace(
                'def Allowed',
                'abbrev blocked (p : Point) := '
                + str(case.erased).lower()
                + ' = true ∧ p = Z\n\ndef Allowed',
            )
        if part == '':
            body = re.sub(r'(\[\d+\]\? = some )\(\d+,60010428\)', r'\1U', body)
            body = re.sub(r'(\[\d+\]\? = some )\(\d+,60010432\)', r'\1V', body)
        body = body.replace('p ≠ Z', '¬ blocked p').replace('z ≠ Z', '¬ blocked z')
        body = body.replace('q = Z ∨ Next', 'blocked q ∨ Next')
        header = f'-- {name}. The proof is specialized from the 49-jump example.\n'
        (work / f'{name}{part}.lean').write_text(header + body, encoding='utf-8')


def generate(work):
    for case in (PRESENT, MISSING):
        print(case.name, 'without Z' if case.erased else 'with Z', flush=True)
        with tempfile.TemporaryDirectory(prefix='sheets-', dir=work) as folder:
            sub = Path(folder)
            data(
                sub,
                *sheets(
                    A,
                    B,
                    Z if case.erased else None,
                    case.length,
                    case.candidates,
                    case.walks,
                    case.sites,
                    case.cut,
                ),
            )
            specialize(work, case, sub)
    shutil.copyfile(HERE / 'Counter.lean', work / 'Counter.lean')


def run(work, sources):
    generate(work)
    order = replay.prepare(work, 'Counter', IMPORTS)
    if sources:
        print('Source generation and readback only. No Lean proof checked.')
        return
    replay.verify(work, order, 'The longer piece')
    print('PASS A to B costs 34 jumps, 77,568 ways. Without Z it costs 42 jumps, 3,200 ways.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, help='keep the proof in a new directory')
    parser.add_argument('--sources', action='store_true', help='generate only, requires --out')
    args = parser.parse_args()
    if args.out:
        folder = args.out.resolve()
        require(not folder.is_relative_to(FORMAL.parent), 'save outside the repository')
        folder.mkdir(exist_ok=False, parents=True)
        run(folder, args.sources)
    elif args.sources:
        parser.error('--sources requires --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-pieces-') as tmp:
            run(Path(tmp).resolve(), False)
