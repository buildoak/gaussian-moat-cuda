"""Kernel-check the proposed labels in small groups of columns."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import os
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT))
from check import index, inspect, require

IMPORT = re.compile(r'Enclosure|Atlas|Best|Result|Ledger|Gradient|Prices|List\d{3}|AllPages|Erase|Ends|Cost|Race|Bound')


def verify(work, prior, names):
    env = dict(os.environ, LEAN_PATH=os.pathsep.join(map(str,[work,prior])),LEAN_NUM_THREADS='1')
    digest = sha256()
    totals = Counter()
    ready = {'Enclosure','Atlas','Best','Result'}
    for name in names:
        src = work/(name+'.lean')
        original = src.read_bytes()
        digest.update(name.encode()+b'\0'+original+b'\0')
        deps, claims = index(original.decode(),modules=IMPORT)
        require(set(deps)<=ready,'unexpected import')
        for dep in deps:
            require(any((p/(dep+'.olean')).is_file() for p in (work,prior)),
                    'missing proof of '+dep)
        require(b'#print axioms' not in original,'repeated audit')
        checks = ''.join(f'#print axioms {claim}\n' for claim,_ in claims)
        cmd = ['lean','--trust=0','-j1','-s131072','-DautoImplicit=false','-DwarningAsError=true',
               '-o',name+'.olean',src.name]
        try:
            src.write_bytes(original+b'\n'+checks.encode())
            run = subprocess.run(cmd,cwd=work,env=env,stdout=subprocess.PIPE,text=True)
        finally:
            src.write_bytes(original)
        if run.returncode:
            print(run.stdout)
            run.check_returncode()
        totals.update(inspect(run.stdout,claims))
        ready.add(name)
        print('PASS',src.name,f'({len(claims)})',flush=True)
    print('Theorems',dict(sorted(totals.items())))
    print('Source SHA-256',digest.hexdigest(),flush=True)
