#!/bin/sh
# Linux, little endian, g++ with 128-bit integer support. This is a full component replay.
set -eu
umask 077
ulimit -c 0
: "${1:?provide a new output directory}"
src=$(cd "$(dirname "$0")" && pwd)
data=$(cd "$src/../../../diagrams/data" && pwd)
mkdir "$1"
cd "$1"
root=$PWD
mkdir first second merger
: "${PY:=python3}"

# Keep the enumeration source intact. Linux int64_t can be long rather than long long.
cd first
"$PY" -B - "$src/component.cpp" <<'PY'
from pathlib import Path
from hashlib import sha256
import sys
assert __debug__ and sys.byteorder == 'little'
text = Path(sys.argv[1]).read_bytes()
assert sha256(text).hexdigest() == '6b8d4e12e97b91c6ea84cf2a5b7fc8395c01385f105f0e8ab190e9a561382f88'
old = b',inner,outer,q.size(),n,top,xmin,xmax,ymin,ymax,'
new = b',(long long)inner,(long long)outer,q.size(),n,top,(long long)xmin,(long long)xmax,(long long)ymin,(long long)ymax,'
assert text.count(old) == 1
Path('component.cpp').write_bytes(text.replace(old, new))
PY
g++ -std=c++20 -O3 component.cpp -o component
./component 80015790
./component 80015787
"$PY" -B "$src/verify.py"
cmp checked.json "$src/component.json"
for tool in last necessary pair check_pair flood; do
    g++ -std=c++20 -O3 "$src/$tool.cpp" -o "$tool"
done
./last
cp "$src/walk.xy" .
./necessary 80015787.sites walk.xy
cmp component-widths.tsv "$src/widths-51.tsv"
./pair 80015787.sites
for f in A.xy B.xy required-edges.tsv required-interior.tsv; do cmp "$f" "$data/$f"; done
./check_pair 80015787.sites A.xy B.xy > proof.log
cmp proof.log "$data/proof.log"
"$PY" -B "$src/review_pair.py" .
# These two valid crossings have 7,000 common edges. Some allow detours.
if ./check_pair 80015787.sites A.xy walk.xy > rejected.txt 2>&1; then
    echo "The control pair was accepted" >&2
    exit 1
fi
grep -F 'roots.insert(now).second' rejected.txt
"$PY" -B "$src/extend.py" "$src/check_pair.cpp"
g++ -std=c++20 -O3 check_thresholds.cpp -o thresholds
./thresholds 80015787.sites A.xy B.xy
cmp deletions.tsv "$data/deletions.tsv"
./flood 80015787.sites deletions.tsv > flood.tsv
cmp flood.tsv "$data/flood.tsv"

cd "$root/second"
"$PY" -B "$src/second.py" 45917485 65529274 "$src" "$src"
cmp second.json "$src/second.json"
cmp component-widths.tsv "$src/widths-152.tsv"
"$PY" -B "$src/last_two.py" "$src" ../first/80015787.sites 80015636.sites
cmp candidates-15636.tsv "$src/candidates-15636.tsv"
cut -f1-6 "$data/deletions.tsv" > expected.tsv
cmp candidates-15787.tsv expected.tsv
g++ -std=c++20 -O3 "$src/second_flood.cpp" -o second_flood
./second_flood 80015636.sites candidates-15636.tsv > second.tsv
cmp second.tsv "$src/second.tsv"

cd "$root/merger"
"$PY" -B "$src/second.py" 49000793 63245550 "$src" "$src"
cp "$data/meeting.xy" "$src/classes.tsv" "$src/groups.json" .
"$PY" -B "$src/meeting.py" . 80006738.sites > meeting.txt
cmp meeting.txt "$src/meeting.txt"
echo 'PASS (three components and all deletion trials)'
