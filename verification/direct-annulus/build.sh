#!/bin/sh
set -eu
k=${1:-36}
case "$k" in 36|40) ;; *) echo "usage: sh build.sh [36|40]" >&2; exit 2 ;; esac
if command -v sha256sum >/dev/null; then
  src=$(cat direct.cpp seam.hpp sha256.hpp | sha256sum)
else
  src=$(cat direct.cpp seam.hpp sha256.hpp | shasum -a 256)
fi
src=${src%% *}
printf 'Source SHA-256 %s\n' "$src"
"${CXX:-c++}" -std=c++17 -O3 -DNDEBUG -pthread -Wall -Wextra -Werror -Wconversion -Wshadow \
    -DDIRECT_SQ="$k" -DDIRECT_LANES="${LANES:-8}" "-DDIRECT_SOURCE_SHA=\"$src\"" direct.cpp -o "direct$k"
