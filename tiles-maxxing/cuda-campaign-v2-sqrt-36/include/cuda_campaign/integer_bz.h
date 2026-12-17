#pragma once

#include <cstdint>
#include <stdexcept>
#include <vector>

#include "campaign/sieve.h"
#include "cuda_campaign/constants.cuh"

// Host-side boundary check for a static annulus. K is the squared step.
namespace cuda_campaign::integer_bz {

using Wide = unsigned __int128;

inline std::uint64_t isqrt(Wide n) noexcept {
  Wide lo = 0;
  Wide hi = Wide{1} << 64;
  while (lo + 1 < hi) {
    const Wide mid = lo + (hi - lo) / 2;
    // mid < 2^64, even when n is the largest unsigned 128-bit integer.
    if (mid * mid <= n) lo = mid;
    else hi = mid;
  }
  return static_cast<std::uint64_t>(lo);
}

struct Bands {
  std::vector<std::uint64_t> inner;
  std::vector<std::uint64_t> outer;
  std::uint64_t bad_norm_count = 0;
};

inline Bands check(std::uint64_t k, std::uint64_t r_inner,
                   std::uint64_t r_outer) {
  // Match the campaign's K, coordinate and adjacent-octant bounds. The CLI
  // separately enforces its compiled K and the annulus thickness condition.
  if (k == 0 || k >= 1'000'000 || r_inner == 0 || r_inner >= r_outer ||
      r_outer > MAX_SIEVE_RADIUS) {
    throw std::invalid_argument("unsupported integer BZ parameters");
  }
  const auto a = r_inner * r_inner;
  const auto b = r_outer * r_outer;
  if (a <= 2 * k) {
    throw std::invalid_argument("integer BZ requires R_inner^2 > 2*K");
  }

  // b < 2^62 and k < 2^20. The radicand fits in 84 bits, and all band
  // endpoints are nonnegative and below 2^63.
  const auto q = [k](std::uint64_t x) { return isqrt(Wide{4} * k * x); };
  Bands result;
  const auto collect = [&](std::uint64_t lo, std::uint64_t hi,
                           std::vector<std::uint64_t>& norms) {
    for (auto n = lo; n <= hi; ++n) {
      norms.push_back(n);
      if (campaign::is_gaussian_prime_norm(n)) ++result.bad_norm_count;
    }
  };

  // Inner: ((sqrt(a-1)+sqrt(k))^2, (sqrt(a)+sqrt(k))^2].
  // Outer: [(sqrt(b)-sqrt(k))^2, (sqrt(b+1)-sqrt(k))^2).
  // At an open end take the next integer strictly inside, even when the
  // endpoint itself is integral. The outer band may have no integer at all.
  collect(a + k + q(a - 1), a + k + q(a), result.inner);
  collect(b + k - q(b), b + k - q(b + 1), result.outer);
  return result;
}

}  // namespace cuda_campaign::integer_bz
