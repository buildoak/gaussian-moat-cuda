// Compare the optional K=32 or 34 reduction with an ordinary coordinate flood fill.
// This standalone test runs with or without the CUDA toolchain.
#include <algorithm>
#include <cstdint>
#include <initializer_list>
#include <iostream>
#include <span>
#include <stdexcept>
#include <tuple>
#include <vector>

#include "campaign/geo_tests.h"
#include "campaign/source32_reduce.h"
#include "../src/tileop_internal.h"

namespace {
using namespace campaign;
using U64 = std::uint64_t;
constexpr unsigned seeds = k_sq_value == 32 ? 59 : 60;
constexpr unsigned full_radius = k_sq_value == 32 ? 2823061 : 24289458;

void check(bool ok, const char* what) {
  if (!ok) throw std::runtime_error(what);
}

int rejections = 0;

template <class Test>
void reject(Test test) {
  try {
    test();
  } catch (const std::runtime_error&) {
    ++rejections;
    return;
  }
  throw std::runtime_error("malformed fixture accepted");
}

void point(Source32Tile& t, int label, U64 a, U64 b, unsigned count = 1) {
  t.owned += count;
  if (!label) return;
  const U64 n = a * a + b * b;
  if constexpr (k_sq_value == 34) check(n % 4 == 1, "squared norm cannot be packed");
  const U64 upper = k_sq_value == 34 ? n / 4 : n;
  check(upper < (U64{1} << 48), "test key overflow");
  const U64 key = (upper << 16) | ((a & 255) << 8) | (b & 255);
  t.count[label - 1] += count;
  t.max_key[label - 1] = std::max(t.max_key[label - 1], key);
}

struct Fixture {
  explicit Fixture(unsigned outer)
      : grid(Grid::build(101, outer, k_sq_value)), ops(grid.total_tiles), tiles(grid.total_tiles) {
    for (auto& t : ops) t.tile_flags = EMPTY_BIT;
  }
  Grid grid;
  std::vector<TileOp> ops;
  std::vector<Source32Tile> tiles;

  Source32Tile& census(int i, int j) { return tiles.at(grid.flat_index(i, j)); }
  TileOp& op(int i, int j) { return ops.at(grid.flat_index(i, j)); }

  void ports(int i, int j, std::initializer_list<std::uint8_t> bottom,
             std::initializer_list<std::uint8_t> top,
             std::initializer_list<std::uint8_t> left,
             std::initializer_list<std::uint8_t> right) {
    auto& t = op(i, j);
    t.tile_flags = 0;
    int f = 0;
    auto* out = t.face_groups;
    for (auto list : {bottom, top, left, right}) {
      t.n[f++] = static_cast<std::uint8_t>(list.size());
      out = std::copy(list.begin(), list.end(), out);
    }
  }

  void feed(Source32Reduce& reduce, int i) const {
    const auto start = grid.tower_offset.at(i);
    const auto size = grid.tower_offset.at(i + 1) - start;
    reduce.ingest_column(i, std::span(ops).subspan(start, size),
                         std::span(tiles).subspan(start, size));
  }

  Source32Summary run() const {
    Source32Reduce reduce(grid);
    for (int i = 0; i <= grid.i_max; ++i) feed(reduce, i);
    return reduce.finish();
  }
};

// Synthetic weights exercise the port algebra independently of prime generation.
// Group 1 in the first tile is a source with no ports. Group 2 goes up
// together with a neutral group, then both cross two horizontal seams.
// Repeated appearances of a label must never multiply its contribution.
Fixture synthetic() {
  Fixture f(1230);
  f.ports(0, 0, {}, {2, 3}, {}, {});
  bit_set(f.op(0, 0).inner_flags, 1);
  bit_set(f.op(0, 0).inner_flags, 2);
  f.census(0, 0).inner = seeds;
  point(f.census(0, 0), 1, 120, 121, 20);
  point(f.census(0, 0), 2, 160, 201, 40);
  point(f.census(0, 0), 3, 172, 233, 11);
  point(f.census(0, 0), 0, 173, 221, 2);  // Invisible group, still owned.
  f.ports(0, 1, {1, 2}, {}, {}, {2, 1, 1});
  point(f.census(0, 1), 1, 158, 413, 7);
  point(f.census(0, 1), 2, 162, 409, 13);
  f.ports(1, 1, {}, {1, 2}, {2, 1, 1}, {});
  point(f.census(1, 1), 1, 281, 500, 5);
  point(f.census(1, 1), 2, 287, 488, 17);
  f.ports(1, 2, {1, 2}, {}, {}, {1, 2, 2});
  point(f.census(1, 2), 1, 417, 536, 3);
  point(f.census(1, 2), 2, 438, 523, 19);
  f.ports(2, 2, {}, {}, {1, 1, 1}, {1});  // Late weld.
  point(f.census(2, 2), 1, 691, 722, 23);
  f.ports(3, 2, {}, {1}, {1}, {});  // Entirely in the halo.
  f.ports(3, 3, {1}, {}, {}, {});
  bit_set(f.op(3, 3).outer_flags, 1);
  point(f.census(3, 3), 1, 811, 920, 29);
  f.ports(0, 3, {}, {}, {}, {});
  point(f.census(0, 3), 0, 77, 920, 31);  // No visible groups.
  return f;
}

void synthetic_tests() {
  auto f = synthetic();
  const auto all = f.run();
  check(all.source_primes == 187 && all.shell_primes == 220 &&
            all.source_components == 2 && all.meets_outer &&
            all.a == 811 && all.b == 920 && all.max_norm_sq == 1504121,
        "late source weld");
  f.ports(2, 2, {}, {}, {1, 2, 2}, {1});  // Neutral arm stays separate.
  const auto split = f.run();
  check(split.source_primes == 127 && split.shell_primes == 220 &&
            split.source_components == 2 && split.meets_outer,
        "ordinal-sensitive split");
  f.ports(2, 2, {}, {}, {2, 1, 1}, {1});  // Only the neutral arm goes out.
  const auto closed = f.run();
  check(closed.source_primes == 75 && closed.source_components == 2 &&
            !closed.meets_outer && closed.a == 417 && closed.b == 536,
        "outer contact in wrong component");

  Fixture same(512);
  same.ports(0, 0, {}, {}, {}, {});
  bit_set(same.op(0, 0).inner_flags, 1);
  bit_set(same.op(0, 0).inner_flags, 2);
  same.census(0, 0).inner = seeds;
  point(same.census(0, 0), 1, 17, 136, 29);
  point(same.census(0, 0), 2, 68, 119, seeds - 29);
  const auto tie = same.run();
  check(tie.a == 68 && tie.b == 119 && tie.source_components == 2,
        "equal norms require lexicographic tie break");

  Fixture last(512);
  auto& op = last.op(0, 0);
  op.tile_flags = 0;
  op.n[2] = 192;
  for (int k = 0; k < 192; ++k) op.face_groups[k] = (k % 128) + 1;
  for (int k = 1; k <= 127; ++k) point(last.census(0, 0), k, 1 + k % 2, 110 + k);
  bit_set(op.inner_flags, 128);
  last.census(0, 0).inner = seeds;
  point(last.census(0, 0), 128, 40, 151, seeds);
  check(last.run().source_primes == seeds, "last wire label and last port");
}

void large_test() {
  // At K=34 the final key needs all 64 bits. Use the actual endpoints and
  // check the wire representation as well as the unpacked squared norm.
  const U64 a = k_sq_value == 32 ? 1879505 : 3587889;
  const U64 b = k_sq_value == 32 ? 2106442 : 24023000;
  const U64 norm = k_sq_value == 32 ? 7969636944389ULL : 589977476476321ULL;
  Source32Tile t{};
  point(t, 1, a, b);
  const U64 key = t.max_key[0];
  check(source32_max_norm(0) == 0 && source32_max_norm(key) == norm &&
            (key >> 63) == (k_sq_value == 34) &&
            ((key >> 8) & 255) == a % 256 && (key & 255) == b % 256,
        "maximum key did not round-trip");
  if constexpr (k_sq_value == 34) reject([&] { point(t, 2, a + 1, b); });
#ifdef NDEBUG
  // A debug grid build also checks every tile individually. The release
  // build verifies the tower table without materialising the disk.
  const auto g = Grid::build(101, full_radius, k_sq_value);
  const auto count = k_sq_value == 32 ? 47772405LL : 3535361206LL;
  const auto columns = k_sq_value == 32 ? 7798 : 67091;
  check(g.total_tiles == count && g.i_min == 0 && g.i_max + 1 == columns &&
            g.verify_invariants().empty() && g.flat_index(a / S, b / S) >= 0,
        "full grid dimensions");
  Source32Reduce reduction(g);
  reject([&] { reduction.finish(); });
#endif
}

void hostile_tests() {
  auto corrupt = [](auto edit) {
    auto f = synthetic();
    edit(f);
    reject([&] { f.run(); });
  };
  corrupt([](auto& f) { f.grid.o_x = 1; });
  corrupt([](auto& f) { f.grid.K_SQ_value = 36; });
  corrupt([](auto& f) { f.grid.R_inner = 100; });
  corrupt([](auto& f) { f.grid.R_outer = full_radius + 1; });
  corrupt([](auto& f) { ++f.grid.j_low[0]; });
  corrupt([](auto& f) { f.grid.explicit_tiles.emplace_back(); });
  corrupt([](auto& f) { f.op(1, 1).tile_flags = OVERFLOW_BIT; });
  corrupt([](auto& f) { f.op(1, 1).tile_flags = EMPTY_BIT; });
  corrupt([](auto& f) { f.op(1, 1).tile_flags = 128; });
  corrupt([](auto& f) { f.op(0, 1).n[0] = 195; });
  corrupt([](auto& f) { f.op(1, 2).face_groups[0] = 0; });
  corrupt([](auto& f) { f.op(1, 2).face_groups[0] = 129; });
  corrupt([](auto& f) { f.op(1, 2).face_groups[14] = 1; });
  corrupt([](auto& f) { f.op(1, 2).reserved[1] = 2; });
  corrupt([](auto& f) { bit_set(f.op(3, 2).inner_flags, 1); });
  corrupt([](auto& f) { bit_set(f.op(1, 1).outer_flags, 4); });
  corrupt([](auto& f) { f.op(3, 3).outer_flags[0] = 0; });
  corrupt([](auto& f) { f.op(0, 0).inner_flags[0] = 1; });
  corrupt([](auto& f) { f.ports(1, 2, {1}, {}, {}, {1, 2, 2}); });
  corrupt([](auto& f) { f.ports(1, 1, {}, {1, 2}, {2, 1}, {}); });
  corrupt([](auto& f) { f.census(0, 0).inner = k_sq_value == 32 ? 60 : 59; });
  corrupt([](auto& f) { f.census(0, 1).inner = 1; });
  corrupt([](auto& f) { f.census(1, 1).bad = 1; });
  corrupt([](auto& f) { f.census(1, 2).reserved = 99; });
  corrupt([](auto& f) { f.census(1, 1).owned = 8193; });
  corrupt([](auto& f) { f.census(1, 2).owned = 12; });
  corrupt([](auto& f) { f.census(1, 2).count[1] = 0; });
  corrupt([](auto& f) { f.census(1, 2).count[2] = 1; });
  corrupt([](auto& f) { f.census(1, 2).max_key[0] ^= 1; });
  corrupt([](auto& f) { f.census(1, 2).max_key[0] ^= U64{1} << 63; });
  corrupt([](auto& f) { f.census(1, 2).max_key[0] = f.census(1, 2).max_key[1]; });
  corrupt([](auto& f) { point(f.census(1, 1), 1, 511, 288); });
  corrupt([](auto& f) { point(f.census(3, 3), 1, 1011, 1012); });
  corrupt([](auto& f) { f.ports(0, 1, {1, 2}, {}, {3}, {2, 1, 1}); });
  corrupt([](auto& f) {
    f.ports(0, 1, {1, 2}, {}, {3}, {2, 1, 1});
    point(f.census(0, 1), 3, 2, 331);
    bit_set(f.op(0, 1).outer_flags, 3);
  });

  auto f = synthetic();
  Source32Reduce out_of_order(f.grid);
  reject([&] { f.feed(out_of_order, 1); });
  reject([&] { f.feed(out_of_order, 0); });
  Source32Reduce repeated(f.grid);
  f.feed(repeated, 0);
  reject([&] { f.feed(repeated, 0); });
  Source32Reduce partial(f.grid);
  f.feed(partial, 0);
  reject([&] { partial.finish(); });
  Source32Reduce truncated(f.grid);
  reject([&] { truncated.ingest_column(0, {}, {}); });
  Source32Reduce unequal(f.grid);
  reject([&] { unequal.ingest_column(0, std::span(f.ops).first(f.grid.tower_offset[1]), {}); });
  Source32Reduce done(f.grid);
  for (int i = 0; i <= f.grid.i_max; ++i) f.feed(done, i);
  done.finish();
  reject([&] { done.finish(); });
}

// Eratosthenes, followed by an ordinary flood fill in the folded octant.
// No report labels, campaign primality test or tile geometry enter here.
Source32Summary direct(int radius) {
  const int high = radius * radius, stride = radius + 1;
  std::vector<bool> prime(high + 1, true);
  prime[0] = prime[1] = false;
  for (int p = 2; p <= radius; ++p) {
    if (prime[p]) for (int m = p * p; m <= high; m += p) prime[m] = false;
  }
  std::vector<bool> disk(stride * stride);
  std::vector<int> sites;
  for (int b = 1; b <= radius; ++b) {
    for (int a = 0; a <= b && a * a + b * b <= high; ++a) {
      if (!(a == 0 ? (b % 4 == 3 && prime[b]) : prime[a * a + b * b])) continue;
      const int id = a + b * stride;
      disk[id] = true;
      sites.push_back(id);
    }
  }
  auto flood = [stride, radius](int seed, std::vector<bool>& present) {
    std::vector<int> queue{seed};
    present[seed] = false;
    for (std::size_t k = 0; k < queue.size(); ++k) {
      const int a = queue[k] % stride, b = queue[k] / stride;
      for (int x = -5; x <= 5; ++x) {
        for (int y = -5; y <= 5; ++y) {
          if (x * x + y * y > k_sq_value || a + x < 0 || b + y > radius ||
              a + x > b + y) continue;
          const int next = a + x + (b + y) * stride;
          if (present[next]) {
            present[next] = false;
            queue.push_back(next);
          }
        }
      }
    }
    return queue;
  };
  auto norm = [stride](int id) -> U64 {
    const int a = id % stride, b = id / stride;
    return a * a + b * b;
  };
  auto inside = [&](int id) { return norm(id) < 101 * 101; };
  auto inner = [&](int id) {
    const auto n = norm(id);
    constexpr U64 base = 101 * 101 + k_sq_value;
    return n <= base || (n - base) * (n - base) <= 4 * k_sq_value * 101 * 101;
  };
  auto prefix = disk, shell = disk;
  for (int id : sites) {
    prefix[id] = inner(id);
    shell[id] = !inside(id);
  }
  check(flood(0, prefix).size() == 634 + seeds + 1, "origin prefix size including zero");
  Source32Summary out{};
  for (int id : sites) {
    if (!shell[id]) continue;
    const auto group = flood(id, shell);
    out.shell_primes += group.size();
    const auto count = std::count_if(group.begin(), group.end(), inner);
    if (!count) continue;
    ++out.source_components;
    out.inner_primes += count;
    out.source_primes += group.size();
    for (int p : group) {
      const U64 n = norm(p), a = p % stride, b = p / stride;
      if (std::tie(n, a, b) > std::tie(out.max_norm_sq, out.a, out.b)) {
        out.max_norm_sq = n;
        out.a = a;
        out.b = b;
      }
      const U64 gap = high - n + k_sq_value;
      if (gap * gap <= 4ull * k_sq_value * high) out.meets_outer = true;
    }
  }
  check(out.inner_primes == seeds && out.shell_primes + 634 == sites.size() &&
            flood(0, disk).size() == out.source_primes + 634 + 1,
        "direct origin population and shell population disagree");
  // At K=32 the sole inaccessible point is 563i. Its nearest folded
  // neighbor 3+568i puts the same dot within reach at K=34.
  if (radius == 768 || radius == 1025) {
    check(out.shell_primes == out.source_primes + (k_sq_value == 32) &&
              disk[563 * stride] == (k_sq_value == 32),
          "unexpected reach of the axis prime");
    int closest = high;
    for (int id : sites) {
      const int x = id % stride, y = id / stride - 563;
      if (x || y) closest = std::min(closest, x * x + y * y);
    }
    check(closest == 34 && prime[3 * 3 + 568 * 568], "nearest neighbor of 563i");
  }
  return out;
}

void real_test(int radius) {
  Fixture f(radius);
  // Use the same squared thickness bound as the two applications. The
  // library's optional looser bound on sqrt(2) would exclude R=478.
  constexpr int rhs = 2 * S * S + 4 * S * ceil_isqrt(2 * k_sq_value) + 4 * k_sq_value;
  check((radius - 101) * (radius - 101) > rhs, "annulus too thin");
  const auto cc = CampaignConstants::from_radii(101, radius, k_sq_value, false);
  for (const auto& t : f.grid.enumerate_active_tiles()) {
    f.op(t.i, t.j) = process_tile(t, cc, f.grid);
    const auto primes = sieve_tile(t, cc);
    std::vector<internal::PrimeGeoFlags> flags;
    for (const auto& p : primes) {
      flags.push_back({is_inner_prime(p.norm_sq, cc), is_outer_prime(p.norm_sq, cc)});
    }
    auto dsu = internal::build_local_dsu(primes);
    const auto labels = internal::dense_remap_visible_roots(&dsu, primes, flags, t);
    check(!labels.overflow, "CPU test label overflow");
    auto& c = f.census(t.i, t.j);
    for (std::size_t k = 0; k < primes.size(); ++k) {
      const auto& p = primes[k];
      if (p.a < t.a_lo || p.a >= t.a_lo + S || p.b < t.b_lo || p.b >= t.b_lo + S) continue;
      point(c, labels.wire_label_by_raw_root[dsu.find(k)], p.a, p.b);
      c.inner += flags[k].inner;
    }
  }
  const auto t = f.run();
  const auto e = direct(radius);
  check(t.inner_primes == e.inner_primes && t.shell_primes == e.shell_primes &&
            t.source_components == e.source_components && t.source_primes == e.source_primes &&
            t.a == e.a && t.b == e.b && t.max_norm_sq == e.max_norm_sq &&
            t.meets_outer == e.meets_outer,
        "weighted TileOps disagree with direct flood fill");
  std::cout << "K" << k_sq_value << " outer=" << radius << " tiles=" << t.tiles
            << " shell=" << t.shell_primes
            << " sources=" << t.source_components << " reached=" << t.source_primes
            << " farthest=(" << t.a << ',' << t.b << ") norm=" << t.max_norm_sq
            << " meets_outer=" << t.meets_outer << '\n';
}

}  // namespace

int main() {
  try {
    synthetic_tests();
    hostile_tests();
    large_test();
    real_test(478);
    real_test(768);
    real_test(1025);
    real_test(2048);
    std::cout << "PASS source32 synthetic joins and retirements, " << rejections
              << " rejections, four complete disk comparisons\n";
    return 0;
  } catch (const std::exception& e) {
    std::cerr << "FAIL source32: " << e.what() << '\n';
    return 1;
  }
}
