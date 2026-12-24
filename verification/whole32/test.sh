#!/bin/sh
# Keep the tiny receipts so the caller can inspect or replay them.
set -eu
cd "$(dirname "$0")"
: "${BUILD:=.}"
bin="$BUILD/whole32"
"$BUILD/test_primes"
"$BUILD/test_graph"
"$BUILD/norm_sum"
tmp=$(mktemp -d "$BUILD/whole32-tests.XXXXXXXX")
printf 'CLI controls in %s\n' "$tmp"

run() {
    name=$1
    shift
    "$bin" "$@" >"$tmp/$name.json" 2>"$tmp/$name.log"
}

reject() {
    reason=$1
    shift
    if "$bin" "$@" >"$tmp/rejected.json" 2>"$tmp/rejected.log"; then
        echo "Accepted invalid input $*" >&2
        exit 1
    fi
    test ! -s "$tmp/rejected.json"
    grep -Fq "$reason" "$tmp/rejected.log"
}

"$bin" --radius 8192 --parts 17 --plan >"$tmp/plan.csv"
test "$(wc -l <"$tmp/plan.csv")" -eq 18
run one --radius 8192 --dir "$tmp/one"
"$BUILD/norm_sum" 8192 >"$tmp/sum.tsv"
sum=$(cut -f5 "$tmp/sum.tsv")
test "$sum" = 64303561699861
grep -Fq "\"sum_norm_sq\":$sum," "$tmp/one.json"

# Work out of order. Leave a hole, then fill it on restart.
set -- --radius 8192 --parts 17 --dir "$tmp/cuts"
run tail "$@" --begin 10 --end 17 --jobs 2
grep -Fq '"scope":"STRIPS_ONLY"' "$tmp/tail.json"
run head "$@" --end 4
mkdir "$tmp/cuts/strip-4.cut.pending-interruption"
reject "receipt missing" "$@" --merge
reject "receipt already exists" "$@"
run resumed "$@" --resume --jobs 2
test "$(grep -c 'event=reuse ' "$tmp/resumed.log")" -eq 11
test "$(grep -c 'event=saved ' "$tmp/resumed.log")" -eq 6
run joined "$@" --merge
cmp "$tmp/one.json" "$tmp/resumed.json"
cmp "$tmp/one.json" "$tmp/joined.json"

run clean --radius 8192 --parts 17 --dir "$tmp/clean"
cmp "$tmp/one.json" "$tmp/clean.json"
for path in "$tmp"/cuts/*.cut; do
    cmp "$path" "$tmp/clean/$(basename "$path")"
done
reject "conflicting run modes" "$@" --merge --resume
reject "full range" "$@" --merge --begin 3
reject "duplicate option" "$@" --radius 8192
reject "wrong strip identity" --radius 8191 --parts 17 --dir "$tmp/cuts" --merge

# Damage copies only, leaving every real checkpoint intact.
mkdir "$tmp/bad"
bad="$tmp/bad/strip-0.cut"
set -- --radius 8192 --parts 17 --dir "$tmp/bad"
cp "$tmp/cuts/strip-1.cut" "$bad"
reject "wrong strip identity" "$@" --merge
printf 'truncated' >"$bad"
reject "bad checkpoint length" "$@" --resume
cp "$tmp/cuts/strip-0.cut" "$bad"
printf 'X' | dd of="$bad" bs=1 conv=notrunc 2>/dev/null
reject "incorrect checkpoint digest" "$@" --merge
reject "incorrect checkpoint digest" "$@" --resume
printf 'PASS single sweep, 17 strips, resume, independent replay, 10 CLI rejections\n'
