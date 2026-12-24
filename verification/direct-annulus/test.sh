#!/bin/sh
set -eu
k=${1:-36}
case "$k" in 36|40) ;; *) echo "usage: sh test.sh [36|40]" >&2; exit 2 ;; esac
"${CXX:-c++}" -O2 -std=c++17 -pthread -Wall -Wextra -Werror -Wconversion -Wshadow -Wno-unused-function \
  -DDIRECT_SQ="$k" -DDIRECT_LANES="${LANES:-8}" \
  test_direct.cpp -o "test_direct$k"
"./test_direct$k"
