#include "cuda_campaign/source32.cuh"

#include <cuda_runtime.h>

#include <cstddef>
#include <cstdint>

#include "cuda_campaign/campaign_constants.cuh"

namespace cuda_campaign {
namespace {

constexpr int groups = MAX_GROUPS_PER_TILE;
constexpr std::uint64_t inner_radius = 101;
constexpr std::uint64_t max_radius = k_sq_value == 34 ? 24289458 : 2823061;
constexpr int norm_shift = k_sq_value == 34 ? 2 : 0;
constexpr std::uint64_t inner_sq = inner_radius * inner_radius;
constexpr std::uint64_t last_inner =
    inner_sq + k_sq_value + campaign::floor_isqrt(4 * k_sq_value * inner_sq);
static_assert((k_sq_value == 32 || k_sq_value == 34) && S == 256 && groups == 128);
static_assert((max_radius * max_radius >> norm_shift) < (1ULL << 48));
static_assert(12 * max_radius < (1ULL << 32));

// Check K4's marks independently. On this restricted domain the outer
// comparison fits in 64 bits after rejecting gaps over 2R ceil(sqrt(K)).
__device__ unsigned marks(std::uint64_t n, std::uint64_t outer) {
  const auto gap = outer * outer + k_sq_value - n;
  const bool far = gap <= 12 * outer && gap * gap <= 4 * k_sq_value * outer * outer;
  return (n <= last_inner ? 1U : 0U) | (far ? 2U : 0U);
}

// One block per tile, one publishing thread per possible wire label.
// Keep the shared atomic operands in CUDA's native types. A zero maximum
// is unambiguous because every point in this shell has positive norm.
__global__ void census_kernel(UfBuffers uf, campaign::Source32Tile* output) {
  const unsigned t = blockIdx.x;
  const unsigned g = threadIdx.x;
  const auto tile = uf.in.d_coords[t];
  const auto size = uf.in.d_prime_count[t];
  const auto labels = uf.out.d_max_label[t];
  const auto& c = c_campaign_constants;

  __shared__ unsigned long long maxima[groups];
  __shared__ unsigned counts[groups], roots[groups], visible[groups];
  __shared__ unsigned owned, inner, bad;
  maxima[g] = 0;
  counts[g] = roots[g] = visible[g] = 0;
  if (g == 0) owned = inner = bad = 0;
  __syncthreads();

  // Do not read K3/K4's unused tails or follow roots after any overflow.
  const bool valid =
      c.K_SQ_value == k_sq_value && c.S_value == S && c.C_value == C &&
      c.R_inner == inner_radius && c.R_inner_sq == inner_sq &&
      c.R_outer >= 478 && c.R_outer <= max_radius &&
      c.R_outer_sq == c.R_outer * c.R_outer &&
      c.o_x == 0 && c.o_y == 0 && tile.i >= 0 && tile.j >= 0 &&
      tile.a_lo == std::int64_t{S} * tile.i &&
      tile.b_lo == std::int64_t{S} * tile.j &&
      tile.a_lo <= static_cast<std::int64_t>(c.R_outer) &&
      tile.b_lo <= static_cast<std::int64_t>(c.R_outer) &&
      size <= MAX_PRIMES_GPU && labels <= groups &&
      !uf.in.d_prior_overflow[t] && !uf.out.d_overflow[t];

  unsigned local_owned = 0, local_inner = 0;
  bool invalid = !valid;
  const std::size_t base = std::size_t{t} * MAX_PRIMES_GPU;
  for (unsigned i = g; valid && i < size; i += groups) {
    const auto p = uf.in.d_prime_pos[base + i];
    const auto root = uf.out.d_parent[base + i];
    if (p >= SIDE_EXP * SIDE_EXP ||
        (i != 0 && p <= uf.in.d_prime_pos[base + i - 1]) ||
        root >= size || uf.out.d_parent[base + root] != root) {
      invalid = true;
      continue;
    }

    // K3's bitmap has row b and column a. Subtract the halo on each axis.
    const int x = static_cast<int>(p % SIDE_EXP) - C;
    const int y = static_cast<int>(p / SIDE_EXP) - C;
    const auto a = tile.a_lo + x;
    const auto b = tile.b_lo + y;
    const auto n = static_cast<std::uint64_t>(a * a + b * b);
    if (a < 0 || b < a || n < inner_sq || n > c.R_outer * c.R_outer) {
      invalid = true;
      continue;
    }

    const unsigned bits = marks(n, c.R_outer);
    const bool strip = x <= C || y <= C || x >= S - C || y >= S - C;
    const auto label = uf.out.d_wire_label_by_raw_root[base + root];
    if (bits != uf.out.d_prime_geo_bits[base + i] || label > labels ||
        (label == 0 && (bits || strip))) {
      invalid = true;
      continue;
    }
    if (label != 0) {
      if (i == root) atomicAdd(&roots[label - 1], 1U);
      if (bits || strip) atomicOr(&visible[label - 1], bits | 4U);
    }

    // The halo and proper tile are closed. Only counting uses half-open
    // ownership, so an interior unlabeled component contributes exactly once
    // to the population even though no neighbor can attach to it.
    if (x < 0 || y < 0 || x >= S || y >= S) continue;
    // The K34 disk needs 50 norm bits. Every prime here has odd norm
    // (including the axis primes), hence norm 1 mod 4. Check this even
    // for unlabeled points before omitting the two fixed bits.
    if constexpr (k_sq_value == 34) {
      if ((n & 3U) != 1U) {
        invalid = true;
        continue;
      }
    }
    ++local_owned;
    local_inner += bits & 1U;
    if (label == 0) continue;
    const unsigned long long key = ((n >> norm_shift) << 16) | (x << 8) | y;
    atomicAdd(&counts[label - 1], 1U);
    atomicMax(&maxima[label - 1], key);
  }
  if (local_owned) atomicAdd(&owned, local_owned);
  if (local_inner) atomicAdd(&inner, local_inner);
  if (invalid) atomicOr(&bad, 1U);
  __syncthreads();

  // Every dense label represents exactly one visible root, even if its
  // only reason for being visible is a mark and it has no face ports.
  if (valid && (roots[g] != static_cast<unsigned>(g < labels) ||
                (visible[g] != 0) != (g < labels) ||
                (visible[g] & 3U) != uf.out.d_group_flags[256ULL * t + g])) {
    atomicOr(&bad, 1U);
  }
  __syncthreads();
  output[t].count[g] = counts[g];
  output[t].max_key[g] = maxima[g];
  if (g == 0) {
    output[t].owned = owned;
    output[t].inner = inner;
    output[t].bad = bad;
    output[t].reserved = 0;
  }
}

}  // namespace

void launch_source32(const UfBuffers& uf, campaign::Source32Tile* output,
                     int num_tiles, cudaStream_t stream) {
  census_kernel<<<num_tiles, groups, 0, stream>>>(uf, output);
}

}  // namespace cuda_campaign
