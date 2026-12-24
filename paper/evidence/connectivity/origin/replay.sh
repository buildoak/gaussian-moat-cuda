#!/bin/sh
# Read the three submitted walks and regenerate the stride-256 shortcut.
set -eu
umask 077
: "${1:?provide a new output directory}"
here=$(cd "$(dirname "$0")" && pwd)
mkdir "$1"
cd "$1"
for src in verify26 verify32 shorten; do
    "${CXX:-c++}" -std=c++20 -O3 "$here/$src.cpp" -o "$src"
done
sh "$here/test.sh" ./verify32 > negatives.txt 2>&1
grep -Fx NEGATIVES_PASS negatives.txt
for file in k26 k32 trial-0-256 k32-s256; do
    gzip -dc "$here/$file.walk.gz" > "$file.walk"
done
./shorten trial-0-256.walk regenerated.walk
cmp regenerated.walk k32-s256.walk
./verify26 376039 943460 k26.walk > k26.txt
./verify32 1879505 2106442 k32.walk > k32.txt
./verify32 1879505 2106442 k32-s256.walk > k32-s256.txt
for file in k26 k32 k32-s256; do
    cmp "$here/$file.txt" "$file.txt"
    head -1 "$file.txt"
done
