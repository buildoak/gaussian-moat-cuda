#pragma once

#include "campaign/source32.h"
#include "cuda_campaign/kernels.cuh"

namespace cuda_campaign {

// Run on K4's stream while the compressed roots, wire labels, and positions
// are still live. Only the separate census buffer is written.
void launch_source32(const UfBuffers& uf, campaign::Source32Tile* output,
                     int num_tiles, cudaStream_t stream);

}  // namespace cuda_campaign
