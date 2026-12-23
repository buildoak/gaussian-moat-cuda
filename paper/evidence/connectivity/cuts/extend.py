"""Extend the two-walk checker only after its unmodified deletion and chain checks."""
import sys
from pathlib import Path
from hashlib import sha256
source=Path(sys.argv[1]).read_bytes()
assert sha256(source).hexdigest()=='6f257e5b9c52f6a61d1f8df26efba17abf40b44722179fd7b1e4c604f39212af'
s=source.decode()
def before(anchor,extra):
    global s
    assert s.count(anchor)==1
    s=s.replace(anchor,extra+'\n'+anchor)
before('    auto add=[&](int u,int w){','    vector<vector<int>> neighbors(n+1);')
before('        if(!all.count(minmax(u,w)))e.join(u,w);','        neighbors[u].push_back(w); neighbors[w].push_back(u);')
before('    cout<<"PAIR_PASS',Path(__file__).with_name('thresholds.inc').read_text())
with Path('check_thresholds.cpp').open('x') as f:f.write(s)
