# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Prove the separated crossing in §6.8, without running a GPU or a compiled Lean checker."""
from pathlib import Path
import argparse
import re
import shutil
import tempfile

import generate
import steps
from witness import HERE, FORMAL, divide, picture
from check import MODULE, require
from paths import verify as walks
import replay

PATH = '85c874da5c9fa858aa7765d1335bc46bb5694134ff5b63be66b8ff390b389779'
COORDINATES = '8d2667960107d65d5d897fac7b7942a05d7d10c06322f0890c34315493d09d37'
LOCAL = ['Axis','Shore','Land','Pairs']
SHARED = ['Enclosure','Defence','Dilation']
SHEETS = ['Picture','EdgeChecks']
ROUTE = ['Shared','Crossing','Positions','Tally','Across','Last','Meeting',
         'ToAxis','ToFork','Reflected','Turn','Pebble','Bridge','Two','Road']
NAMES = '|'.join(LOCAL+SHARED+SHEETS+ROUTE)
IMPORTS = re.compile(rf'{MODULE.pattern}|{NAMES}|(?:Sheet|Bank)\d{{6}}|(?:Piece|Road)\d+')


def copy(work,names):
    for name in names:
        shutil.copyfile(HERE/(name+'.lean'),work/(name+'.lean'))


def last(work):
    copy(work,['Pebble','Turn','Last'])
    steps.end(work)


def crossing(work):
    r = walks.read_route(*walks.witness(PATH))
    require(r.geometry=='36 66869528 66935064' and len(r.points)==62636,'wrong route')
    require(len(set(r.values))==62636,'repeated norm')
    print('Preparing Lucas certificates for all 62,636 points.',flush=True)
    certs = walks.lucas(r.values)
    print('Distinct Lucas certificates',len(certs),flush=True)
    for name,source in walks.sources(r,certs):
        steps.write(work,name,source)
    require(walks.read_back(work,r)==COORDINATES,'wrong coordinates')
    print('Walk SHA-256',COORDINATES,flush=True)
    extra = steps.meet(work,r)
    steps.write(work,'Positions',walks.positions(r,extra))
    steps.write(work,'Tally',walks.count(r))


def prepare(work,only):
    for s in SHARED:
        shutil.copyfile(FORMAL/'enclosure'/(s+'.lean'),work/(s+'.lean'))
    copy(work,LOCAL)
    generate.prepare(work)
    if not only:
        steps.repeat(work)
        last(work)
        crossing(work)
        copy(work,['Across','Bridge','Two'])
    return replay.prepare(work,'Pairs' if only else 'Two',IMPORTS)


def run(work,args):
    if args.four or args.mirror:
        if args.four:
            copy(work,['Pebble'])
        else:
            last(work)
        order = replay.prepare(work,'Pebble' if args.four else 'Last',IMPORTS)
        if args.sources:
            print('Generated sources only. No Lean proof checked.')
            return
        replay.verify(work,order,'Four primes')
        print('PASS 203 sites in four disks. Five primes. One jump in at squared limit 40.')
        if args.mirror:
            print('PASS 1,604 ordinary jumps from the mirror. The last jump needs 40.')
        return
    picture(work)
    divide(work)
    order = prepare(work,args.boundary)
    if args.sources:
        print('Read back the proof inputs. No Lean proof checked.')
        return
    replay.verify(work,order,'The island')
    print('PASS The component of (40589,66869520) is finite and cannot be reached from zero.')
    print('PASS The two negative answers in section 6.18, without walks from the tip.')
    if not args.boundary:
        print('PASS 62,636 distinct primes, all unreachable from zero. Width 65,536.')
        print('PASS The first connection to the island of four requires squared limit 40.')


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,help='keep all sources and compiled proofs in a new directory')
    subset = parser.add_mutually_exclusive_group()
    subset.add_argument('--boundary',action='store_true',help='only check the separation and finiteness')
    subset.add_argument('--four',action='store_true',help='only check the four primes and the unique entry')
    subset.add_argument('--mirror',action='store_true',help='add the walk from the mirror to --four')
    parser.add_argument('--sources',action='store_true',help='generate the proof without running Lean')
    args = parser.parse_args()
    if args.out:
        dest = args.out.resolve()
        require(not dest.is_relative_to(FORMAL.parent),'save outside the source tree')
        dest.mkdir(parents=True,exist_ok=False)
        run(dest,args)
    elif args.sources:
        parser.error('--sources needs --out')
    else:
        with tempfile.TemporaryDirectory(prefix='tileop-island-') as tmp:
            run(Path(tmp).resolve(),args)
