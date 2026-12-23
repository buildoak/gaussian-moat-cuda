# How much fits in 128 bytes?

[History](README.md) · April 2026

Give two programmers the same rule, ask one to implement it in Python and the other in C++. Compare all 128 bytes of each of fifteen reports. Every pair agrees.

Now try reading them.

## The ninth bit

The first C++ version at `20e83a2` allocated 16 ports to each face. See `tiles-maxxing/tile-cpp/include/constants.h`. A [census](docs-cuda-v1/supportive/2026-04-09-port-overflow-census.md) exposed the trouble with a fixed allowance. The next design let a busy face borrow space from a quiet one.

On the left and right we wanted to send a position, `h1`, along a face. The tile side was 256. A closed side has **257** lattice positions. We could halve the position and infer the missing bit from parity, couldn't we?

A prime exactly on the edge and one a step behind it need not have the same parity along the edge. Both can supply the first point of a contact. The [15-tile comparison](docs-cuda-v1/supportive/2026-04-10-v2-cross-validation.md) at `691a0c0` had 159 incorrect decodings out of 375 left and right contacts. The two programs had faithfully implemented the same mistake.

```sh
python3 -B - <<'PY'
print(12 >> 1, 13 >> 1)
for h in range(257):
    for group in range(128):
        a, b = ((h >> 8) << 7) | group, h & 255
        assert (a & 127, ((a >> 7) << 8) | b) == (group, h)
print("all", 257 * 128, "pairs recovered")
PY
```

Expect `6 6` and `all 32896 pairs recovered`. The repaired [C++ encoder](campaign-sqrt-40/tile-cpp/src/encode.cpp) gives the high bit of the group byte to the missing bit of `h1`. That leaves seven bits for a group number. See `7048a24` and its Python counterpart `9d0314c`. The [next comparison](docs-cuda-v1/supportive/2026-04-10-v2-crossval-1k.md) at `bf0ba9e` checked 25,627 live positions on 1,000 tiles. The little loop checks the encoding only. It says nothing about how many groups we need.

## A run that never made it to the end

`110d7da` split the CUDA work into [five kernels](campaign-sqrt-40/tile_cuda_multi_kernel/src/) for sieving, testing, compacting, joining and writing the report. The [4090 experiments](docs-cuda-v1/supportive/2026-04-11-k1-smem-sieve-extension.md) at `737c14b` tried moving the sieve tables into shared memory and extending the sieve. The longer sieve did remove work from the next kernel. It cost more than it saved at the 50,000 cutoff in that test.

The [13 April attempt](docs-cuda-v1/supportive/2026-04-13-k36-campaign-postmortem.md) at K = 36 stopped after 80,000 of 221,039 columns. About 22% of the processed tiles overflowed. An empty replacement for a failed report can sever a path. Meanwhile, looking for a crossing by going through the accumulated lists after each column made the total work grow quadratically.

`a7d1052` tracked reachability as joins happened. `2f40a71` streamed tiles in chunks. After the √36 and √40 programs split at `6b4eb4a`, `e9b68f0` gave the six-unit program 256 bytes per tile. Two more fixes mattered even with plenty of space. `7aababb` kept another row at the diagonal. `850c6ac` included primes exactly six units from a face.

A bigger report still leaves the hardest question. Which of your entries goes with mine?

[Next · Make position mean the same thing on both sheets](alignment.md)
