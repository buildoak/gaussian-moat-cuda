#!/bin/sh
# Two full counts and a check of the differences by direct sieving.
set -eu
cd "$(dirname "$0")"
case "$#-${1-}" in
  0-) all=yes ;;
  1---tail) all=no ;;
  *) echo "usage: sh check-34.sh [--tail]" >&2; exit 2 ;;
esac
work=$(mktemp -d "${TMPDIR:-/tmp}/disk34.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
compile() {
  "${CXX:-c++}" -std=c++17 -O3 -Wall -Wextra -Wpedantic -DLARGE_DISK "$1.cpp" -o "$work/$1"
}

compile boundary
"$work/boundary" < counts/disk34.tsv > "$work/tail"
cmp counts/tail34.txt "$work/tail"
cat "$work/tail"
if [ "$all" = yes ]; then
  compile prime-count
  compile meissel
  "$work/prime-count"
  n=$((3587889*3587889+24023000*24023000))
  r=0
  bit=536870912
  while [ "$bit" -gt 0 ]; do
    y=$((r+bit))
    if [ "$((y*y))" -le "$((136*n))" ]; then r=$y; fi
    bit=$((bit/2))
  done
  "$work/prime-count" "$n" "$((n+34+r))" "$((24289458*24289458))" > "$work/ordinary"
  cmp counts/disk34.tsv "$work/ordinary"
  "$work/meissel" < "$work/ordinary" > "$work/second"
  cmp "$work/ordinary" "$work/second"
  cat "$work/second"
  echo "PASS two independent counts in one octant at all three K=34 cutoffs."
fi
