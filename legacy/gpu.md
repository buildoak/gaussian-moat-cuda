# Can the GPU do the joining?

[History](README.md) · March 2026

Suppose a strip is three tiles wide. A path crosses the middle tile and goes no farther. Does it touch a left edge and a right edge? Yes. Does it cross the strip?

The mistake is easy to make if every tile sends the same two bits.

## Two files called gpu_uf.cu

The Rust driver in `tile-probe/crates/fat-stripe-cuda/` and the CUDA batch program `src/fat_stripe_cuda.cu` arrived in stages from `7c56d05` through `64df0af`. One further step was to give the GPU the job of assigning a common label to all primes connected within a tile. There are two useful implementations to compare.

| Revisions | What to look for in `src/gpu_uf.cu` |
|---|---|
| `8c19163` → `030b513` → `7000132` | Separate passes. The middle change removes duplicate kernel definitions at link time. The last propagates minimum labels using neighbours in both directions and compresses chains. |
| `7bf6936` → `198d4f8`, then see `864177f` | A tiled implementation. Find `gpu_uf_tile_kernel`, its shared bitmap and the prefix counts it uses to number set bits. |

```sh
rev=$(python3 legacy/resolve.py 7000132) &&
git show "$rev:src/gpu_uf.cuh" | grep 'constexpr uint32_t kNum'
rev=$(python3 legacy/resolve.py 864177f) &&
git show "$rev:src/gpu_uf.cu" | grep 'void gpu_uf_tile_kernel'
```

Expect 25 passes per round and three rounds in the first header, then the single kernel declaration in the other tree. The first design allowed 75 propagation passes. Dividing the width of a tile by the maximum jump length cannot prove that a winding path has few hops. This comparison identifies the algorithms. It cannot establish convergence on every tile.

## Which edge did we touch?

`1d8fc04` changes `prepare_boundary_merge_data` in `src/fat_stripe_cuda.cu`. Watch the bit move from every face to the relevant boundary. Compare the corrected rule with the later batching loop.

```sh
rev=$(python3 legacy/resolve.py 1d8fc04) &&
git show "$rev:src/fat_stripe_cuda.cu" | grep -E 'const bool touches_[a-z]+_boundary ='
rev=$(python3 legacy/resolve.py 48ab86d) &&
git show "$rev:src/fat_stripe_cuda.cu" | grep 'while (seam_batch_start'
```

Expect four tests against the minimum and maximum tile coordinates, then a loop bounded by `total_seams`. In our example the middle tile has `b_lo` strictly between the extreme values. It gets neither the left nor the right mark. To reach both ends we still need to join its contacts to the right components in the two neighbours.

`7d420cf` emitted compact records inside the kernel. `2139dc3` added a radial test. At `48ab86d` the driver sent batches of seams so that the whole collection did not have to fit on the device at once. `f4f9853` revisited off-axis geometry in the driver and `src/topology_prepass.cuh`. None of this fills the gaps between separate probes. The [April grid](alignment.md) tackles coverage. The later CUDA campaign uses a host collector to join reports.

[Next · Squeeze a tile into 128 bytes](packing.md)
