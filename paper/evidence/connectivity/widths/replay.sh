#!/bin/sh
# Rebuild the curves of both weighted sweeps from their saved statistics.
set -eu
umask 077
: "${1:?provide a new output directory}"
here=$(cd "$(dirname "$0")" && pwd)
mkdir "$1"
cd "$1"
"${PY:-python3}" -B "$here/table.py" "$here" > curve.tsv
cmp "$here/counts.tsv" curve.tsv
for file in steps merges; do
    gzip -dc "$here/alternate/$file.tsv.gz" > "$file.tsv"
done
# The expiry tables were identical. Store a single copy.
cp "$here/expiry.tsv" .
"${PY:-python3}" -B "$here/table.py" . > counts.tsv
"${PY:-python3}" -B "$here/repartition.py" "$here" .
