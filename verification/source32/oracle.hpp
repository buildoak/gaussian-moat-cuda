#pragma once

// Direct references for K=32 and K=34 in one octant. No campaign or CUDA includes.
#include "independent_moat.hpp"

#include <deque>
#include <tuple>

namespace source32_check {
using u64 = std::uint64_t;
using moat_verify::Point;
using moat_verify::RowConfig;
using moat_verify::TileCoord;

inline constexpr u64 inner = 101;
inline constexpr u64 control_limit = 16384;
inline constexpr u64 side = moat_verify::kTileSide;

inline void require(bool ok, const std::string& why) {
  if (!ok) throw std::runtime_error(why);
}

// Closed tiles. For i>0 the row below the diagonal still contains (256i,256i).
// Only the first tile loses any sites to the inner disk, and it contains (0,101).
struct Grid {
  std::vector<std::pair<u64, u64>> rows;
  u64 count = 0;

  explicit Grid(u64 r) {
    for (u64 i = 0; 2 * (side * i) * (side * i) <= r * r; ++i) {
      const u64 first = i == 0 ? 0 : i - 1;
      const u64 last = moat_verify::isqrt_u64(r * r - (side * i) * (side * i)) / side;
      rows.emplace_back(first, last);
      count += last - first + 1;
    }
  }

  bool active(u64 i, u64 j) const {
    return i < rows.size() && rows[i].first <= j && j <= rows[i].second;
  }
};

struct Direct {
  u64 population = 0;
  u64 collar = 0;
  u64 reached = 0;
  u64 components = 0;
  u64 maximum = 0;
  u64 a = 0;
  u64 b = 0;
};

// Sieve the ordinary integers and flood the lattice itself. For the prefix,
// first jumps start at zero. For controls, only the independently reached
// collar sites are seeds. Ignore the origin in both populations.
inline Direct flood(std::uint32_t k_sq, u64 radius, bool prefix = false) {
  require(k_sq == 32 || k_sq == 34, "unsupported jump for direct control");
  require(radius <= control_limit && (!prefix || radius == 107), "direct control radius");
  const u64 collar_end = inner * inner + k_sq + moat_verify::isqrt_u64(4 * k_sq * inner * inner);
  const u64 hi = prefix ? collar_end : radius * radius;
  const u64 lo = prefix ? 0 : inner * inner;
  std::vector<bool> prime(hi + 1, true);
  prime[0] = prime[1] = false;
  for (u64 p = 2; p * p <= hi; ++p) {
    if (prime[p]) {
      for (u64 m = p * p; m <= hi; m += p) prime[m] = false;
    }
  }

  // A five-site border makes even the largest offset safe. At the largest
  // control radius the padded lattice has < 270 million sites.
  const int stride = static_cast<int>(radius) + 11;
  std::vector<bool> unseen(stride * stride);
  std::vector<int> seeds;
  Direct result;
  for (u64 a = 0; 2 * a * a <= hi; ++a) {
    const u64 last = moat_verify::isqrt_u64(hi - a * a);
    for (u64 b = a; b <= last; ++b) {
      const u64 n = a * a + b * b;
      // Off-axis this includes 1+i of norm 2 in the prefix.
      if (n < lo || !(a == 0 ? (b % 4 == 3 && prime[b]) : prime[n])) continue;
      const int id = static_cast<int>((a + 5) * stride + b + 5);
      unseen[id] = true;
      ++result.population;
      if (inner * inner <= n && n <= collar_end) ++result.collar;
      if (n <= (prefix ? k_sq : collar_end)) seeds.push_back(id);
    }
  }
  std::vector<int> jumps;
  for (int dx = -5; dx <= 5; ++dx) {
    for (int dy = -5; dy <= 5; ++dy) {
      const int d = dx * dx + dy * dy;
      if (d > 0 && d <= static_cast<int>(k_sq)) jumps.push_back(dx * stride + dy);
    }
  }
  for (const int start : seeds) {
    if (!unseen[start]) continue;
    ++result.components;
    std::deque<int> queue{start};
    unseen[start] = false;
    while (!queue.empty()) {
      const int id = queue.front();
      queue.pop_front();
      ++result.reached;
      const u64 a = id / stride - 5, b = id % stride - 5;
      const u64 n = a * a + b * b;
      auto best = std::tie(result.maximum, result.a, result.b);
      if (std::tie(n, a, b) > best) best = std::tie(n, a, b);
      for (const int jump : jumps) {
        if (unseen[id + jump]) {
          unseen[id + jump] = false;
          queue.push_back(id + jump);
        }
      }
    }
  }
  return result;
}

struct Census {
  moat_verify::TileOpLite wire{};
  std::array<u64, 128> count{};
  std::array<u64, 128> max_key{};
  u64 owned = 0;
  u64 inner_marks = 0;
  u64 hidden = 0;
  u64 marked_groups = 0;
  u64 marked_size = 0;
  u64 marked_max = 0;
};

// Sort a strip *before* finding its components. The independent DSU keeps
// the least index as representative, so the roots are already in port order.
inline void build_faces(std::uint32_t k_sq, const std::vector<moat_verify::Prime>& primes,
                        const TileCoord& tile,
                        const std::vector<std::size_t>& label,
                        moat_verify::Dsu& local, moat_verify::TileOpLite& wire) {
  std::size_t used = 0;
  for (std::size_t f = 0; f < 4; ++f) {
    const auto face = static_cast<moat_verify::Face>(f);
    const auto key = [&](std::size_t i) {
      return std::pair{moat_verify::face_h(primes[i], tile, face),
                       moat_verify::face_perp(primes[i], tile, face)};
    };
    std::vector<std::size_t> strip;
    for (std::size_t i = 0; i < primes.size(); ++i) {
      if (moat_verify::on_face_strip(primes[i], tile, face, k_sq)) strip.push_back(i);
    }
    std::sort(strip.begin(), strip.end(), [&](auto i, auto k) { return key(i) < key(k); });
    moat_verify::Dsu sub(strip.size());
    for (std::size_t i = 0; i < strip.size(); ++i) {
      const auto& p = primes[strip[i]];
      for (std::size_t k = i + 1; k < strip.size(); ++k) {
        if (key(strip[k]).first - key(strip[i]).first > 5) break;
        const auto& q = primes[strip[k]];
        if (moat_verify::within_k({p.a, p.b}, {q.a, q.b}, k_sq)) sub.unite(i, k);
      }
    }
    for (std::size_t i = 0; i < strip.size(); ++i) {
      if (sub.find(i) != i) continue;
      const auto group = label[local.find(strip[i])];
      require(group && used < wire.face_groups.size(), "invalid port count or label");
      wire.face_groups[used++] = static_cast<std::uint8_t>(group);
      ++wire.n[f];
    }
  }
}

// Rebuild the entire halo. Components are visible through either a strip
// or a radial mark, even if the marked component has no face contact.
// The ordinary sample checker accepts permutations of local labels, but
// these weights use actual array slots. Reproduce the bitmap's row-major
// order (b then a), including non-strip members of visible components.
inline Census reconstruct(const TileCoord& tile, const RowConfig& row) {
  auto primes = moat_verify::enumerate_primes_in_box(tile, row);
  std::sort(primes.begin(), primes.end(), [](const auto& p, const auto& q) {
    return std::tie(p.b, p.a) < std::tie(q.b, q.a);
  });
  const auto n = primes.size();
  moat_verify::Dsu local(n);
  for (std::size_t i = 0; i < n; ++i) {
    const auto& p = primes[i];
    for (std::size_t k = i + 1; k < n; ++k) {
      const auto& q = primes[k];
      if (q.b - p.b > 5) break;
      if (moat_verify::within_k({p.a, p.b}, {q.a, q.b}, row.k_sq)) local.unite(i, k);
    }
  }

  std::vector<bool> visible(n), marked(n);
  for (std::size_t i = 0; i < n; ++i) {
    const auto& p = primes[i];
    const auto root = local.find(i);
    if (moat_verify::geo_inner(p.norm_sq, row)) marked[root] = true;
    if (marked[root] || moat_verify::geo_outer(p.norm_sq, row) ||
        moat_verify::on_any_face_strip(p, tile, row.k_sq)) visible[root] = true;
  }

  Census out;
  std::vector<std::size_t> label(n);
  std::size_t next = 0;
  for (std::size_t i = 0; i < n; ++i) {
    const auto& p = primes[i];
    const auto root = local.find(i);
    if (visible[root] && !label[root]) {
      require(next < out.count.size(), "too many visible groups");
      label[root] = ++next;
      if (marked[root]) ++out.marked_groups;
    }
    if (moat_verify::geo_inner(p.norm_sq, row)) {
      moat_verify::bit_set(out.wire.inner_flags, static_cast<int>(label[root]));
    }
    if (moat_verify::geo_outer(p.norm_sq, row)) {
      moat_verify::bit_set(out.wire.outer_flags, static_cast<int>(label[root]));
    }
    if (marked[root]) {
      ++out.marked_size;
      out.marked_max = std::max(out.marked_max, p.norm_sq);
    }
    const auto x = p.a - tile.a_lo, y = p.b - tile.b_lo;
    if (x < 0 || x >= 256 || y < 0 || y >= 256) continue;
    ++out.owned;
    if (moat_verify::geo_inner(p.norm_sq, row)) ++out.inner_marks;
    if (!label[root]) {
      ++out.hidden;
      continue;
    }
    const auto slot = label[root] - 1;
    // K=34 needs 50 bits for n, leaving only 14 for the two coordinates.
    // The norm is 1 modulo 4 throughout this shell, even for axial primes.
    // The K=32 format keeps the original uncompressed norm.
    require(p.norm_sq % 4 == 1, "unexpected prime norm");
    const u64 high = row.k_sq == 34 ? (p.norm_sq - 1) / 4 : p.norm_sq;
    require(high < (u64{1} << 48), "peak does not fit the census key");
    const u64 key = (high << 16) | (u64(x) << 8) | u64(y);
    ++out.count[slot];
    out.max_key[slot] = std::max(out.max_key[slot], key);
  }
  if (primes.empty()) out.wire.tile_flags = 2;
  build_faces(row.k_sq, primes, tile, label, local, out.wire);
  return out;
}
}  // namespace source32_check
