"""Check the tail of each archived distribution and rebuild the largest saved letter.

Run with Python 3.10+, normal assertions enabled. Optionally pass the repository root.
No compiler, packages, or GPU needed. Reconstructs one maximal-port letter per
geometry in full. Accepts only the specified, wholly interior sample tiles.
"""
import gzip
import hashlib
import json
import math
from pathlib import Path
import sys

if not __debug__:
    raise SystemExit('Assertions must be enabled.')


def repository():
    if len(sys.argv) > 2:
        raise SystemExit(f'Usage: {Path(sys.argv[0]).name} [repository-root]')
    return Path(sys.argv[1]).resolve() if len(sys.argv) == 2 else Path(__file__).resolve().parents[3]


def prime(n):
    """Twelve prime bases suffice here by Sorenson and Webster, Theorem 1.1."""
    assert 37 < n < 2**64
    bases = (2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)
    if any(n % p == 0 for p in bases):
        return False
    t = n - 1
    s = (t & -t).bit_length() - 1
    for a in bases:
        v = pow(a, t >> s, n)
        if v in (1, n-1):
            continue
        for _ in range(1,s):
            v = v*v % n
            if v == n-1:
                break
        else:
            return False
    return True


def parts(sites, jumps):
    unseen = set(sites)
    while unseen:
        root = unseen.pop()
        pending = [root]
        group = {root}
        while pending:
            x,y = pending.pop()
            for a,b in jumps:
                q=x+a,y+b
                if q in unseen:
                    unseen.remove(q)
                    group.add(q)
                    pending.append(q)
        yield group


def partition(labels):
    first = {}
    return [first.setdefault(t,len(first)+1) for t in labels]


def rebuild(tile, rec, geom):
    k=geom['k_sq']
    c=math.isqrt(k)
    x,y=256*tile['i'],256*tile['j']
    assert (x,y) == (tile['a_lo'],tile['b_lo']) and 0<x-c<x+256+c<y-c
    # The entire halo is farther than one jump from either boundary.
    assert (x-c)**2+(y-c)**2 > (geom['r_inner']+c+1)**2
    assert (x+256+c)**2+(y+256+c)**2 < (geom['r_outer']-c-1)**2
    assert not any(rec['inner_flags']+rec['outer_flags']) and rec['tile_flags']==0
    side=range(-c,257+c)
    vertices={(a,b) for a in side for b in side if prime((x+a)**2+(y+b)**2)}
    jumps=[(a,b) for a in range(-c,c+1) for b in range(-c,c+1) if 0<a*a+b*b<=k]
    groups=list(parts(vertices,jumps))
    labels={p:j for j,S in enumerate(groups) for p in S}
    reps=[]
    n=[]
    for d,offset in [(1,0),(1,256),(0,0),(0,256)]:
        strip={p for p in vertices if abs(p[d]-offset)<=c}
        def order(p): return p[1-d],p[d]
        ports=sorted([min(S,key=order) for S in parts(strip,jumps)],key=order)
        reps.extend(ports)
        n.append(len(ports))
    actual=[labels[p] for p in reps]
    saved=rec['face_groups']
    assert n==rec['n'] and all(1<=v<=128 for v in saved[:sum(n)])
    assert partition(actual)==partition(saved[:sum(n)])
    assert len(saved)==192 and not any(saved[sum(n):])
    last=[(i+1,list(p)) for i,p in enumerate(reps) if labels[p]==actual[-1]]
    if k==40:
        assert (len(vertices),len(groups),len(set(actual)))==(2172,111,65)
        assert last==[(55,[254,261]),(113,[254,261])]
        assert saved[54]==saved[112]==64 and len(groups[actual[-1]])==1
        a,b=x+254,y+261
        assert (a,b)==(432293374,737819141)
        assert [(da,db) for da,db in jumps if prime((a+da)**2+(b+db)**2)]==[(-2,2),(-2,6)]
    return dict(halo_primes=len(vertices), halo_components=len(groups), kept=len(set(actual)),
                counts=n, final_label=saved[sum(n)-1], positions_sharing_last_label=last)


def histogram(stats,key,N):
    h=stats['distributions'][key]
    b={f['value']:f['count'] for f in h['buckets']}
    assert len(b)==len(h['buckets']) and all(c>0 for c in b.values())
    assert h['observed_min']==min(b) and h['observed_max']==max(b)
    assert sum(b.values())==N==h['sample_count']==h['total_count']
    return b


def report(directory, row):
    m=row['measurement']
    r=m['radii']
    t=m['tiles']
    N=t['active']
    assert N==t['ingested']==t['produced'] and not m['early_exit_enabled'] and not m['early_exit_taken']
    st=m['stats_v2']
    ports=histogram(st,'total_port_counts',N)
    groups=histogram(st,'group_counts',N)
    one=histogram(st,'max_face_port_counts',N)
    assert max(ports)<=192 and max(groups)<=128
    high=st['high_pressure'][0]
    assert high['total_port_count']==max(ports) and ports[max(ports)]==1
    h=row['original_sha256']['samples.tiles.jsonl']
    data=gzip.decompress((directory/(h+'.samples.gz')).read_bytes())
    assert hashlib.sha256(data).hexdigest()==h
    saved=list(map(json.loads,data.splitlines()))
    assert len(saved)==512
    [extreme]=[s for s in saved if sum(s['tileop']['n'])==max(ports)]
    assert extreme['tile']['i']==high['tile_i'] and extreme['tile']['j']==high['tile_j']
    assert extreme['sample_class']=='high_pressure'
    assert all(extreme[k]==v for k,v in r.items())
    actual=rebuild(extreme['tile'],extreme['tileop'],r)
    assert actual['counts']==high['face_port_counts'] and actual['kept']==high['group_count']
    total=sum(c*v for v,c in ports.items())
    return dict(geometry=r, N=N, total_port_entries=total, mean=total/N,
                above96=sum(c for v,c in ports.items() if v>96),
                above112=sum(c for v,c in ports.items() if v>112), max_ports=max(ports),
                max_groups=max(groups), max_one_face=max(one), blank=ports.get(0,0),
                grid_index=high['tile_index'], sample_sha256=h,
                address=extreme['tile'], **actual)


def letters(d):
    root=json.loads((d/'records.json').read_text())
    checks={f'{k}/{i}':report(d,root[k]['rows'][i]) for k,i in
            [('k40',0),('spread',0),('spread',1),('spread',2),('replay32',1)]}
    return checks


if __name__=='__main__':
    print(json.dumps(letters(repository()/'paper/evidence/release/measurements'),indent=2))
