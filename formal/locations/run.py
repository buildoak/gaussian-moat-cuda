# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check Appendix C.2 in Lean, from the two source headers and the short factor list."""
from pathlib import Path
import argparse
import re
import shutil
import sys
import tempfile

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parent
sys.path.insert(0, str(FORMAL/'enclosure'))
import replay
import make
import words
import twin
import seven

ONE = ['Places', 'Screen', 'Rows', 'OneNumber']
BOTH = ['PairsLost', 'TwinFirst', 'InkSite', 'InkRoots', 'Ink', 'Still', 'Effect', 'Ring']
SIDE = ['InkEmpty', 'TwentyFour', 'SmallFarm', 'ChangedPorts', 'TwoLetters']
FIXED = ONE + BOTH + SIDE + ['Count', 'EveryRow', 'Factors', 'Conclusion', 'Controls']
IMPORTS = re.compile(replay.MODULE.pattern + '|' + '|'.join(FIXED) +
                     r'|Twin[A-Za-z]*|Table|Word[A-Za-z]+|Numbers[0-9]{2}|Farm[A-Za-z]*|ReadSeven')


def run(work, mode, sources):
    def copy(names):
        for name in names:
            shutil.copyfile(HERE/(name+'.lean'), work/(name+'.lean'))

    def imports(name, deps):
        (work/(name+'.lean')).write_text(''.join('import '+s+'\n' for s in deps),
                                         encoding='utf-8')

    table = words.emit(work, FORMAL)
    root = 'Table'
    if mode != 'table':
        copy(ONE)
        root = 'OneNumber'
    if mode in ('letters','all'):
        copy(BOTH+SIDE)
        print('Certificates for the second drawing', twin.emit(work, FORMAL), flush=True)
        print('Certificates for the two smaller farms', seven.emit(work, FORMAL), flush=True)
        imports('Controls', ['Ring','InkEmpty','ReadSeven'])
        root = 'Controls'
    if mode in ('numbers','all'):
        copy(['Count'])
        make.emit(work, FORMAL, table)
        root = 'Count'
    if mode == 'all':
        imports('Conclusion', ['Count','Controls'])
        root = 'Conclusion'
    order = replay.prepare(work, root, IMPORTS)
    if sources:
        print('Generated and read back the data. No Lean proof checked.')
        return
    replay.verify(work, order, 'The second witness')
    print('PASS All 262,144 entries are positive.')
    if mode != 'table':
        print('PASS Exactly two positions for 731188657998898037 in the octant.')
    if mode in ('letters','all'):
        print('PASS Admit just those two dots. 205 additional pairs. All ideal letters unchanged.')
        print('PASS At side 24 exactly two letters change if earlier checks pass. No ports move.')
        print('PASS All four smaller letters, their jump counts and the five changes of byte.')
        print('PASS No other side puts both primes on strips of one farm while hiding Z.')
    if mode in ('numbers','all'):
        print('PASS 1,595 given integers, 2,644 sites. Repeat base 2 in slot 70,807.')
        print('     Exactly two of those sites change. No assumption of a complete list.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out', type=Path, help='new output directory outside the repository')
    parser.add_argument('--sources', action='store_true', help='generate only, requires --out')
    group = parser.add_mutually_exclusive_group()
    for name, desc in [('table','only the word table and positive-base argument'),
                       ('one','the table and the two positions in the octant'),
                       ('letters','both drawings, the pairs and the packed letters'),
                       ('numbers','the table and all the numbers in the supplied list')]:
        group.add_argument('--'+name, dest='mode', action='store_const', const=name, help=desc)
    parser.set_defaults(mode='all')
    arg = parser.parse_args()
    if arg.out:
        dest = arg.out.resolve()
        replay.require(not dest.is_relative_to(FORMAL.parent),'save outside the repository')
        dest.mkdir(exist_ok=False, parents=True)
        run(dest, arg.mode, arg.sources)
    elif arg.sources:
        parser.error('--sources needs --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-numbers-') as tmp:
            run(Path(tmp).resolve(), arg.mode, False)
