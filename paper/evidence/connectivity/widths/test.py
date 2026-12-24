"""Compare every small width to a direct search on the corresponding induced graph."""
import math,sys,subprocess,tempfile
from pathlib import Path
from controls import geom,enumerate_graph
from table import resolve,header
assert __debug__
exe=Path('layers').resolve()
rows=cases=merged=0
def check(r,h,begin=0,length=0):
    global rows,cases,merged
    end=begin+length if length else math.isqrt((r+h)**2//2)+1
    points=geom(r,h,begin,end)[0]
    expected=[]
    for w in range(13,h+1):
        graph={p for p in points if p[0]*p[0]+p[1]*p[1]<=(r+w)**2}
        metrics,cross=enumerate_graph(r,w,graph)
        metrics['width']=w
        metrics['largest_successful_group']=max(map(len,cross),default=0)
        metrics['mergers_at_width']=0 if w==13 else expected[-1][5]-metrics['inner_components']
        expected.append(tuple(metrics[k] for k in header))
        merged+=metrics['mergers_at_width']
        rows+=1
    for step,workers in [(6,1),(17,3),(8192,2)]:
        with tempfile.TemporaryDirectory() as directory:
            p=subprocess.run([exe,*map(str,[r,h,begin,end,step,workers])],cwd=directory,check=True,
                capture_output=True,timeout=60)
            q=resolve(Path(directory))
            assert len(q)==len(expected)
            for a,b in zip(q,expected):assert a==b,(r,h,begin,step,a,b)
            cases+=1
    print('CONTROL',r,h,begin,end,sum(x[-1] for x in expected))
with tempfile.TemporaryDirectory() as d:
    bad=subprocess.run([exe,'80000000','42','56568180','56568580','6','1'],cwd=d,capture_output=True,timeout=5)
    assert bad.returncode and b'in range' in bad.stderr
    print('REJECTED outside octant')
for config in [(7,31),(101,40),(337,48),(901,39),(80000000,36,0,150),
               (80000000,76,6707306,200),(80000000,42,56568180,393),
               (80000000,34,24576,768),(80000000,40,36000000,1200)]:
    check(*config)
assert merged>0
print('GRAPH_TESTS_PASS',rows,cases,merged)
