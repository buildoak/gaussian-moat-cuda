"""Emit small proofs covering consecutive columns of the two drawings."""
from itertools import groupby
import re
import sys

import draw
from check import require

sys.path.insert(0,str(draw.FORMAL/'enclosure'))
from columns import search

HEADER = '''
namespace TileOp.Distance.Paper
open Enclosure
set_option Elab.async false
set_option maxHeartbeats 8000000
set_option maxRecDepth 65536
'''
END = '\nend TileOp.Distance.Paper\n'
SUBJECT = 'oldLand newLand before after'


def put(work,name,body):
    (work/(name+'.lean')).write_text('\n'.join(body)+END,encoding='utf-8')


def picture(work,one,two):
    """Many consecutive columns have the same list of vertical intervals."""
    body = ['import Cover',HEADER]
    for name,land in [('oldLand',one),('newLand',two)]:
        runs = []
        for span,cols in groupby(land,key=land.get):
            x = next(cols)
            runs.append((x,str(span)))
        body.append(f'def {name} (x : Nat) : Spans :=\n'
                    f'  if {min(land)} ≤ x ∧ x < {max(land)+1} then {search(runs)} else []\n')
    claims = []
    old = draw.splice.chain()
    for land,tiles in [('oldLand',old),('newLand',[draw.splice.EXTRA]+old)]:
        checks = []
        for j in range(0,len(tiles),8):
            key = land+str(j)
            group = tiles[j:j+8]
            body.append(f'private theorem {key} :\n'
                        f'    Batch {land} {group} :=\n'
                        '  ⟨by decide +kernel⟩')
            checks.append(key)
        claims.append(join(checks,'together'))
    body += ['theorem all_squares : admits oldLand newLand = true :=',
             '  enough '+claims[0]+'\n    '+claims[1]]
    put(work,'Squares',body)


def encode(values,bits):
    num = 0
    for d in reversed(values):
        require(0<=d<1<<bits,'overflow packing a column')
        num = (num<<bits)+d
    return f'{len(values)} {hex(num)}'


def labels(pairs):
    require(all(0<=y<1<<27 and 0<=v<1<<14 for y,v in pairs),'height or price overflow')
    return 'decode '+encode([(v<<27)+y for y,v in pairs],41)


def catalog(work,old,new):
    body = ['import Book','import Squares',HEADER]
    for name,book in [('before',old),('after',new)]:
        runs = []
        cols = list(book)
        for j in range(0,len(cols),32):
            key = f'{name}{j}'
            runs.append((cols[j],key+' x'))
            table = search([(x,labels(book[x])) for x in cols[j:j+32]])
            body.append(f'private def {key} (x : Nat) : List (Nat × Nat) :=\n  {table}\n')
        body.append(f'def {name} (x : Nat) : List (Nat × Nat) :=\n'
                    f'  if {cols[0]} ≤ x ∧ x < {cols[-1]+1} then {search(runs)} else []\n')
    put(work,'Catalog',body)


def join(pages,op="join"):
    if len(pages)==1:
        return pages[0]
    i = len(pages)//2
    return f'({op} {join(pages[:i],op)}\n    {join(pages[i:],op)})'


def divisor_list(ds):
    chunks = ['factors '+encode(ds[j:j+512],27) for j in range(0,len(ds),512)]
    return '('+' ++\n   '.join(chunks)+')' if chunks else '[]'


def group(work,xs,gaps,index):
    unit,tag = f'Strip{index:03}',f'strip{index}'
    lines,parts = ['import Catalog',HEADER],[]
    for x in xs:
        th = f'line{x}'
        lines.append(f'private theorem {th} : Page {SUBJECT} {x} :=\n  '
                     f'fill {divisor_list(gaps[x])} (by decide +kernel)')
        parts.append(f'(one {th})')
    lines.append(f'theorem {tag} : Block {SUBJECT} {xs[0]} {xs[-1]+1} :=\n  {join(parts)}')
    put(work,unit,lines)
    return unit,tag


def all_columns(work,gaps):
    names,tags = [],[]
    cols = list(gaps)
    require(cols==list(range(cols[0],cols[-1]+1)),'nonconsecutive columns')
    for j in range(0,len(cols),16):
        name,tag = group(work,cols[j:j+16],gaps,len(names))
        names.append(name)
        tags.append(tag)
    lo,hi = cols[0],cols[-1]+1
    lines = ['import '+s for s in names]+[HEADER]
    lines.append(f'private theorem answers : Block {SUBJECT} {lo} {hi} :=\n  {join(tags)}')
    lines += [f'theorem pages (x : Nat) : Page {SUBJECT} x := by',
              f'  by_cases h : {lo} ≤ x ∧ x < {hi}',
              '  · exact answers x h.1 h.2',
              '  apply empty',
              '  · unfold newLand', '    rw [if_neg h]',
              '  · unfold before', '    rw [if_neg h]',
              '  · unfold after', '    rw [if_neg h]','',
              'theorem minimum_lengths :',
              '    Lower archived 10332 ∧ Lower (extra :: archived) 9756 :=',
              '  Paper.both all_squares pages']
    put(work,'NoShorter',lines)
    return names


def decode(n,v,bits):
    q = int(v,16)
    out = []
    for _ in range(int(n)):
        out.append(q%(1<<bits))
        q >>= bits
    require(q==0,'nonzero padding')
    return out


def read_back(work,old,new,gaps,names):
    raw = (work/'Catalog.lean').read_text()
    labels = re.findall(r'\bdecode (\d+) (0x[0-9a-f]+)',raw)
    for (n,v),row in zip(labels,[*old.values(),*new.values()],strict=True):
        require([(u%2**27,u>>27) for u in decode(n,v,41)]==row,'squares or costs changed')
    used = []
    for name in names:
        raw = (work/(name+'.lean')).read_text()
        for x,body in re.findall(r'Page '+SUBJECT+r' (\d+) :=\s+fill (.*?) \(by decide',raw,re.S):
            ds = [d for n,v in re.findall(r'factors (\d+) (0x[0-9a-f]+)',body)
                  for d in decode(n,v,27)]
            require(ds==gaps[int(x)],'divisors changed')
            used.append(int(x))
    require(used==list(gaps),'wrong column order')
