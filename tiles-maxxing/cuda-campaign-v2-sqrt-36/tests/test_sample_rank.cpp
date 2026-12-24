// CPU regression for deterministic audit selection. No CUDA runtime needed.
#include "cuda_campaign/sample_rank.h"

#include <algorithm>
#include <cstdint>
#include <iostream>
#include <set>
#include <utility>
#include <vector>

using cuda_campaign::sample_rank;

constexpr auto rank_for(std::int32_t i, std::int32_t j, unsigned stratum = 5) {
  return sample_rank(i, j, 80000000, 80015782, 4932124965346020578ULL, stratum);
}

// Independent arbitrary-precision enumeration, reducing modulo 2^64 after
// each multiplication. Include the unsigned packing of negative coordinates.
static_assert(rank_for(0, 312499) == 16999765866020767691ULL);
static_assert(rank_for(1, 312499) == 4953230044349805493ULL);
static_assert(rank_for(0, 312499, 4) == 9186690124649322740ULL);
static_assert(rank_for(-1, -2, 3) == 3425288357755594425ULL);

int main() {
  // A synthetic rectangle with many adjacent rows per column. This catches
  // the former hash-combine's clustering without depending on grid geometry.
  std::vector<std::pair<std::uint64_t, int>> ranks;
  for (int i = 0; i < 4096; ++i)
    for (int j = 312499; j < 312562; ++j)
      ranks.emplace_back(rank_for(i, j), i);
  constexpr int n = 149;
  std::partial_sort(ranks.begin(), ranks.begin() + n, ranks.end());
  std::set<int> columns, bins;
  for (int s = 0; s < n; ++s) {
    const int i = ranks[s].second;
    columns.insert(i);
    bins.insert(i / 256);
  }
  std::cout << columns.size() << " columns in " << bins.size() << " of 16 intervals\n";
  return columns.size() >= 130 && bins.size() == 16 ? 0 : 1;
}
