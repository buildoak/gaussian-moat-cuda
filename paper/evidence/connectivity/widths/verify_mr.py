# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
import subprocess,random
from controls import prime,checks
rng=random.Random(2864)
a=[i for i in range(3,100001,2)]
a.extend(2*rng.randrange(5000000000000000)+1 for _ in range(25000))
a.extend(6400000000000001+2*rng.randrange(1263310000000) for _ in range(25000))
a.extend([341550071728321, 2152302898747, 1373653, 25326001, 3215031751, 3474749660383, 6402525242690821, 6402525242690823])
p=subprocess.run(['./primal_check'],input="".join(f"{x}\n" for x in a),text=True,capture_output=True,check=True)
b=list(map(int,p.stdout.split()))
assert len(a)==len(b)
for x,y in zip(a,b):assert prime(x)==bool(y),(x,y)
print('MR_PASS',len(a),sum(b),flush=True)
checks(80000000,[15782,15787,15788,15790],6707358,6707383)
