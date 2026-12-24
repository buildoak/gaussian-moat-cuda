// Independent bounded check of production S=256 Grid::build.
// Oracle: enumerate every lattice point, then assign all incident closed
// nonnegative squares. No production grid helper is used by the oracle.
// These finite cases check correspondence; they do not prove grid invariants.
#include <algorithm>
#include <cstdint>
#include <iostream>
#include <set>
#include <stdexcept>
#include <utility>
#include <vector>
#include "campaign/grid.h"

using Pair = std::pair<int, int>;

int main() {
  static_assert(campaign::S == 256);
  static_assert(campaign::OFFSET_X == 0 && campaign::OFFSET_Y == 0);
  const std::vector<Pair> cases = {
      {128,1024}, {255,1023}, {256,1024}, {257,1280},
      {512,1536}, {997,2048}, {1024,2050}, {2047,3072}};
  std::uint64_t all_points = 0, all_tiles = 0;
  for (const auto [ri, ro] : cases) {
    std::set<Pair> expected;
    std::uint64_t points = 0;
    for (std::int64_t a = 0; a <= ro; ++a) {
      for (std::int64_t b = a; b <= ro; ++b) {
        const std::int64_t n = a*a+b*b;
        if (n < std::int64_t(ri)*ri || n > std::int64_t(ro)*ro) continue;
        ++points;
        std::vector<int> cols{int(a/256)}, rows{int(b/256)};
        if (a > 0 && a%256 == 0) cols.push_back(int(a/256)-1);
        if (b > 0 && b%256 == 0) rows.push_back(int(b/256)-1);
        for (const int i : cols) for (const int j : rows) expected.emplace(i,j);
      }
    }
    const auto grid = campaign::Grid::build(ri,ro,36);
    const auto coords = grid.enumerate_active_tiles();
    std::vector<Pair> actual;
    for (std::size_t k = 0; k < coords.size(); ++k) {
      const auto& t = coords[k];
      if (t.a_lo != 256LL*t.i || t.b_lo != 256LL*t.j ||
          grid.flat_index(t.i,t.j) != std::int64_t(k))
        throw std::runtime_error("origin / flat ID mismatch");
      actual.emplace_back(t.i,t.j);
    }
    const std::vector<Pair> oracle(expected.begin(),expected.end());
    if (actual != oracle) throw std::runtime_error("active set / order mismatch");
    if (!grid.verify_invariants().empty()) throw std::runtime_error("shape check failed");
    for (int i = grid.i_min; i <= grid.i_max; ++i) {
      const auto col = grid.enumerate_column_tiles(i);
      const auto [lo,hi] = grid.column_bounds(i);
      if (int(col.size()) != hi-lo+1) throw std::runtime_error("column height mismatch");
      for (const auto& t : col) if (!expected.count({t.i,t.j}))
        throw std::runtime_error("interior row lacks independent lattice witness");
    }
    all_points += points;
    all_tiles += actual.size();
    std::cout << "R=" << ri << ".." << ro << " points=" << points
              << " tiles=" << actual.size() << " PASS\n";
  }
  std::cout << "TOTAL cases=" << cases.size() << " points=" << all_points
            << " tiles=" << all_tiles << " PASS (bounded evidence, not proof)\n";
}
