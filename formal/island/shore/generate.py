"""Turn the drawing into short independent groups of Lean checks."""
from itertools import islice
import re
import sys

import witness
from check import require

sys.path.insert(0,str(witness.FORMAL/'enclosure'))
from columns import search

HEADER = '''
namespace TileOp.Island.Shore
open Enclosure Radial
set_option Elab.async false
set_option maxHeartbeats 8000000
set_option maxRecDepth 65536
'''
END = '\nend TileOp.Island.Shore\n'
SHARD = 2048
WIDTH = 32
BATCH = 8


def chunks(stream,n):
    cursor = iter(stream)
    while batch:=list(islice(cursor,n)):
        yield batch


def put(work,name,body):
    (work/(name+'.lean')).write_text('\n'.join(body)+END,encoding='utf-8')


def encode(line):
    z = 0
    for n in reversed(line):
        require(0<=n<2**26,'value outside 26 bits')
        z = (z<<26) | n
    return hex(z)


def spans(pairs):
    return str(len(pairs))+' '+encode([n for p in pairs for n in p])


def fragment(work,rows):
    start = rows[0][0]
    local = f'page{start}'
    name = f'Sheet{start:06}'
    lines = ['import Shore',HEADER]
    leaves = []
    for batch in chunks(rows,WIDTH):
        base = batch[0][0]
        node = f'area{base}'
        leaves.append((base,node+' x'))
        terms = [(x,f'row {spans(a)} {spans(b)}') for x,a,b,*_ in batch]
        lines.append(f'private def {node} (x : Nat) : Column :=\n  {search(terms)}\n')
    lines.append(f'def {local} (x : Nat) : Column :=\n  {search(leaves)}')
    put(work,name,lines)
    return name,(start,local+' x')


def atlas(work,stream):
    parts,entries = [],[]
    for rows in chunks(stream,SHARD):
        name,entry = fragment(work,rows)
        parts.append('import '+name)
        entries.append(entry)
        end = rows[-1][0]+1
    parts += [HEADER,'def picture (x : Nat) : Column :=',
              f'  if x < {end} then {search(entries)} else ⟨[],[]⟩']
    put(work,'Picture',parts)
    return end


def join(parts):
    if len(parts)==1:
        return parts[0]
    i = len(parts)//2
    return f'(join {join(parts[:i])}\n    {join(parts[i:])})'


def divisors(ds):
    if not ds:
        return '[]'
    items = ['unpack '+str(len(p))+' '+encode(p) for p in chunks(ds,256)]
    return ' ++ '.join(items)


def strip(work,rows):
    start,stop = rows[0][0],rows[-1][0]+1
    name,claim = f'Bank{start:06}',f'strip{start}'
    lines = ['import Picture',HEADER]
    lemmas = []
    for group in chunks(rows,BATCH):
        sub = 'take'+str(group[0][0])
        items = ',\n    '.join(divisors(ds) for x,a,b,ds in group)
        lines += [f'private theorem {sub} : Band picture {group[0][0]} {group[-1][0]+1} :=',
                  f'  band [{items}]\n    rfl (by decide +kernel)\n']
        lemmas.append(sub)
    lines += [f'theorem {claim} : Band picture {start} {stop} :=', '  '+join(lemmas)]
    put(work,name,lines)
    return name,claim

def blocks(work,stream):
    """Keep the size of a single reduction small in complex columns."""
    parts,claims = [],[]
    pending = []
    amount = 0

    def emit(rows):
        name,claim = strip(work,rows)
        parts.append('import '+name)
        claims.append(claim)

    for x,a,b,ds in stream:
        pending.append((x,a,b,ds))
        amount += 4+len(a)+len(b)+len(ds)//10
        if amount>=3600 or len(pending)==256:
            emit(pending)
            pending,amount = [],0
    if pending:
        emit(pending)
    end = x+1
    parts += [HEADER,f'theorem shore : Band picture 0 {end} :=','  '+join(claims),
              'theorem complete (x : Nat) : Good picture x := by',
              f'  by_cases h : x < {end}',
              '  · exact shore _ (Nat.zero_le _) h',
              '  · exact blank (by simp [picture,h]) (by simp [picture,h])']
    put(work,'EdgeChecks',parts)
    print('Proof files for the boundary',len(claims),flush=True)
    return end


def unpack(digits,value):
    v = int(value,16)
    ns = []
    for _ in range(int(digits)):
        ns.append(v%2**26)
        v >>= 26
    require(v==0,'nonzero high bits')
    return ns


def spans_back(n,v):
    values = unpack(int(n)*2,v)
    return list(zip(values[::2],values[1::2],strict=True))


def parse_map(work):
    tag = r'row (\d+) (0x[0-9a-f]+) (\d+) (0x[0-9a-f]+)'
    for page in sorted(work.glob('Sheet*.lean')):
        for n,u,m,v in re.findall(tag,page.read_text(encoding='utf-8')):
            yield spans_back(n,u),spans_back(m,v)


def parse_answers(work):
    tag = r'Band picture (\d+) (\d+) :=\s*band \[(.*?)\]\s*rfl'
    for part in sorted(work.glob('Bank*.lean')):
        for first,last,ds in re.findall(tag,part.read_text(encoding='utf-8'),re.S):
            for x,line in zip(range(int(first),int(last)),ds.split(','),strict=True):
                yield x,[d for n,v in re.findall(r'unpack (\d+) (0x[0-9a-f]+)',line)
                         for d in unpack(n,v)]


def prepare(work):
    extent = atlas(work,witness.drawing(work))
    require(extent==blocks(work,witness.rows(work)),'inconsistent number of columns')
    count = 0
    for row,spans,entry in zip(witness.rows(work),parse_map(work),parse_answers(work),strict=True):
        x,a,b,ds = row
        require(x==count and (a,b)==spans and (x,ds)==entry,'Lean data differ')
        count += 1
    require(count==extent,'incomplete readback')
    print(f'Read back {extent:,} columns and the reasons for every omission.',flush=True)
