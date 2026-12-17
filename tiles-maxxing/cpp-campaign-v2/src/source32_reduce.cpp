#include <algorithm>
#include <array>
#include <compare>
#include <cstdint>
#include <cstring>
#include <limits>
#include <stdexcept>
#include <utility>
#include <vector>

#include "campaign/source32_reduce.h"

namespace campaign {
namespace {

using Id = std::int32_t;
using U64 = std::uint64_t;

constexpr U64 inner = 101;
constexpr U64 seeds = k_sq_value == 32 ? 59 : 60;
constexpr U64 largest_radius = k_sq_value == 32 ? 2823061 : 24289458;
constexpr U64 rows = largest_radius / S + 1;
constexpr U64 max_owned = 8192;  // CUDA compacted-prime capacity
static_assert((k_sq_value == 32 || k_sq_value == 34) &&
              S == 256 && OFFSET_X == 0 && OFFSET_Y == 0);
static_assert(MAX_GROUPS_PER_TILE == 128 && MAX_PORTS_PER_TILE == 192);

// At most two columns of nodes exist at any time. An owned point contributes
// to one initial node, hence to at most one root at every step. Even the
// all-tiles upper bound on the count fits in the summary's integer type.
static_assert(2 * rows * MAX_GROUPS_PER_TILE < std::numeric_limits<Id>::max());
static_assert(rows * rows * max_owned < std::numeric_limits<U64>::max());
static_assert(largest_radius * largest_radius < (U64{1} << (k_sq_value == 32 ? 48 : 50)));
static_assert(144 * largest_radius * largest_radius < std::numeric_limits<U64>::max());

void require(bool ok, const char* what) {
  if (!ok) throw std::runtime_error(what);
}

Grid check_grid(const Grid& g) {
  require(g.K_SQ_value == k_sq_value && g.R_inner == inner && g.R_outer > inner + 376 &&
              g.R_outer <= largest_radius && !g.is_sparse() && g.o_x == 0 &&
              g.o_y == 0 && g.S_value == S && g.C_value == C,
          "source32: unsupported geometry");
  Grid expected = Grid::build(inner, g.R_outer, k_sq_value);
  require(g.R_inner_sq == expected.R_inner_sq && g.R_outer_sq == expected.R_outer_sq &&
              g.i_min == expected.i_min && g.i_max == expected.i_max &&
              g.j_low == expected.j_low && g.j_high == expected.j_high &&
              g.tower_offset == expected.tower_offset && g.total_tiles == expected.total_tiles,
          "source32: incomplete octant grid");
  return expected;
}

// Largest integer no greater than 2 r times the permitted jump length.
// In this domain 12*r and its square both fit in U64.
constexpr U64 cross_term(U64 r) {
  U64 lo = 11 * r, hi = 12 * r;
  while (hi - lo > 1) {
    const U64 mid = (hi + lo) / 2;
    if (mid * mid <= 4 * k_sq_value * r * r) lo = mid;
    else hi = mid;
  }
  return lo;
}

struct Peak {
  U64 norm;
  std::uint32_t a, b;

  auto operator<=>(const Peak&) const = default;
};

struct Group {
  Peak peak;
  U64 count;
  Id parent;  // At a root, minus the number of nodes in this tree.
  bool source, outer;
};

std::span<const std::uint8_t> face(const TileOp& op, Face f) {
  return {op.face_groups + face_offset(op, f), op.n[static_cast<int>(f)]};
}

void append_face(std::vector<Id>& out, const TileOp& op, Face f, Id base) {
  for (auto label : face(op, f)) out.push_back(base + label - 1);
}

// In a column, the row and right-face ordinal identify the contact. Equal
// entries in ids represent the partition induced by the whole prefix.
struct Frontier {
  std::vector<std::size_t> offsets;
  std::vector<Id> ids;

  std::span<const Id> at(std::size_t row) const {
    return std::span<const Id>(ids).subspan(offsets[row], offsets[row + 1] - offsets[row]);
  }
};

}  // namespace

struct Source32Reduce::State {
  explicit State(const Grid& g)
      : grid(check_grid(g)),
        outer_begin(grid.R_outer_sq + k_sq_value - cross_term(grid.R_outer)) {}

  Grid grid;
  U64 outer_begin;
  std::int32_t next_column = 0;
  Source32Summary total{};
  Peak farthest{};
  std::vector<Group> nodes, survivors;
  Frontier left, right;
  // Stamp each possible within-tile maximum with a one-based tile number.
  // Two disjoint local groups cannot own the same maximizing point.
  std::array<U64, S * S> seen{};

  Id root(Id id) {
    while (nodes[id].parent >= 0) {
      const Id p = nodes[id].parent;
      if (nodes[p].parent >= 0) nodes[id].parent = nodes[p].parent;
      id = nodes[id].parent;
    }
    return id;
  }

  void unite(Id a, Id b) {
    a = root(a);
    b = root(b);
    if (a == b) return;
    if (nodes[a].parent > nodes[b].parent) std::swap(a, b);
    Group& dst = nodes[a];
    Group& src = nodes[b];
    dst.parent += src.parent;
    src.parent = a;
    dst.source |= src.source;
    dst.outer |= src.outer;
    dst.count += src.count;
    dst.peak = std::max(dst.peak, src.peak);
  }

  void join(std::span<const Id> prior, std::span<const std::uint8_t> labels, Id base) {
    require(prior.size() == labels.size(), "source32: seam port count mismatch");
    for (std::size_t p = 0; p < prior.size(); ++p) unite(prior[p], base + labels[p] - 1);
  }

  Peak decode(U64 key, std::uint32_t i, std::uint32_t j) {
    const std::uint32_t pos = key & 0xffff;
    require(seen[pos] != total.tiles, "source32: duplicate owned maximum");
    seen[pos] = total.tiles;
    const std::uint32_t a = i * S + (pos >> 8);
    const std::uint32_t b = j * S + (pos & 255);
    const U64 n = source32_max_norm(key);
    require(a <= b && U64{a} * a + U64{b} * b == n &&
                n >= grid.R_inner_sq && n <= grid.R_outer_sq,
            "source32: invalid owned maximum");
    return {n, a, b};
  }

  Id add_tile(int i, int j, const TileOp& op, const Source32Tile& c) {
    const bool first = i == 0 && j == 0;
    require(c.bad == 0 && c.reserved == 0 && c.owned <= max_owned &&
                c.inner == (first ? seeds : 0),
            "source32: invalid tile census or seed count");
    require((op.tile_flags & ~(EMPTY_BIT | TOWER_CLOSING_BIT)) == 0,
            "source32: overflow or unknown tile flags");
    const int ports = op.n[0] + op.n[1] + op.n[2] + op.n[3];
    constexpr std::uint8_t zero[MAX_PORTS_PER_TILE]{};
    require(ports <= MAX_PORTS_PER_TILE &&
                std::memcmp(op.face_groups + ports, zero, MAX_PORTS_PER_TILE - ports) == 0 &&
                std::memcmp(op.reserved, zero, sizeof(op.reserved)) == 0,
            "source32: malformed port payload");
    require(bool(op.tile_flags & EMPTY_BIT) == (ports == 0 && c.owned == 0),
            "source32: inconsistent empty tile");

    std::array<bool, MAX_GROUPS_PER_TILE> touches{};
    for (int p = 0; p < ports; ++p) {
      const int label = op.face_groups[p];
      require(label >= 1 && label <= MAX_GROUPS_PER_TILE,
              "source32: invalid port label");
      touches[label - 1] = true;
    }

    ++total.tiles;
    total.shell_primes += c.owned;
    total.inner_primes += c.inner;
    const Id base = static_cast<Id>(nodes.size());
    U64 labelled = 0, source_count = 0, source_groups = 0;

    // A marked local group need not have a port. Conversely a group in
    // the halo can have ports but no points owned by this tile. Only
    // unmarked groups with no ports are invisible and unable to leave.
    for (int k = 0; k < MAX_GROUPS_PER_TILE; ++k) {
      const bool source = bit_test(op.inner_flags, k + 1);
      const bool outer = bit_test(op.outer_flags, k + 1);
      const U64 count = c.count[k], key = c.max_key[k];
      if (!touches[k] && !source && !outer) {
        require(!count && !key, "source32: weight on an invisible label");
        continue;
      }
      require(nodes.size() == static_cast<std::size_t>(base + k),
              "source32: gap in wire labels");
      require((count == 0) == (key == 0) && (count || touches[k]),
              "source32: inconsistent group weight");
      const Peak peak = count ? decode(key, i, j) : Peak{};
      if (source) {
        require(first && count, "source32: unexpected source label");
        source_count += count;
        ++source_groups;
      }
      if (count) {
        constexpr U64 inner_end = inner * inner + k_sq_value + cross_term(inner);
        require((source || peak.norm > inner_end) && (outer || peak.norm < outer_begin),
                "source32: unmarked collar point");
      }
      nodes.push_back({peak, count, -1, source, outer});
      labelled += count;
    }
    require(labelled <= c.owned && source_groups <= c.inner && source_count >= c.inner,
            "source32: incompatible labelled and owned totals");
    return base;
  }

  void compact() {
    // Resolve every outgoing contact before repurposing root parents as
    // indices in the next column. Keep the entire partition, even groups
    // with no source yet. A later tile may connect them to a seed.
    for (Id& id : right.ids) id = root(id);
    survivors.clear();
    for (Id& id : right.ids) {
      Group& g = nodes[id];
      if (g.parent < 0) {
        g.parent = static_cast<Id>(survivors.size());
        survivors.push_back(g);
        survivors.back().parent = -1;
      }
      id = g.parent;
    }

    // Every remaining root has lost its last possible future contact.
    // Each halo point has an owner, connected through the shared strips
    // (also at corners). At retirement even a neutral root must therefore
    // own a point, and an outer mark must have an owned witness.
    for (const Group& g : nodes) {
      if (g.parent >= 0) continue;
      require(g.count != 0, "source32: retiring component without an owner");
      require(g.outer == (g.peak.norm >= outer_begin),
              "source32: outer mark disagrees with retiring component maximum");
      if (!g.source) continue;
      ++total.source_components;
      total.source_primes += g.count;
      total.meets_outer |= g.outer;
      farthest = std::max(farthest, g.peak);
    }
    nodes.swap(survivors);
    std::swap(left, right);
  }

  void ingest(int i, std::span<const TileOp> ops, std::span<const Source32Tile> census) {
    require(i == next_column && grid.has_column(i), "source32: out-of-order column");
    const auto [lo, hi] = grid.column_bounds(i);
    require(ops.size() == static_cast<std::size_t>(hi - lo + 1) && ops.size() == census.size(),
            "source32: incomplete column");
    const auto [prev_lo, prev_hi] = grid.column_bounds(i - 1);
    const auto [next_lo, next_hi] = grid.column_bounds(i + 1);
    std::vector<Id> below;
    below.reserve(MAX_PORTS_PER_TILE);
    right.ids.clear();
    right.offsets.clear();
    right.offsets.push_back(0);
    for (int j = lo; j <= hi; ++j) {
      const auto& op = ops[j - lo];
      const Id base = add_tile(i, j, op, census[j - lo]);
      if (j > lo) join(below, face(op, Face::I), base);
      if (j >= prev_lo && j <= prev_hi) join(left.at(j - prev_lo), face(op, Face::L), base);
      below.clear();
      if (j < hi) append_face(below, op, Face::O, base);
      if (j >= next_lo && j <= next_hi) append_face(right.ids, op, Face::R, base);
      right.offsets.push_back(right.ids.size());
    }
    compact();
    ++next_column;
  }
};

Source32Reduce::Source32Reduce(const Grid& grid) : state_(std::make_unique<State>(grid)) {}

Source32Reduce::~Source32Reduce() = default;

void Source32Reduce::ingest_column(std::int32_t i, std::span<const TileOp> ops,
                                  std::span<const Source32Tile> census) {
  require(state_ != nullptr, "source32: inactive reduction");
  try {
    state_->ingest(i, ops, census);
  } catch (...) {
    state_.reset();
    throw;
  }
}

Source32Summary Source32Reduce::finish() {
  auto s = std::move(state_);
  require(s && s->next_column == s->grid.i_max + 1 && s->nodes.empty() &&
              s->total.tiles == static_cast<U64>(s->grid.total_tiles),
          "source32: incomplete sweep");
  auto& t = s->total;
  require(t.inner_primes == seeds && t.source_components > 0 &&
              t.source_primes >= seeds && t.source_primes <= t.shell_primes,
          "source32: inconsistent source census");
  t.max_norm_sq = s->farthest.norm;
  t.a = s->farthest.a;
  t.b = s->farthest.b;
  return t;
}

}  // namespace campaign
