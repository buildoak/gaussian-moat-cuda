#!/bin/sh
set -eu
# Run with an already built independent verifier as argument.
v=$1
fail() {
    if printf "$1" | "$v" 1879505 2106442 /dev/stdin; then
        echo "accepted a damaged stream" >&2
        exit 1
    fi
}
printf H | "$v" 1 1 /dev/stdin
printf 'H3I' | "$v" 1 5 /dev/stdin && exit 1
fail ''
fail 'H'
fail 'HH'
fail 'H5'
fail 'Hx'
fail 'H<'
fail 'I'
fail 'H\377'
printf 'H3H' | "$v" 1 4 /dev/stdin
echo NEGATIVES_PASS
