#!/bin/sh
set -eu
n=$((2106442*2106442+1879505*1879505))
r=0
k=33554432
while [ "$k" -gt 0 ]; do
  y=$((r+k))
  if [ "$((y*y))" -le "$((4*n*32))" ]; then r=$y; fi
  k=$((k/2))
done
lim=$((n+32+r))
./prime-count 1000000000000 "$n" "$lim"
for b in 2823055 2823071; do
  ./prime-count "$((b*b))"
  for w in 150000 200000 250000; do
    ./prime-count "$(((b-w)*(b-w)-1))"
  done
done
