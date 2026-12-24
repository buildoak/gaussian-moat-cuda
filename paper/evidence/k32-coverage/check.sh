#!/bin/sh
# Recalculate prime counts, coverage rates and exact bad-zone checks.
set -eu

if [ "$#" -gt 1 ]; then
  echo "Usage: sh check.sh [path/to/tile_sample_check]" >&2
  exit 2
fi
checker=
if [ "$#" = 1 ]; then
  case "$1" in
    /*) checker="$1" ;;
    *) checker="$PWD/$1" ;;
  esac
  test -x "$checker" || { echo "Missing executable $checker" >&2; exit 2; }
fi

cd "$(dirname "$0")"
src=$PWD
work=$(mktemp -d "${TMPDIR:-/tmp}/k32-check.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
trap 'exit 1' HUP INT TERM
for name in prime-count meissel boundary; do
  "${CXX:-c++}" -std=c++17 -O3 -Wall -Wextra -Wpedantic "$name.cpp" -o "$work/$name"
done
(
  cd "$work"
  ./prime-count
  ./prime-count "$((101*101-1))" "$((2823061*2823061))" > replay32.tsv
  cmp replay32.tsv "$src/counts/replay32.tsv"
  tail -n 1 replay32.tsv > outer.tsv
  ./meissel < outer.tsv > outer-meissel.tsv
  cmp outer.tsv outer-meissel.tsv
  sh "$src/run-count.sh" > exact.tsv
  cmp exact.tsv "$src/counts/exact-residue-counts.tsv"
  ./meissel < exact.tsv > meissel.tsv
  cmp exact.tsv meissel.tsv
  cmp meissel.tsv "$src/counts/meissel.tsv"
  ./boundary < exact.tsv > direct.txt
  cmp direct.txt "$src/counts/direct-boundary.txt"
)
node k32-summary.mjs > "$work/coverage.json"
cmp k32-coverage.json "$work/coverage.json"
echo "PASS two independent counts at 12 large cutoffs, direct enumeration at the small cutoff, five direct interval checks, six profiles, all bad-zone candidates and coverage rates."
if [ -n "$checker" ]; then
  for f in records/*.samples.jsonl; do
    "$checker" --samples "$f" --manifest "${f%.samples.jsonl}.sample-manifest.json"
  done
else
  echo "Read six saved sample-check logs. Supply the tile_sample_check executable to recompute the 3,072 sample reports."
fi
