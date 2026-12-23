"""Recover exact crossing statistics by reversing the weighted graph merges."""
import csv
from collections import Counter,defaultdict
from pathlib import Path
import sys
assert __debug__
header='width vertices edges components inner_sites inner_components successful_starts crossing_components largest_successful_group mergers_at_width'.split()
def table(folder,kind):
    with (folder/(kind+'.tsv')).open() as f:
        for row in csv.reader(f,delimiter='\t'):
            if row[0] in ('width','last_width'):continue
            yield tuple(map(int,row))
def resolve(folder):
    steps=list(table(folder,'steps'))
    h=steps[-1][0]
    assert [z[0] for z in steps]==list(range(13,h+1))
    events=defaultdict(list)
    ends=defaultdict(Counter)
    inner=groups=0
    for w,a,b,n in table(folder,'merges'):
        assert 13<w<=h and 0<a<=b and n>0
        events[w].append((a,b,n))
    for w,m,n in table(folder,'expiry'):
        assert 6<=w<=h+6 and n>0 and m>0 and m not in ends[w]
        ends[w][m]=n
        inner+=m*n
        groups+=n
    live=Counter()
    live_n=live_mass=0
    result=[]
    for w in range(h+6,12,-1):
        for m,n in ends[w].items():
            live[m]+=n
            live_n+=n
            live_mass+=m*n
        if w>h:continue
        k,v,e,cc,cross=steps[w-13]
        assert k==w and 0<=cross<=e and 0<=live_n<=groups<=cc<=v and live_n<=live_mass<=inner
        count=sum(n for a,b,n in events[w])
        result.append((w,v,e,cc,inner,groups,live_mass,live_n,max(live,default=0),count))
        # Reverse all unions at this width together. Their intermediate group sizes cancel.
        net=Counter()
        for a,b,n in events[w]:
            net[a]+=n
            net[b]+=n
            net[a+b]-=n
        assert sum(net.values())==count and sum(k*v for k,v in net.items())==0
        for m,n in net.items():
            live[m]+=n
            assert live[m]>=0,(w,m,n)
            if live[m]==0:del live[m]
        groups+=count
        live_n+=count
    assert sum(live.values())==live_n and sum(m*n for m,n in live.items())==live_mass
    return list(reversed(result))
if __name__=='__main__':
    out=csv.writer(sys.stdout,delimiter='\t',lineterminator='\n')
    out.writerow(header)
    out.writerows(resolve(Path(sys.argv[1])))
