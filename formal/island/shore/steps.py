"""The walk from the mirror meets both archived routes. Cut there."""
from hashlib import sha256
import re
import subprocess
import sys

from witness import HERE, FORMAL, build
from check import require

sys.path.insert(0,str(FORMAL/'paths'))
import verify_axis as axis
from verify import JUMPS_PER_PIECE, balanced

EXIT = '6d3836a111218a784a75d4e210498fc06a6c8121941aa7b3c25b7a0dbe00f7b6'
AT = (1750,66_901_137)
LEAVE = (1479,66_900_094)
ENTER = (1473,66_900_092)
OUT = 66_935_064
CUTS = [0,203,406,609,812,1015,1217,1410,1604]


def repeat(work):
    """Rediscover the point of departure. The proof starts from coordinates."""
    program = build(work,'find',HERE/'find.cpp')
    with (work/'map.txt').open('rb') as f:
        raw = subprocess.check_output([program],stdin=f)
    require(raw==(HERE/'exit.txt').read_bytes(),'different walk from the mirror')
    print('Rediscovered the 1,605 jumps from the mirror.',flush=True)


def points():
    raw = (HERE/'exit.txt').read_bytes()
    require(sha256(raw).hexdigest()==EXIT,'wrong walk from the axis')
    ps = [tuple(map(int,l.split())) for l in raw.splitlines()]
    require(len(ps)==1606 and len(set(ps))==1606 and ps[0]==axis.AXIS,'wrong start or length')
    require(ps[-2:]==[LEAVE,ENTER] and ps[1217]==AT,'wrong meeting or last jump')
    for i,((x,y),(u,v)) in enumerate(zip(ps,ps[1:])):
        d = (u-x)**2+(v-y)**2
        require((0<d<=36 if i<1604 else d==40),'wrong length')
    return ps


def write(work,name,source):
    body = re.sub(r'^#(?:print axioms|check) \w+\n','',source,flags=re.M)
    (work/(name+'.lean')).write_text(body,encoding='utf-8')


def join(parts):
    return balanced(parts,lambda a,b:f'({a} ++ {b})')


def proof(parts):
    return balanced(parts,lambda a,b:f'(Checked.append {a} {b})')


def end(work):
    ps = points()
    lines = []
    for i,(a,b) in enumerate(zip(CUTS,CUTS[1:])):
        name = 'Road'+str(i)
        # branch_source reads the emitted literals back as well.
        source = axis.branch_source(ps[a:b+1],'Proof'+str(i),'road'+str(i),'leg'+str(i),OUT)
        write(work,name,source)
        lines.append('import '+name)
    lines += ['','namespace TileOp.PaperRoute','open Radial Walk','']
    for a,b,name in [(0,6,'meet'),(6,8,'leave')]:
        start,stop = CUTS[a],CUTS[b]
        xs = join([f'road{i}' for i in range(a,b)])
        witness = proof([f'leg{i}' for i in range(a,b)])
        lines += [
            f'noncomputable def {name}List : List Point := {xs}',
            f'theorem {name}Road : Checked 36 66869528 66935064 {ps[start]} {stop-start}',
            f'    {name}List {ps[stop]} :=',
            f'  {witness}','']
    lines += ['end TileOp.PaperRoute','']
    write(work,'Road','\n'.join(lines))


def prefix(route,index,name):
    """Keep whole pieces up to the last junction, then cut one piece."""
    i,j = divmod(index,JUMPS_PER_PIECE)
    xs = join([f'xs{k}' for k in range(i)]+[f'(xs{i}.take {j})'])
    terms = proof([f'piece{k}' for k in range(i)]+['part'])
    endpoint = route.points[index]
    start = route.points[i*JUMPS_PER_PIECE]
    return [
        f'noncomputable def {name}List : List Point := {xs}',
        f'theorem {name} : Checked {route.geometry} {route.points[0]} {index}',
        f'    {name}List {endpoint} := by',
        f'  have part : Checked {route.geometry} {start} {j} (xs{i}.take {j}) {endpoint} :=',
        f'    piece{i}.get_off rfl',
        f'  exact {terms}','']


def meet(work,route):
    index,branch = axis.read_branch()
    require(route.points[index]==branch[0],'wrong junction for the mirror')
    ps = points()
    past = {p:i for i,p in enumerate(route.points)}
    last = [(past[p],j) for j,p in enumerate(ps) if p in past][-1]
    require(last==(42035,1217) and route.points[42035]==AT,'wrong last meeting')
    short = route.points[:42036]+ps[1218:]
    require(len(short)==len(set(short))==42424,'expected the simple walk')
    print('Last meeting at',AT,'after 42,035 and 1,217 jumps.',flush=True)
    write(work,'ToAxis',axis.axis_source(branch))
    text = ['import Crossing','import Turn','import ToAxis','',
            'namespace TileOp.PaperRoute','open Walk Radial',
            'set_option maxRecDepth 4096','']
    text += prefix(route,index,'toFork')
    text += prefix(route,42035,'getOff')
    text += ['end TileOp.PaperRoute','']
    write(work,'Meeting','\n'.join(text))
    tail = axis.read_tail(route)
    write(work,'ToFork',axis.tail_source(tail))
    reflected,_ = axis.reflection_source(route,index)
    write(work,'Reflected',reflected.replace('import Count\n','import Tally\n'))
    return axis.joined(route,index,branch,tail)
