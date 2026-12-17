#!/bin/sh
# Build in the source directory. Output files go in BUILD (default: current directory).
set -eu
cd "$(dirname "$0")"
: "${CXX:=c++}"
: "${BUILD:=.}"
: "${SHA_DIR:=../direct-annulus}"
if command -v sha256sum >/dev/null; then
    digest() { sha256sum; }
else
    digest() { shasum -a 256; }
fi
set -- whole32.cpp graph.hpp receipt.hpp primes.hpp "$SHA_DIR/sha256.hpp"
for file do test -f "$file" || { echo "Missing source $file" >&2; exit 2; }; done
src=$(cat "$@" | digest | awk '{print $1}')
printf 'Whole32 source SHA-256 %s\n' "$src"
mkdir -p "$BUILD"
set -- -std=c++20 -O3 -DNDEBUG -Wall -Wextra -Werror -pthread -I"$SHA_DIR" "-DWHOLE32_SOURCE_SHA=\"$src\""
"$CXX" "$@" whole32.cpp -o "$BUILD/whole32"
"$CXX" "$@" test_primes.cpp -o "$BUILD/test_primes"
"$CXX" "$@" test_graph.cpp -o "$BUILD/test_graph"
"$CXX" "$@" norm_sum.cpp -o "$BUILD/norm_sum"
