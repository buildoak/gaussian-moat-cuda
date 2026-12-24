# /// script
# requires-python = ">=3.10"
# dependencies = []
# ///
"""Check the finite counts, recorded letters, five-byte faces and little rings."""
from __future__ import annotations

import argparse
import csv
import gzip
import hashlib
from itertools import combinations
import json
from math import comb
from pathlib import Path
from random import Random
import subprocess

from letter import (require, ways, messages, layouts, shape, lengths, number, recover,
                    encode, decode, compact, canonical, Letter, START, SIZE, LIMIT)

HERE = Path(__file__).resolve().parent
RUNS = HERE.parent/"release/measurements"
SEED = 20261219


def counts():
    # Separate Bell calculation. Choose the other members of the last name's block.
    bell = [1]
    for n in range(LIMIT+2):
        bell.append(sum(comb(n,j)*bell[j] for j in range(n+1)))
    total = 1
    for n in range(LIMIT+1):
        m = bell[n+2]-bell[n+1]+1
        require(m == messages(n) and total == START[n], "message count")
        total += comb(n+3,3)*m
        require(total == START[n+1], "combined count")
    require(2**902 < total < 2**903 and SIZE == (903+7)//8, "letter size")
    require((2**39 < messages(16) == 599211936356 < 2**40) and messages(2)==11,
            "two or sixteen contacts")
    # Independent forward count. Carry a histogram of partitions with
    # exactly b occupied classes after each of the 192 contacts.
    buckets = [0,0,1]+[0]*126
    for _ in range(192):
        buckets = [0]+[b*buckets[b]+buckets[b-1] for b in range(1,129)]
    require(2**902 < layouts(192)*sum(buckets) < total,"128-label lower bound")
    print("PASS",messages(16),"messages at 16 given names. Four lengths and up to",
          LIMIT,"ports need", (total-1).bit_length(),"bits.")


def try_number(rank):
    v = rank.to_bytes(SIZE,'big')
    require(encode(decode(v))==v, "message did not round-trip")


def tests():
    rng = Random(SEED)
    for n in range(0,9):
        # Generate every string independently of the counts, in the order promised.
        def strings(xs,b):
            if len(xs)==n:
                yield xs
            else:
                for g in range(b+1):
                    yield from strings(xs+(g,), max(b,g+1))
        count = 0
        for i,xs in enumerate(strings((),2)):
            require(number(xs)==i and recover(n,i)==xs, "restricted growth string")
            count += 1
        require(count+1==messages(n) and recover(n,count) is None, "positive state")
    for n in range(31):
        for index, bars in enumerate(combinations(range(n+3),3)):
            a,b,c = bars
            t = (a,b-a-1,c-b-1,n+2-c)
            require(shape(t)==index and lengths(n,index)==t, "four lengths")
        require(index+1 == layouts(n), "layout total")
    try_number(0)
    for n in range(LIMIT+1):
        for j in [0,1,layouts(n)-1,rng.randrange(layouts(n))]:
            if j>=layouts(n):
                continue
            for y in [0,1,messages(n)-2,messages(n)-1,rng.randrange(messages(n))]:
                try_number(START[n] + j*messages(n) + y)
        for m in range(5):
            k = rng.randrange(START[n], START[n+1])
            try_number(k)
            require(sum(decode(k.to_bytes(SIZE,'big')).sizes)==n, "wrong number of entries")
    for v in (bytes(SIZE-1),bytes(SIZE+1),b'\xff'*SIZE, START[-1].to_bytes(SIZE,'big')):
        try:
            decode(v)
        except ValueError:
            continue
        raise AssertionError("invalid code accepted")
    require(decode(bytes(SIZE)) is None, "failure")
    for k in [1,3]:
        msg = bytearray(256)
        msg[228]=k
        require(compact(msg)==bytes(SIZE), "overflow")
    for i,v in [(0,193),(4,1),(228,4),(229,1)]:
        msg=bytearray(256)
        msg[i]=v
        try:
            compact(msg)
        except ValueError:
            continue
        raise AssertionError("malformed report accepted")
    for i in range(1,129):
        msg=bytearray(256)
        msg[:5]=bytes([1,0,0,0,i])
        msg[196+(i-1)//8]=msg[212+(i-1)//8]=1<<((i-1)%8)
        require(decode(compact(msg))==Letter((1,0,0,0),None),"already joined")
    # Exercise the two terminal names, repeated ports and a crossing.
    for flags,names in [((0,0),(2,2,3)),((1,0),(0,0,2)),((3,0),(0,0,0)),
                        ((1,2),(0,0,1)),((2,1),(1,1,0)),((1,1),None)]:
        msg=bytearray(256)
        msg[:7]=bytes([1,1,0,1,1,1,2])
        msg[196],msg[212]=flags
        require(check(bytes(msg))==Letter((1,1,0,1),names),"marks / equivalences")
    print("PASS all strings through eight contacts, all layouts through 30,",
          "limits and seeded checks at each size through 192.")


def check(w):
    # Read the original edges on the 128 group names and two terminals.
    # This construction never calls the ranking procedure.
    value=compact(w)
    out=decode(value)
    require(out is not None and out.sizes==tuple(w[:4]), "lost lengths")
    require(encode(out)==value, "alternative encoding")
    active=[{0},{1}]
    for side,start in enumerate((196,212)):
        for j,on in enumerate(w[start:start+16]):
            active[side].update(2+j*8+b for b in range(8) if on>>b&1)
    if active[0]&active[1]:
        require(out.names is None,"missed crossing")
    else:
        require(out.names is not None,"invented crossing")
        # Recover precisely the same equalities, allowing arbitrary label names.
        relations=set()
        contacts=[0,1]+[g+1 for g in w[4:4+sum(w[:4])]]
        for v,c in zip(contacts,(0,1)+out.names,strict=True):
            a=0 if v in active[0] else (1 if v in active[1] else v)
            relations.add((a,c))
        require(len({a for a,c in relations})==len(relations)==len({c for a,c in relations}),
                "wrong partition")
    return out


def raw(t):
    fields = [t[key] for key in ('n','face_groups','inner_flags','outer_flags')]
    require([len(f) for f in fields]==[4,192,16,16],"field size")
    return bytes(x for f in fields for x in f)+bytes([t['tile_flags']])+bytes(27)


def saved():
    reps=set()
    count=0
    for row in csv.DictReader((RUNS/'runs.csv').read_text().splitlines()):
        key=row['samples_sha256']
        batch=gzip.decompress((RUNS/(key+'.samples.gz')).read_bytes())
        require(hashlib.sha256(batch).hexdigest()==key,"sample file")
        rows=batch.splitlines()
        require(len(rows)==int(row['samples']),"sample count")
        for line in rows:
            w=raw(json.loads(line)['tileop'])
            check(w)
            count+=1
            reps.add(w)
    require(count==8704, "total samples")
    print("PASS",count,"recorded sample entries,",len(reps),"distinct 256-byte strings.")
    pair=[]
    for path in sorted(RUNS.glob("*.capture.gz")):
        data=gzip.decompress(path.read_bytes())
        require(hashlib.sha256(data).hexdigest()==path.name.split('.')[0],"capture file")
        parts={}
        for t in json.loads(data)['tiles']:
            wire=bytes(t['dispatch_report'])
            check(wire)
            parts[t['name']]=wire
        require(len(parts)==7,"capture size")
        pair.append([parts['T'],parts['right']])
    require(len(pair)==4 and all(part==pair[0] for part in pair),"capture disagreement")
    for name,w,f,k in zip(('T','U'),pair[0],(3,2),(0x7fb9ed1d23,0x8b20bddc05)):
        i=4+sum(w[:f])
        require(w[f]==16 and not any(w[196:228]),"marked face")
        word=w[i:i+16]
        names=recover(16,k)
        require(canonical(word)==names and number(names)==k,"five bytes")
        require(all((x==y)==(a==b) for x,a in zip(word,names) for y,b in zip(word,names)),
                "wrong equality")
        print(name, "port byte", i,"·", k.to_bytes(5,'big').hex(' '),
              "·",sum(w[:4]),"positions across four faces")
    return pair[0]


def join(tiles, split=False):
    # Only the compressed messages and the known tile addresses are read here.
    # Stop if a failure or inconsistent list is received.
    vertices=set()
    edges={}
    def link(a,b):
        edges.setdefault(a,set()).add(b)
        edges.setdefault(b,set()).add(a)

    def key(addr,face,v):
        if v<2:
            return v
        return (addr,face if split in (True,"one",addr) else None,v)

    sides={}
    for addr,data in tiles.items():
        t=decode(data)
        require(t is not None,"failed tile")
        if t.names is None:
            link(0,1)
        lo=0
        for f,count in enumerate(t.sizes):
            # The internal structure of a solved tile is immaterial. Preserve
            # its lengths for the matching check even when the answer is yes.
            names=t.names[lo:lo+count] if t.names is not None else [0]*count
            sides[addr,f]=[key(addr,f,v) for v in names]
            lo+=count
    if split=="one":
        # Put back just the equality of the first entries in the two lists.
        pair=[sides[(4,9),f][0] for f in (0,1)]
        require(pair==[((4,9),0,2),((4,9),1,2)],"wrong middle class")
        link(*pair)
    for i,j in tiles:
        for f,b in [(1,(i,j+1)),(3,(i+1,j))]:
            if b in tiles:
                for x,y in zip(sides[(i,j),f],sides[b,f-1],strict=True):
                    link(x,y)
    stack=[0]
    while stack:
        v=stack.pop()
        if v not in vertices:
            vertices.add(v)
            stack.extend(edges.get(v,()))
    return 1 in vertices


def rings():
    lines=subprocess.check_output(['node',str(HERE/'rings.mjs')]).splitlines()
    reports=prefixes=0
    changes=[]
    for line in lines:
        obj=json.loads(line)
        r,R=obj['r'],obj['R']
        full={(i,j):bytes.fromhex(h) for i,j,h,_ in obj['data']}
        letters={}
        for k,w in full.items():
            check(w)
            letters[k]=compact(w)
        require(len(letters)==len(obj["data"]) and
                all(letters[i,j].hex()==rank for i,j,_,rank in obj["data"]),
                "the two encoders disagree")
        reports+=len(letters)
        for i,yes in enumerate(obj['states']):
            partial={a:v for a,v in letters.items() if a[0]<=i}
            require(join(partial)==yes,"different answer")
            prefixes+=1
        if (r,R)==(45,57):
            require(yes and join(letters,split=(4,9)) and not join(letters,split=True)
                    and join(letters,split="one"),
                    "one connection should suffice")
        if join(letters,split=True)!=yes:
            changes.append((r,R))
    require((len(lines), reports, prefixes)==(13,392,102), "ring counts")
    require(changes == [(45,57)],"missing counterexample to splitting")
    print("PASS 392 messages, 102 prefixes, 13 small rings.")
    print("Delete the unmarked connections between different faces. Changed results",changes)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--rings',action='store_true',help='use Node.js for the 13 examples of §C.1')
    args=p.parse_args()
    counts()
    tests()
    saved()
    if args.rings:
        rings()
