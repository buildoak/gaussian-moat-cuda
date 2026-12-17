#pragma once

#include <cstdint>
#include <type_traits>

namespace campaign {

// Supplement to the ordinary 256-byte report. Each point belongs to the
// proper tile containing it with left and bottom boundaries included,
// right and top excluded. The wire labels are one-based. The arrays are
// indexed by label - 1. A nonzero key packs the maximum squared distance
// and the two local coordinates, with eight bits for x then eight for y.
// At K=32 the high bits hold the squared distance. At K=34 its last two
// bits are always 01 and we omit them. Zero means no point owned here.
struct Source32Tile {
  std::uint64_t max_key[128];
  std::uint32_t count[128];
  std::uint32_t owned, inner, bad, reserved;
};
static_assert(sizeof(Source32Tile) == 1552);
static_assert(std::is_trivially_copyable_v<Source32Tile>);

// Counts concern the shell only. The central disk is accounted for separately.
struct Source32Summary {
  std::uint64_t tiles, shell_primes, inner_primes, source_primes, source_components;
  std::uint64_t max_norm_sq, a, b;
  bool meets_outer;
};

}  // namespace campaign
