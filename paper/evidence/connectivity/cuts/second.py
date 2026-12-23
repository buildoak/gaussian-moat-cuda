"""Check a candidate for the last alternative. Supply its two coordinates and the source roots."""
import csv,hashlib,json,math,os,subprocess,sys
from pathlib import Path
assert __debug__ and sys.byteorder=='little'
assert len(sys.argv)==5
x,y=map(int,sys.argv[1:3])
orig,cert=map(Path,sys.argv[3:])
R=80000000
high=R+15790
low=math.isqrt(x*x+y*y)+6
assert 13<low-R<15787
def get(p,sha):
    b=p.read_bytes()
    assert hashlib.sha256(b).hexdigest()==sha
    return b.decode()
def edit(t,a,b,n=1):
    assert t.count(a)==n,a
    return t.replace(a,b)
def save(name,s):
    with Path(name).open('x') as f:f.write(s)
def run(*cmd):
    subprocess.run(cmd,timeout=390,check=True)
def build(name,text):
    save(name+'.cpp',text)
    run('g++','-std=c++20','-O3','-Wall','-Wextra',name+'.cpp','-o',name)
c=get(orig/'component.cpp','6b8d4e12e97b91c6ea84cf2a5b7fc8395c01385f105f0e8ab190e9a561382f88')
c=edit(c,'6707370,yy=79734161',f'{x},yy={y}')
c=edit(c,'80015787',str(low))
c=edit(c,'80015781',str(low-6),2)
c=edit(c,'outer15787=','at_last_width=')
c=edit(c,',inner,outer,q.size(),n,top,xmin,xmax,ymin,ymax,',',(long long)inner,(long long)outer,q.size(),n,top,(long long)xmin,(long long)xmax,(long long)ymin,(long long)ymax,')
build('explore',c)
for r in [high,low]:run('./explore',str(r))
# Recheck all starts, landings, and moves with the seven-base verifier.
v=get(orig/'verify.py','4951562034ab612451ce9eaeda3396974d162452b85b3f0f4b35df20efdd3063')
v=edit(v,'o=r+15787','o='+str(low))
v=edit(v,'o+3,kind',str(high)+',kind')
v=edit(v,'    assert (dx,dy)==(-1,5)','    assert j>0')
v=edit(v,'(6707370,79734161)',f'({x},{y})',2)
v=edit(v,'len(seen)==51','len(seen)>0')
v=edit(v,'assert len(last)==1 and len(s)==8*1035893','assert last and len(s)%8==0')
v=edit(v,'range(15782,15789)',f'range({low-R-5},{low-R+2})')
v=edit(v,'assert list(contacts.values())==[2,1,1,1,1,1,0]','assert list(contacts.values())[-2:]==[len(last),0]')
save('walks.py',v)
run(sys.executable,'-B','walks.py')
res=json.loads(Path('checked.json').read_bytes())
# Apply the original insertion-by-width analysis to this entire closed component.
s=get(cert/'necessary.cpp','077fdd8d1585f7de86f4ed86e8a7741dcf3250ee04e42ba98312713013d4f41e')
s=edit(s,' W=15787;',f' W={low-R};')
s=edit(s,'p.size()==1035893','p.size()=='+str(res['vertices']))
s=edit(s,'assert(argc==3);toy();','assert(argc==2);toy();')
s=edit(s,'S=n,F=-1;','S=n;')
s=s.split('        if(norm2(p[i])>=sq(R+W-6))')[0]+'''
    }
    assert(g[S].size()==''' + str(res['inner_sites']) + ''');
    filtration(g,p,g[S]);
}
'''
assert 'int main(' in s
build('order',s)
run('./order',str(low)+'.sites')
rows=list(csv.DictReader(Path('component-widths.tsv').open(),delimiter='\t'))
assert [int(j['width']) for j in rows]==list(range(13,low-R+1))
assert int(rows[-1]['reached_vertices'])==res['vertices'] and int(rows[-1]['finishing_primes'])==res['outer_sites']
assert int(rows[-1]['groups_of_starts'])==1
res.update(endpoint=[x,y],last_width=low-R,joined_from=next(int(q['width']) for q in rows if q['groups_of_starts']=='1'))
save('second.json',json.dumps(res,indent=2)+'\n')
print('SECOND_PASS',low-R,res['inner_sites'],res['vertices'],res['joined_from'])
