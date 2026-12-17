#pragma once

#include <cstdint>
#include <memory>
#include <span>

#include "campaign/grid.h"
#include "campaign/source32.h"
#include "campaign/tileop.h"

namespace campaign {

// Every off-axis Gaussian prime in this shell has odd squared distance
// congruent to 1 modulo 4. On an axis the distance squared is an odd
// prime squared. The prime of norm two lies in the separate initial disk.
// At K=34 this lets 50-bit distances and 16-bit positions share one word.
constexpr std::uint64_t source32_max_norm(std::uint64_t key) noexcept {
  if (key == 0) return 0;
  if constexpr (k_sq_value == 34) return ((key >> 16) << 2) | 1;
  return key >> 16;
}

// Full zero-offset octant, inner radius 101, outer at least 478.
// K=32 up to 2,823,061 has 59 inner marks. K=34 up to 24,289,458 has 60.
// The independent disk calculation checks that every inner mark is
// reachable from zero. This single-shell diagnostic uses that fact once.
// It does not produce a source-death certificate.
//
// The census counts points in the shell. To recover the population from
// zero, add the separately checked 634 primes strictly inside radius 101.
// When meets_outer is true the answers concern only this finite disk.
class Source32Reduce {
 public:
  explicit Source32Reduce(const Grid& grid);
  ~Source32Reduce();

  // Supply every complete column in increasing order, with entries in
  // increasing row order. No references into the input spans are retained.
  // A rejected column invalidates the calculation.
  void ingest_column(std::int32_t i, std::span<const TileOp> ops,
                     std::span<const Source32Tile> census);

  // Consume the complete calculation once. An incomplete sweep throws.
  Source32Summary finish();

 private:
  struct State;
  std::unique_ptr<State> state_;
};

}  // namespace campaign
