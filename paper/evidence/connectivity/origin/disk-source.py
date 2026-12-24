from pathlib import Path
import hashlib, shutil, os
src=Path(os.environ['A'])/'verification/whole32'
for f in ['build.sh','graph.hpp','whole32.cpp','primes.hpp','receipt.hpp','test_graph.cpp','test_primes.cpp','norm_sum.cpp','../direct-annulus/sha256.hpp']:
 data=(src/f).read_text()
 print(f,hashlib.sha256(data.encode()).hexdigest())
 for a,b in {
 'graph.hpp':[('sq(r) > 32','sq(r) > 26'),('sq(r) + 32 - isqrt(128','sq(r) + 26 - isqrt(104'),('p.norm() <= 32','p.norm() <= 26'),('isqrt(32 - sq(dx))','isqrt(26 - sq(dx))')],
 'whole32.cpp':[('isqrt(m + 32 + isqrt(128*m))','isqrt(m + 26 + isqrt(104*m))'),('WHOLE32_DISK_V1','NIGHT26_DISK_V1'),('k_sq\\":32','k_sq\\":26')],
 'test_graph.cpp':[('top+32-n','top+26-n'),('top <= 32','top <= 26'),('128u*u64(top)','104u*u64(top)'),('n <= 32','n <= 26'),('y) > 32) continue','y) > 26) continue'),('b{5,{{5,1}}}','b{2,{{6,1}}}'),('d² = 32','d² = 26')]
 }.get(f,[]):
  assert data.count(a)==1,a
  data=data.replace(a,b)
 Path(Path(f).name).write_text(data)
