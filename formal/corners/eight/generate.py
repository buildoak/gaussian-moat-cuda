"""Write out the proposed lists. Read the addresses, prices and divisors back."""
import re
import sys

from survey import FORMAL, HEIGHT, WIDTH, Z, pos, limit
from check import require

sys.path.insert(0,str(FORMAL/'enclosure'))
from columns import search

START = '''
namespace TileOp.Corridor

set_option Elab.async false
set_option maxRecDepth 32768
set_option maxHeartbeats 8000000
'''
END = 'end TileOp.Corridor\n'
SUBJECT = 'narrow wide erased'
ROWS = HEIGHT+1
BITS = 2316
NONE = 32767


def put(work,unit,body):
    (work/(unit+'.lean')).write_text('\n'.join([*body,'',END]),encoding='utf-8')


def packed(ds,bits):
    n = 0
    for v in reversed(ds):
        require(0 <= v < 1<<bits,'overflow')
        n = (n<<bits)+v
    return n


def prices(data,t):
    rows,_,small,large,minus = data
    for x in rows[t]:
        k = pos(x,t)
        yield x, small[k] if x<=450 else NONE, large[k], minus[k] if k!=Z else NONE


def packet(data,t):
    dots = []
    for x,a,b,c in prices(data,t):
        require(x<1024 and max(a,b,c)<1<<15,'price')
        dots.append(x + (a<<10) + (b<<25) + (c<<40))
    require(len(dots)<=42,'marks in row')
    return len(dots) + (packed(dots,55)<<6)


def table(work,data):
    cells = [packet(data,t) for t in range(ROWS)]
    words = [(t//8,hex(packed(cells[t:t+8],BITS))) for t in range(0,ROWS,8)]
    parts = []
    body = ['import Tickets40',START]
    for j in range(0,len(words),32):
        name = f'lines{j}'
        parts.append((j,name+' x'))
        bunch = words[j:j+32]
        arg = 'x' if len(bunch)>1 else '_x'
        body.append(f'private def {name} ({arg} : Nat) : Nat :=\n  {search(bunch)}')
    body.append(f'private def atlas (x : Nat) : Nat :=\n  {search(parts)}\n')
    body += ['def narrow := row atlas 10','def wide := row atlas 25','def erased := row atlas 40']
    put(work,'ThreeSheets',body)


def check_table(work,data):
    groups = re.findall('0x[0-9a-f]+',(work/'ThreeSheets.lean').read_text())
    require(len(groups)==(ROWS+7)//8,'incomplete price tables')
    for i,g in enumerate(groups):
        n = int(g,16)
        for t in range(8*i,min(8*i+8,ROWS)):
            cell = n % (1<<BITS)
            n >>= BITS
            size,cell = cell%64,cell>>6
            marks = []
            for _ in range(size):
                marks.append((cell%1024, *((cell>>k)%32768 for k in (10,25,40))))
                cell >>= 55
            require(not cell and marks==list(prices(data,t)),'price readback')
        require(not n,'unexpected row')


def blanks(data,t):
    xs,missing,*_ = data
    occupied = set(xs[t])
    return [missing[pos(x,t)] for x in range(limit(t)) if x not in occupied]


def join(parts):
    if len(parts)==1:
        return parts[0]
    m = len(parts)//2
    return f'(join {join(parts[:m])}\n    {join(parts[m:])})'


def page(work,data,lo,hi):
    unit,key = f'Rows{lo:05}',f'rows{lo}'
    lines = ['import ThreeSheets',START]
    names = []
    for t in range(lo,hi):
        ds = blanks(data,t)
        label = 'line'+str(t)
        names.append(label)
        lines.append(f'private theorem {label} : Block {SUBJECT} {t} {t+1} :=\n'
                     f'  one {SUBJECT} {t} (divisors {len(ds)} {hex(packed(ds,26))}) (by decide +kernel)')
    lines.append(f'\ntheorem {key} : Block {SUBJECT} {lo} {hi} :=\n  {join(names)}')
    put(work,unit,lines)
    text = (work/(unit+'.lean')).read_text(encoding='utf-8')
    encoded = re.findall(r'one narrow wide erased (\d+) \(divisors (\d+) (0x[0-9a-f]+)\)',text)
    for i,(v,n,raw) in zip(range(lo,hi),encoded,strict=True):
        numbers = []
        value = int(raw,16)
        for _ in range(int(n)):
            numbers.append(value%67108864)
            value >>= 26
        require(int(v)==i and not value and numbers==blanks(data,i),'divisor readback')
    return unit,key


def emit(work,data):
    table(work,data)
    check_table(work,data)
    parts = []
    imports = []
    for lo in range(0,ROWS,64):
        unit,key = page(work,data,lo,min(ROWS,lo+64))
        parts.append(key)
        imports.append('import '+unit)
    body = ['import Controls40', *imports, START]
    body.append(f'theorem signed : Block {SUBJECT} 0 32769 :=\n  {join(parts)}')
    body += ['','theorem lengths : Lower 450 false 8426 ∧ Lower 518 false 8415 ∧ Lower 518 true 8423 :=',
             '  lower signed','','theorem stops : Forced false 8415 2700 ∧ Forced true 8423 2708 :=',
             '  forced signed']
    put(work,'Fares',body)
    print('Read back three tables and all divisors.',len(parts),'blocks.',flush=True)
