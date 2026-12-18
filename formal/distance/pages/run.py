# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Prove the four minima in Appendix D.4 with Lean's kernel.

The smaller check in the parent directory runs compiled Lean. This
one asks the kernel to check both tables of prices, all omissions,
the primality proofs on the two walks, and the optimality claims.
"""
from pathlib import Path
import argparse
import re
import shutil
import tempfile

import generate
from draw import FORMAL, HERE, books, divisors, drawings, splice
from check import MODULE, require
import replay

LOCAL = ['Cover','Book','Five','Segment','Meetings']
SHARED = ['Enclosure','Defence','Gradient']
SHEETS = ['Catalog','Squares','NoShorter']
NAMES = '|'.join(LOCAL+SHARED+SHEETS)
IMPORTS = re.compile(rf'{MODULE.pattern}|{NAMES}|Strip\d{{3}}|Splice(?:Shared|Primes\d+|Data|Part\d+|Result)')


def paths(work):
    """Same two coordinate lists as the splice proof. Audit every named
    declaration here, including the ones that the original proof prints."""
    old,direct = splice.inputs()
    tiles = splice.chain()
    for name,src in splice.sources(old,direct,tiles):
        if name.startswith('TileOp.'):
            continue  # replay.prepare handles all dependencies from source
        if name=='SpliceResult':
            lines = [s for s in src.splitlines() if s.startswith('#print axioms ')]
            require(len(lines)==len(splice.CLAIMS),'changed proof of the two walks')
            src = re.sub(r'^#print axioms .*\n?', '', src, flags=re.M)
        (work/(name+'.lean')).write_text(src,encoding='utf-8')
    raw = splice.read_back(work,old,direct,tiles)
    (work/'splice.csv').write_bytes(raw)
    print('Spliced coordinates SHA-256',splice.SPLICE_DIGEST,flush=True)


def copy_proofs(work,parts):
    for s in SHARED:
        sub = 'price/' if s=='Gradient' else ''
        shutil.copyfile(FORMAL/'enclosure'/sub/(s+'.lean'),work/(s+'.lean'))
    for s in parts:
        shutil.copyfile(HERE/(s+'.lean'),work/(s+'.lean'))


def proposed(work,one,two,before,after,gaps,lower):
    copy_proofs(work,LOCAL[:2] if lower else LOCAL)
    generate.picture(work,one,two)
    generate.catalog(work,before,after)
    names = generate.all_columns(work,gaps)
    generate.read_back(work,before,after,gaps,names)
    if not lower:
        paths(work)
    return replay.prepare(work,'NoShorter' if lower else 'Meetings',IMPORTS)


def run(work,args):
    if args.five:
        copy_proofs(work,LOCAL[:3])
        order = replay.prepare(work,'Five',IMPORTS)
        replay.verify(work,order,'Five sites')
        print('PASS The jump above Y, three omissions and four bad submissions.')
        return
    one,two = drawings()
    old,new,gaps = books(one,two,divisors(work,two))
    if args.numbers:
        print('Arithmetic and label checks only. No Lean proof checked.')
        return
    order = proposed(work,one,two,old,new,gaps,args.lower)
    if args.sources:
        print('Proposed sources read back. No Lean proof checked.')
        return
    replay.verify(work,order,'The two drawings')
    if args.lower:
        print('Lower bounds proved. Walk construction skipped.')
    else:
        print('PASS 10,332 and 9,756 jumps. Between meetings, 753 and 177.')
        print('All 1,426 arrival times from Y onwards change by 576.')


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,help='keep the work in a new directory')
    part = parser.add_mutually_exclusive_group()
    part.add_argument('--lower',action='store_true',help='only prove the two lower bounds')
    part.add_argument('--five',action='store_true',help='only check the five sites starting at Y')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--sources',action='store_true',help='generate the proof without running Lean')
    mode.add_argument('--numbers',action='store_true',help='check only the proposed price tables')
    args = parser.parse_args()
    if args.five and (args.sources or args.numbers):
        parser.error('--five is a separate proof and always runs Lean')
    if args.out:
        dest = args.out.resolve()
        require(not dest.is_relative_to(FORMAL.parent),'save outside the source tree')
        dest.mkdir(parents=True,exist_ok=False)
        run(dest,args)
    elif args.sources:
        parser.error('--sources needs --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-crossing-') as tmp:
            run(Path(tmp).resolve(),args)
