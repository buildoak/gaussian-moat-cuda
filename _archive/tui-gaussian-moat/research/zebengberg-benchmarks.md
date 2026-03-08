rm -r obj/ gintsieve ginttest gintmoat
rm: gintsieve: No such file or directory
rm: ginttest: No such file or directory
rm: gintmoat: No such file or directory
make: *** [clean] Error 1
maketext
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/BaseSieve.cpp -o obj/BaseSieve.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/OctantSieve.cpp -o obj/OctantSieve.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/OctantDonutSieve.cpp -o obj/OctantDonutSieve.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/BlockSieve.cpp -o obj/BlockSieve.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/BlockDonutSieve.cpp -o obj/BlockDonutSieve.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/SectorSieve.cpp -o obj/SectorSieve.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/OctantMoat.cpp -o obj/OctantMoat.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/SegmentedMoat.cpp -o obj/SegmentedMoat.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/VerticalMoat.cpp -o obj/VerticalMoat.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/gintsieve.cpp -o obj/gintsieve.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -o gintsieve obj/BaseSieve.o obj/OctantSieve.o obj/OctantDonutSieve.o obj/BlockSieve.o obj/BlockDonutSieve.o obj/SectorSieve.o obj/OctantMoat.o obj/SegmentedMoat.o obj/VerticalMoat.o obj/gintsieve.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/ginttest.cpp -o obj/ginttest.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -o ginttest obj/BaseSieve.o obj/OctantSieve.o obj/OctantDonutSieve.o obj/BlockSieve.o obj/BlockDonutSieve.o obj/SectorSieve.o obj/OctantMoat.o obj/SegmentedMoat.o obj/VerticalMoat.o obj/ginttest.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -c src/gintmoat.cpp -o obj/gintmoat.o
clang++ -std=c++11 -stdlib=libc++ -I include/ -o gintmoat obj/BaseSieve.o obj/OctantSieve.o obj/OctantDonutSieve.o obj/BlockSieve.o obj/BlockDonutSieve.o obj/SectorSieve.o obj/OctantMoat.o obj/SegmentedMoat.o obj/VerticalMoat.o obj/gintmoat.o
bash
ls -lh gintsieve gintmoat ginttest
text
-rwxr-xr-x  1 user  staff   355K Feb 26 16:56 ./vendor/gaussian-integer-sieve/gintmoat
-rwxr-xr-x  1 user  staff   356K Feb 26 16:56 ./vendor/gaussian-integer-sieve/gintsieve
-rwxr-xr-x  1 user  staff   378K Feb 26 16:56 ./vendor/gaussian-integer-sieve/ginttest
gintsievebash
python3 - <<'PY'
import subprocess, time, statistics
cwd='./vendor/gaussian-integer-sieve'
bounds=[10_000,100_000,1_000_000]
repeats=7
print('bound,count_all_associates,count_first_quadrant,mean_s,min_s,max_s,runs_s')
for n in bounds:
    times=[]
    count=None
    for _ in range(repeats):
        t0=time.perf_counter()
        p=subprocess.run(['./gintsieve',str(n),'-c'],cwd=cwd,capture_output=True,text=True,check=True)
        dt=time.perf_counter()-t0
        times.append(dt)
        c=int(p.stdout.strip())
        count=c if count is None else count
    print(n, count, count//4, statistics.mean(times), min(times), max(times), times)
PY
text
COMMAND_TEMPLATE: ./gintsieve <BOUND> -c
REPEATS_PER_BOUND: 7

bound,count_all_associates,count_first_quadrant,mean_s,min_s,max_s,runs_s
10000,4928,1232,0.001978,0.001771,0.002160,0.002160;0.001923;0.001785;0.001983;0.001771;0.002084;0.002141
100000,38404,9601,0.002138,0.001977,0.002855,0.002116;0.002008;0.002029;0.001977;0.001984;0.001997;0.002855
1000000,313752,78438,0.004368,0.004200,0.005179,0.004200;0.004216;0.004209;0.004237;0.005179;0.004320;0.004218
-c/--countcount_all_associates / 4bash
./gintsieve 1000 -p
./gintsieve 10000 -p
./gintsieve 100000 -p
./gintsieve 1000000 -p
text
--- n=1000 ---
Total number of primes printed: 167
--- n=10000 ---
Total number of primes printed: 1232
--- n=100000 ---
Total number of primes printed: 9601
--- n=1000000 ---
Total number of primes printed: 78438
gintmoatbash
./gintmoat 2
./gintmoat 3
./gintmoat 2 --segmented
./gintmoat 4.3 --segmented
./gintmoat 2 120 --vertical
text
COMMAND: ./gintmoat 2
EXIT_CODE: 0
ELAPSED_S: 0.003231
STDOUT:

STDERR:
The main connected component has size: 92
The farthest out prime in component has coordinates: 42 17
---
COMMAND: ./gintmoat 3
EXIT_CODE: 0
ELAPSED_S: 0.019491
STDOUT:

STDERR:
The main connected component has size: 380
The farthest out prime in component has coordinates: 84 41
---
COMMAND: ./gintmoat 2 --segmented
EXIT_CODE: 1
ELAPSED_S: 0.001924
STDOUT:

STDERR:
Jump size is too small; instead call OctantMoat.
---
COMMAND: ./gintmoat 4.3 --segmented
EXIT_CODE: 0
ELAPSED_S: 4.396069
STDOUT:

STDERR:


The main connected component has size: 2386129
---
COMMAND: ./gintmoat 2 120 --vertical
EXIT_CODE: 0
ELAPSED_S: 0.575571
STDOUT:

STDERR:
Gaussian moat present from real-axis to boundary of the first octant.
The connected component arising from a jump size of 2 is finite.
---
./gintmoat 2 --segmented1Jump size is too small; instead call OctantMoat.bash
cd ./vendor/gaussian-integer-sieve
pip3 install -e .
text
Obtaining file:///path/to/vendor/gaussian-integer-sieve
  Installing build dependencies: started
  Installing build dependencies: finished with status 'done'
  Checking if build backend supports build_editable: started
  Checking if build backend supports build_editable: finished with status 'done'
  Getting requirements to build editable: started
  Getting requirements to build editable: finished with status 'done'
  Preparing editable metadata (pyproject.toml): started
  Preparing editable metadata (pyproject.toml): finished with status 'done'
Requirement already satisfied: numpy in /path/to/python/site-packages (from gaussianprimes==1.0.1) (2.2.5)
Collecting matplotlib (from gaussianprimes==1.0.1)
  Downloading matplotlib-3.10.8-cp311-cp311-macosx_11_0_arm64.whl.metadata (52 kB)
Requirement already satisfied: setuptools in /path/to/python/site-packages (from gaussianprimes==1.0.1) (82.0.0)
Collecting Cython (from gaussianprimes==1.0.1)
  Using cached cython-3.2.4-cp311-cp311-macosx_11_0_arm64.whl.metadata (7.5 kB)
Requirement already satisfied: sympy in /path/to/python/site-packages (from gaussianprimes==1.0.1) (1.14.0)
Collecting contourpy>=1.0.1 (from matplotlib->gaussianprimes==1.0.1)
  Downloading contourpy-1.3.3-cp311-cp311-macosx_11_0_arm64.whl.metadata (5.5 kB)
Collecting cycler>=0.10 (from matplotlib->gaussianprimes==1.0.1)
  Downloading cycler-0.12.1-py3-none-any.whl.metadata (3.8 kB)
Requirement already satisfied: fonttools>=4.22.0 in /path/to/python/site-packages (from matplotlib->gaussianprimes==1.0.1) (4.61.1)
Collecting kiwisolver>=1.3.1 (from matplotlib->gaussianprimes==1.0.1)
  Downloading kiwisolver-1.4.9-cp311-cp311-macosx_11_0_arm64.whl.metadata (6.3 kB)
Requirement already satisfied: packaging>=20.0 in /path/to/python/site-packages (from matplotlib->gaussianprimes==1.0.1) (25.0)
Requirement already satisfied: pillow>=8 in /path/to/python/site-packages (from matplotlib->gaussianprimes==1.0.1) (12.1.0)
Requirement already satisfied: pyparsing>=3 in /path/to/python/site-packages (from matplotlib->gaussianprimes==1.0.1) (3.3.2)
Requirement already satisfied: python-dateutil>=2.7 in /path/to/python/site-packages (from matplotlib->gaussianprimes==1.0.1) (2.9.0.post0)
Requirement already satisfied: six>=1.5 in /path/to/python/site-packages (from python-dateutil>=2.7->matplotlib->gaussianprimes==1.0.1) (1.17.0)
Requirement already satisfied: mpmath<1.4,>=1.1.0 in /path/to/python/site-packages (from sympy->gaussianprimes==1.0.1) (1.3.0)
Using cached cython-3.2.4-cp311-cp311-macosx_11_0_arm64.whl (3.0 MB)
Downloading matplotlib-3.10.8-cp311-cp311-macosx_11_0_arm64.whl (8.1 MB)
   ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━ 8.1/8.1 MB 73.4 MB/s  0:00:00
Downloading contourpy-1.3.3-cp311-cp311-macosx_11_0_arm64.whl (270 kB)
Downloading cycler-0.12.1-py3-none-any.whl (8.3 kB)
Downloading kiwisolver-1.4.9-cp311-cp311-macosx_11_0_arm64.whl (65 kB)
Building wheels for collected packages: gaussianprimes
  Building editable for gaussianprimes (pyproject.toml): started
  Building editable for gaussianprimes (pyproject.toml): finished with status 'done'
  Created wheel for gaussianprimes: filename=gaussianprimes-1.0.1-0.editable-cp311-cp311-macosx_15_0_arm64.whl size=14590 sha256=1b73a0f412e20aca18274fab9e9be8be0368c09863c4a1d7f0dbbf381d3c6967
  Stored in directory: /private/var/folders/m5/snvb1sb503vbhz8p8g1llfdr0000gn/T/pip-ephem-wheel-cache-xhfsnc20/wheels/dc/74/e5/c1d84d5f3f96dea9b7038ccc5b4119b8f7d4a2947aa32b6e87
Successfully built gaussianprimes
Installing collected packages: kiwisolver, Cython, cycler, contourpy, matplotlib, gaussianprimes

Successfully installed Cython-3.2.4 contourpy-1.3.3 cycler-0.12.1 gaussianprimes-1.0.1 kiwisolver-1.4.9 matplotlib-3.10.8
bash
python3 - <<'PY'
import time, gaussianprimes as gp
print('import gaussianprimes as gp: OK')
start=time.perf_counter(); c=gp.count(10000); dt=time.perf_counter()-start
print(f'gp.count(10000) -> {c} (elapsed_s={dt:.6f})')
start=time.perf_counter(); p=gp.gprimes(1000); dt=time.perf_counter()-start
print(f'gp.gprimes(1000).shape -> {p.shape} (elapsed_s={dt:.6f})')
print('gp.gprimes(1000) first 10 columns:')
print(p[:, :10])
PY
text
import gaussianprimes as gp: OK
gp.count(10000) -> 4928 (elapsed_s=0.000038)
gp.gprimes(1000).shape -> (2, 167) (elapsed_s=0.000030)
gp.gprimes(1000) first 10 columns:
[[1 2 1 3 3 2 4 1 5 2]
 [1 1 2 0 2 3 1 4 2 5]]
