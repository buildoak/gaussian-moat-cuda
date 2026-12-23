#pragma once

#include <cstdint>
#include <memory>
#include <span>

#include "campaign/grid.h"
#include "campaign/source32.h"
#include "campaign/tileop.h"

namespace campaign {

// K=32, full zero-offset octant, inner radius 101, 477 < outer <= 2823061.
// The independent disk calculation establishes that all 59 inner marks
// are reachable from zero. This single-shell diagnostic uses that fact
// exactly once. It does not produce a source-death certificate.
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
