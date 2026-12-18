"""Propose three sets of prices on the very same two columns of tiles.

A divisor at every blank and the change across every jump will be
checked again in Lean. In particular, a spot where trial division failed
only becomes a candidate. It need not be prime for any of the lower bounds.
"""
from array import array
from hashlib import sha256
import os
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
FORMAL = HERE.parents[1]
sys.path.insert(0, str(FORMAL))
from check import require

LOW, HIGH = 60_000_000, 60_032_768
HEIGHT = HIGH - LOW
WIDTH = 519
# Keep six unused places around every side for the short jumps below.
PITCH = WIDTH + 12
AREA = PITCH * (HEIGHT + 13)
OFFSETS = [PITCH*j+i for j in range(-6,7) for i in range(-6,7) if 0 < i*i+j*j <= 40]


def pos(x,t):
    return PITCH*(t+6)+6+x


Z = pos(450,10_451)


def limit(t):
    return 1 if t == HEIGHT else WIDTH


def divisors(work,trial):
    """Ask the two-column sieve for divisors, or recompute them as in D.4."""
    source = (FORMAL/'enclosure/price/factors.cpp' if trial else
              FORMAL.parent/'paper/evidence/columns/columns.cpp')
    exe = work/'factors'
    subprocess.run([os.environ.get('CXX','c++'),'-O3','-std=c++17',
                    str(source),'-o',str(exe)],check=True)
    if not trial:
        return subprocess.check_output([str(exe),'--divisors'])
    queries = [f'{x} {y} {y+4095}\n' for x in range(1,WIDTH) for y in range(LOW,HIGH,4096)]
    return subprocess.check_output([str(exe)],input=''.join(queries).encode('ascii'))


def axial(y):
    if y%4 != 3:
        return 0
    d = 3
    while d*d <= y:
        if y%d == 0:
            return d
        d += 2
    return None


def drawing(raw):
    key = sha256(raw).hexdigest()
    print('Divisor file SHA-256',key,flush=True)
    require(key=='6421fe411db7d76929902ebdc8bca0b9888f721f805037081414475364327508',
            'changed divisor proposal')
    blank = array('I',[0])*AREA
    live = bytearray(AREA)
    for t in range(HEIGHT+1):
        d = axial(LOW+t)
        if d is None:
            live[pos(0,t)] = 1
        else:
            blank[pos(0,t)] = d
    require(live.count(1)==900,'axis marks')
    chunks = ((x,v) for x in range(1,WIDTH) for v in range(0,HEIGHT,4096))
    for (x,v),line in zip(chunks,raw.splitlines(),strict=True):
        for t,d in zip(range(v,v+4096),map(int,line.split()),strict=True):
            z = pos(x,t)
            if d:
                n = x*x+(LOW+t)**2
                require(1 < d < min(n,1<<26) and n%d==0,'bad divisor')
                blank[z] = d
            else:
                live[z] = 1
    rows = [[x for x in range(limit(t)) if live[pos(x,t)]] for t in range(HEIGHT+1)]
    require(live[Z] and sum(map(len,rows))==603_952,'wrong number of marks')
    print('Marks',live.count(1),'most in a row',max(map(len,rows)),flush=True)
    return rows,blank,live


def distances(live,cap,erase,goal):
    legal = bytearray(live)
    if erase:
        legal[Z] = 0
    if cap < WIDTH-1:
        for t in range(HEIGHT):
            legal[pos(cap+1,t):pos(WIDTH,t)] = bytes(WIDTH-1-cap)
    table = array('H',[2*goal])*AREA
    queue = [k for k in range(pos(0,0),pos(WIDTH,6)) if legal[k]]
    for k in queue:
        table[k] = 0
    starts = len(queue)
    # Iteration includes the new entries appended at each step.
    for z in queue:
        label = table[z]+1
        if label > goal:
            continue
        for shift in OFFSETS:
            u = z+shift
            if legal[u] and table[u]==2*goal:
                table[u] = label
                queue.append(u)
    last = [k for k in range(pos(0,HEIGHT-6),pos(1,HEIGHT)) if legal[k]]
    require(min(table[k] for k in last)==goal,'different crossing length')
    require((starts,len(last))==((109,100) if cap==450 else (128,111)),'collars')
    # Starting at the earliest finishes, go backwards one level at a time.
    # These are precisely the points for which we propose a whole price.
    fastest = [k for k in last if table[k]==goal]
    on = bytearray(AREA)
    for k in fastest:
        on[k] = 1
    for z in fastest:
        level = table[z]-1
        if level < 0:
            continue
        for shift in OFFSETS:
            u = z+shift
            if not on[u] and table[u]==level:
                fastest.append(u)
                on[u] = 1
    # In units of half a jump, subtract one elsewhere. Keep the endpoints
    # and unreachable marks in range. The kernel checks only the resulting
    # local inequalities, so the two searches need not be trusted.
    for k in queue:
        table[k] = max(0,2*table[k] - (1-on[k]))
    print('Limit',cap,'without Z' if erase else 'with Z',
          'starts',starts,'finishes',len(last),'minimum',goal,
          'fastest sites',len(fastest),flush=True)
    return table


def propose(raw):
    rows,blank,live = drawing(raw)
    small = distances(live,450,False,8426)
    large = distances(live,518,False,8415)
    minus = distances(live,518,True,8423)
    return rows,blank,small,large,minus
