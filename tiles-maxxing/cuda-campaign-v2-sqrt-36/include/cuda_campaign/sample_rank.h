#pragma once
#include <cstdint>

namespace cuda_campaign {

// Stafford's Mix13, the finalizer used in SplitMix64. Unsigned wraparound
// is intentional. Both multipliers are odd and the xor-shifts invertible.
constexpr std::uint64_t sample_mix(std::uint64_t x) noexcept {
  x = (x ^ (x >> 30)) * 0xbf58476d1ce4e5b9ULL;
  x = (x ^ (x >> 27)) * 0x94d049bb133111ebULL;
  return x ^ (x >> 31);
}

// At fixed stratum, geometry and seed this permutes the packed coordinate
// space. Plain hash-combine gave nearby tiles similar ranks and clustered
// the lowest ranks into just a few columns on large annuli.
constexpr std::uint64_t sample_rank(std::int32_t i, std::int32_t j,
                                    std::uint64_t inner, std::uint64_t outer,
                                    std::uint64_t seed, std::uint64_t stratum) noexcept {
  const auto salt = sample_mix(sample_mix(sample_mix(seed ^ stratum) ^ inner) ^ outer);
  const auto coord = (std::uint64_t{static_cast<std::uint32_t>(i)} << 32)
                   | static_cast<std::uint32_t>(j);
  return sample_mix(salt ^ coord);
}

}  // namespace cuda_campaign
