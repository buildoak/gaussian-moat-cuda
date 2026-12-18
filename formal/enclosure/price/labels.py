"""How far is it to H in jumps? Supply numbers, not a proof of the search.

Every blank carries a divisor. Giving a number even to some composites
is allowed. See Ledger and Gradient for what a correct page has to say.
"""
from hashlib import sha256
from pathlib import Path
import subprocess
import os
import sys

HOME = Path(__file__).resolve().parent
sys.path.insert(0, str(HOME.parent))
import columns
import quick as q

DIGEST = 'c2ff6c2025983c8ddbee703898852250c630e33eec7135ccbca517b1a488a24b'
MOVES = [(i,j) for i in range(-6,7) for j in range(-6,7) if 0 < i*i+j*j <= 36]
FOUR = {(39409735,53308694),q.COMMON,(39409740,53308691),(39409741,53308690)}
LIMIT = 66294379
QUICK = (39411812,53311083)
THIRD = (39411817,53311080)
HEADER = '''
namespace TileOp.Enclosure.Price
set_option Elab.async false
set_option maxRecDepth 16384
set_option maxHeartbeats 8000000
'''
END = '\nend TileOp.Enclosure.Price\n'


def trial(work, rows):
    """Propose a proper divisor or a zero, in the order of the green intervals."""
    intervals = ''.join(f'{x} {lo} {hi}\n' for x,g,_ in rows for lo,hi in g)
    exe = work / 'factors'
    subprocess.run([os.getenv('CXX','c++'),'-std=c++17','-O3',str(HOME/'factors.cpp'),
                    '-o',str(exe)], check=True)
    raw = subprocess.check_output([str(exe)], input=intervals.encode())
    return raw


def from_text(rows, raw):
    """Translate the hints. Verify each divisor as we go."""
    q.require(sha256(raw).hexdigest()==DIGEST,'changed divisor proposal')
    keep, gaps = set(), {}
    lines = iter(raw.splitlines())
    for x, green, _ in rows:
        gaps[x] = ds = []
        for lo, hi in green:
            line = next(lines, b'')
            for y,d in zip(range(lo,hi+1),map(int,line.split()),strict=True):
                if d == 0:
                    keep.add((x,y))
                else:
                    n = x*x+y*y
                    q.require(1 < d < n and n%d==0,'incorrect divisor')
                    ds.append(d)
    q.require(next(lines,None) is None,'trailing data')
    q.require(len(keep)==106036 and sum(map(len,gaps.values()))==2831389,'unexpected counts')
    return keep, gaps


def tag(keep):
    """Distance to the nearer in jumps of H and its southeastern neighbour."""
    queue = [q.H,THIRD]
    seen = {p:0 for p in queue}
    for p in queue:
        d = seen[p]+1
        for u,v in MOVES:
            z = p[0]+u,p[1]+v
            if z in keep and z not in seen:
                queue.append(z)
                seen[z] = d
    return {p:seen.get(p,1700) for p in keep}


def verify(rows, keep, path, labels):
    """Check just what the lower bound needs, without reproducing a BFS."""
    q.require(set(labels)==keep and set(path)<=keep, 'missing labels')
    q.require(labels[q.RUNNER]==1425, 'wrong first label')
    q.require({p:labels[p] for p in keep if q.norm(p)>=(q.OUTER-6)**2}==
              {q.H:0,THIRD:0,QUICK:1},'wrong last label')
    short = {p:d for p,d in labels.items() if d<=1310 and q.norm(p)<=LIMIT**2}
    q.require(short=={q.MIDDLE:1309,**{p:1310 for p in FOUR}},'unexpected possible starts')
    # Just compare with neighbours in the same or next six columns.
    table = {x:[] for x,_,_ in rows}
    for (x,y),cost in sorted(labels.items()):
        q.require(0 <= cost < 2048,'label does not fit')
        table[x].append((y,cost))
    total = 0
    for x,s in table.items():
        for dx,m in enumerate([6,5,5,5,4,3,0]):
            t = table.get(x+dx,())
            j = 0
            for y,a in s:
                while j<len(t) and t[j][0]<y-m:
                    j += 1
                k = j
                while k<len(t) and t[k][0]<=y+m:
                    b = t[k][1]
                    q.require(abs(b-a)<=1,'a jump changes the price by more than one')
                    if dx or t[k][0]>y:
                        total += 1
                    k += 1
    q.require(total==213418,'unexpected number of jumps')
    shortened = path[:116]+path[117:]
    q.require(labels[path[116]]==1310, 'wrong price at the join')
    q.require([labels[p] for p in shortened]==list(range(1425,-1,-1)),'shortened walk')
    q.require([i for i in range(1,len(path)-1) if 0 <
               sum((u-v)**2 for u,v in zip(path[i-1],path[i+1])) <= 36]==[116],'missing hinge')
    print(f'{len(keep):,} labels, {total:,} undirected edges. The only removable landing is 116.')
    print('Starting from the second prime takes 1,425 jumps.')
    print('The only number below 1,310 at a radius of at most 66,294,379 is at landing 117.')
    return table


def encode(pairs):
    word = 0
    for y,n in reversed(pairs):
        q.require(0 <= y < 2**26 and 0 <= n < 2**11,'coordinate or label overflow')
        word = (word<<37) + (n<<26) + y
    return f'read {len(pairs)} {hex(word)}'


def book(work, rows, table):
    lines = ['import Ledger',HEADER]
    trees = []
    for i,run in enumerate(columns.runs(rows)):
        sections = []
        for k in range(0,len(run),32):
            group = run[k:k+32]
            name = f'lines{i}_{k}'
            pairs = [(x,encode(table[x])) for x,_,_ in group]
            lines.append(f'private def {name} (x : Nat) : Page :=\n  {columns.search(pairs)}\n')
            sections.append((group[0][0],name+' x'))
        trees.append((run[0][0],run[-1][0]+1,columns.search(sections)))
    lines.append('def prices (x : Nat) : Page :=')
    for a,b,expr in trees:
        lines.append(f'  if {a} ≤ x ∧ x < {b} then {expr} else')
    lines += ['  []',END]
    (work/'Prices.lean').write_text('\n'.join(lines),encoding='utf-8')


def join(names):
    if len(names) == 1:
        return names[0]
    i = len(names)//2
    return f'(merge {join(names[:i])}\n    {join(names[i:])})'


def block(work, sub, ds, k):
    a,b = sub[0][0],sub[-1][0]+1
    name,tag = f'List{k:03}',f'part{k}'
    lines, claims = ['import Prices',HEADER],[]
    for x,_,_ in sub:
        th = f'page{x}'
        lines.append(f'private theorem {th} : Filled prices {x} :=\n'
                     f'  fill {len(ds[x])} {columns.pack(ds[x])} (by decide +kernel)')
        claims.append(f'(unit {th})')
    lines.append(f'theorem {tag} : Block prices {a} {b} :=\n  {join(claims)}')
    lines.append(END)
    (work/(name+'.lean')).write_text('\n'.join(lines),encoding='utf-8')
    return name,tag


def print_book(work, rows, gaps, table):
    book(work,rows,table)
    names, joins, ranges = [], [], []
    for i,group in enumerate(columns.runs(rows)):
        lo,hi = group[0][0],group[-1][0]+1
        ranges.append((lo,hi))
        chunk = []
        for k in range(0,len(group),16):
            name,tag = block(work,group[k:k+16],gaps,len(names))
            names.append(name)
            chunk.append(tag)
        joins.append(f'private theorem pages{i} : Block prices {lo} {hi} :=\n  {join(chunk)}')
    lines = ['import '+n for n in names]+[HEADER]+joins
    lines.append('theorem every (x : Nat) : Filled prices x := by')
    for i,(lo,hi) in enumerate(ranges):
        lines.append(f'  by_cases e{i} : {lo} ≤ x ∧ x < {hi}')
        lines.append(f'  · exact pages{i} x e{i}.1 e{i}.2')
    other = 'rw ['+', '.join(f'if_neg e{i}' for i,_ in enumerate(ranges))+']'
    lines += ['  apply empty','  · unfold atlas','    '+other,
              '  · unfold prices','    '+other,END]
    (work/'AllPages.lean').write_text('\n'.join(lines),encoding='utf-8')
    return names
