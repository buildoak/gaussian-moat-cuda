#include "lb_source/tileop_static_reach.h"

#include <algorithm>
#include <array>
#include <cassert>
#include <chrono>
#include <cstddef>
#include <limits>
#include <map>
#include <optional>
#include <set>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

#include "campaign/constants.h"
#include "lb_source/tileop_port_stream.h"

namespace lb_source {
namespace {

using StaticReachClock = std::chrono::steady_clock;

std::uint64_t static_reach_elapsed_ms(
    StaticReachClock::time_point begin,
    StaticReachClock::time_point end = StaticReachClock::now()) {
  if (end <= begin) {
    return 0;
  }
  return static_cast<std::uint64_t>(
      std::chrono::duration_cast<std::chrono::milliseconds>(end - begin)
          .count());
}

class Dsu {
 public:
  Dsu() = default;

  explicit Dsu(std::size_t n) : parent_(n), rank_(n, 0) {
    for (std::size_t i = 0; i < n; ++i) {
      parent_[i] = i;
    }
  }

  std::size_t add() {
    const std::size_t index = parent_.size();
    parent_.push_back(index);
    rank_.push_back(0);
    return index;
  }

  std::size_t find(std::size_t x) {
    assert(x < parent_.size());
    if (parent_[x] != x) {
      parent_[x] = find(parent_[x]);
    }
    return parent_[x];
  }

  void unite(std::size_t a, std::size_t b) {
    std::size_t ra = find(a);
    std::size_t rb = find(b);
    if (ra == rb) {
      return;
    }
    if (rank_[ra] < rank_[rb] || (rank_[ra] == rank_[rb] && rb < ra)) {
      std::swap(ra, rb);
    }
    parent_[rb] = ra;
    if (rank_[ra] == rank_[rb]) {
      ++rank_[ra];
    }
  }

  std::size_t size() const noexcept { return parent_.size(); }

 private:
  std::vector<std::size_t> parent_;
  std::vector<std::uint8_t> rank_;
};

using CoordKey = std::pair<std::int32_t, std::int32_t>;

struct PortRef {
  AtomId id = 0;
};

using RowPortTable = std::unordered_map<std::int32_t, std::vector<PortRef>>;

struct IncomingComponentState {
  std::uint8_t reach = 0;
  std::optional<std::size_t> representative;
};

struct IncomingSeparatorRecord {
  AtomId id = 0;
  std::uint64_t norm_sq = 0;
  std::size_t component = 0;
};

bool in_final_carry_window(std::uint64_t norm_sq, std::uint64_t outer_radius,
                           std::uint64_t carry_width,
                           bool allow_outer_overshoot);

class IncomingSeparatorView {
 public:
  IncomingSeparatorView() = default;

  explicit IncomingSeparatorView(const StaticReachSeparator& state) {
    for (std::size_t component = 0;
         component < state.component_partition.size(); ++component) {
      for (const AtomId id : state.component_partition[component]) {
        const auto carry_it = std::lower_bound(
            state.carry_atoms.begin(), state.carry_atoms.end(), id,
            [](const CarryAtom& atom, AtomId needle) {
              return atom.id < needle;
            });
        assert(carry_it != state.carry_atoms.end() && carry_it->id == id);
        IncomingSeparatorRecord record{
            .id = id,
            .norm_sq = carry_it->norm_sq,
            .component = component,
        };
        const std::optional<PortAtom> port = decode_port_atom_id(id);
        if (port.has_value()) {
          port_rows_[port->tile_j].push_back(record);
        } else {
          fallback_.push_back(record);
        }
      }
    }
    for (auto& [_, records] : port_rows_) {
      sort_records(records);
    }
    sort_records(fallback_);
  }

  explicit IncomingSeparatorView(const StaticReachCompactSeparator& state) {
    for (std::size_t component = 0;
         component < state.reach_per_component.size(); ++component) {
      const std::uint64_t begin = state.component_offsets[component];
      const std::uint64_t end = state.component_offsets[component + 1];
      for (std::uint64_t offset = begin; offset < end; ++offset) {
        const CarryAtom& atom = state.component_carry_atoms[offset];
        IncomingSeparatorRecord record{
            .id = atom.id,
            .norm_sq = atom.norm_sq,
            .component = component,
        };
        const std::optional<PortAtom> port = decode_port_atom_id(atom.id);
        if (port.has_value()) {
          port_rows_[port->tile_j].push_back(record);
        } else {
          fallback_.push_back(record);
        }
      }
    }
    for (auto& [_, records] : port_rows_) {
      sort_records(records);
    }
    sort_records(fallback_);
  }

  const IncomingSeparatorRecord* find(AtomId id) const {
    const std::optional<PortAtom> port = decode_port_atom_id(id);
    if (port.has_value()) {
      const auto row_it = port_rows_.find(port->tile_j);
      if (row_it == port_rows_.end()) {
        return nullptr;
      }
      return find_in_records(row_it->second, id);
    }
    return find_in_records(fallback_, id);
  }

  const std::vector<IncomingSeparatorRecord>* port_row_records(
      std::int32_t tile_j) const {
    const auto row_it = port_rows_.find(tile_j);
    if (row_it == port_rows_.end()) {
      return nullptr;
    }
    return &row_it->second;
  }

  const IncomingSeparatorRecord* find_in_port_row(
      const std::vector<IncomingSeparatorRecord>& records, AtomId id) const {
    return find_in_records(records, id);
  }

  template <typename Fn>
  bool for_each_final_carry_candidate(std::uint64_t outer_radius,
                                      std::uint64_t carry_width,
                                      Fn&& fn) const {
    auto visit = [&](const std::vector<IncomingSeparatorRecord>& records) {
      for (const IncomingSeparatorRecord& record : records) {
        if (!in_final_carry_window(
                record.norm_sq, outer_radius, carry_width,
                decode_port_atom_id(record.id).has_value())) {
          continue;
        }
        if (!fn(record)) {
          return false;
        }
      }
      return true;
    };
    for (const auto& [_, records] : port_rows_) {
      if (!visit(records)) {
        return false;
      }
    }
    return visit(fallback_);
  }

  std::size_t record_count() const noexcept {
    std::size_t count = fallback_.size();
    for (const auto& [_, records] : port_rows_) {
      count += records.size();
    }
    return count;
  }

 private:
  static void sort_records(std::vector<IncomingSeparatorRecord>& records) {
    std::sort(records.begin(), records.end(),
              [](const IncomingSeparatorRecord& lhs,
                 const IncomingSeparatorRecord& rhs) {
                return lhs.id < rhs.id;
              });
  }

  static const IncomingSeparatorRecord* find_in_records(
      const std::vector<IncomingSeparatorRecord>& records,
      AtomId id) {
    const auto it = std::lower_bound(
        records.begin(), records.end(), id,
        [](const IncomingSeparatorRecord& record, AtomId needle) {
          return record.id < needle;
        });
    if (it == records.end() || it->id != id) {
      return nullptr;
    }
    return &*it;
  }

  std::unordered_map<std::int32_t, std::vector<IncomingSeparatorRecord>>
      port_rows_;
  std::vector<IncomingSeparatorRecord> fallback_;
};

class ComponentLinks {
 public:
  static constexpr std::size_t kNpos =
      std::numeric_limits<std::size_t>::max();

  void reserve_heads(std::size_t count) { heads_.reserve(count); }

  void resize_heads(std::size_t count) { heads_.assign(count, kNpos); }

  void add_head() { heads_.push_back(kNpos); }

  void add(std::size_t head, std::size_t component) {
    assert(head < heads_.size());
    for (std::size_t cursor = heads_[head]; cursor != kNpos;
         cursor = next_[cursor]) {
      if (components_[cursor] == component) {
        return;
      }
    }
    const std::size_t link = components_.size();
    components_.push_back(component);
    next_.push_back(heads_[head]);
    heads_[head] = link;
  }

  void add_assuming_absent(std::size_t head, std::size_t component) {
    assert(head < heads_.size());
    const std::size_t link = components_.size();
    components_.push_back(component);
    next_.push_back(heads_[head]);
    heads_[head] = link;
  }

  template <typename Fn>
  void for_each(std::size_t head, Fn&& fn) const {
    assert(head < heads_.size());
    for (std::size_t cursor = heads_[head]; cursor != kNpos;
         cursor = next_[cursor]) {
      fn(components_[cursor]);
    }
  }

  std::size_t link_count() const noexcept { return components_.size(); }

 private:
  std::vector<std::size_t> heads_;
  std::vector<std::size_t> components_;
  std::vector<std::size_t> next_;
};

struct CoordKeyHash {
  std::size_t operator()(const CoordKey& key) const noexcept {
    const auto a = static_cast<std::uint32_t>(key.first);
    const auto b = static_cast<std::uint32_t>(key.second);
    return (static_cast<std::uint64_t>(a) << 32) ^ b;
  }
};

struct FaceKey {
  CoordKey coord;
  int face = 0;

  friend bool operator==(const FaceKey&, const FaceKey&) = default;
};

struct FaceKeyHash {
  std::size_t operator()(const FaceKey& key) const noexcept {
    const std::uint64_t coord_hash = CoordKeyHash{}(key.coord);
    return static_cast<std::size_t>(
        coord_hash ^ (static_cast<std::uint64_t>(key.face) << 1));
  }
};

StaticReachProcessResult reject(RejectReason reason, std::string diagnostic,
                                std::uint64_t carry_width = 0) {
  StaticReachProcessResult result;
  result.reject = reason;
  result.diagnostic = std::move(diagnostic);
  result.carry_width = carry_width;
  return result;
}

bool in_final_carry_window(std::uint64_t norm_sq, std::uint64_t outer_radius,
                           std::uint64_t carry_width,
                           bool allow_outer_overshoot) {
  if (!allow_outer_overshoot && norm_sq > outer_radius * outer_radius) {
    return false;
  }
  const std::uint64_t inner_radius =
      outer_radius > carry_width ? outer_radius - carry_width : 0;
  return norm_sq >= inner_radius * inner_radius;
}

void sort_unique_atom_ids(std::vector<AtomId>& ids) {
  std::sort(ids.begin(), ids.end());
  ids.erase(std::unique(ids.begin(), ids.end()), ids.end());
}

void sort_unique_edges(std::vector<std::pair<AtomId, AtomId>>& edges) {
  std::sort(edges.begin(), edges.end());
  edges.erase(std::unique(edges.begin(), edges.end()), edges.end());
}

bool is_sorted_unique_atom_ids(const std::vector<AtomId>& ids) {
  return std::adjacent_find(ids.begin(), ids.end(),
                            [](AtomId lhs, AtomId rhs) {
                              return lhs >= rhs;
                            }) == ids.end();
}

bool is_canonical_static_reach_separator_shape(
    const StaticReachSeparator& state) {
  if (state.component_partition.size() != state.reach_per_component.size()) {
    return false;
  }
  if (std::adjacent_find(state.carry_atoms.begin(), state.carry_atoms.end(),
                         [](const CarryAtom& lhs, const CarryAtom& rhs) {
                           if (lhs.id != rhs.id) {
                             return lhs.id >= rhs.id;
                           }
                           return lhs.norm_sq >= rhs.norm_sq;
                         }) != state.carry_atoms.end()) {
    return false;
  }
  for (const std::vector<AtomId>& component : state.component_partition) {
    if (!is_sorted_unique_atom_ids(component)) {
      return false;
    }
  }
  return std::adjacent_find(
             state.component_partition.begin(),
             state.component_partition.end(),
             [](const std::vector<AtomId>& lhs,
                const std::vector<AtomId>& rhs) {
               return std::lexicographical_compare(
                   rhs.begin(), rhs.end(), lhs.begin(), lhs.end());
             }) == state.component_partition.end();
}

const StaticReachSeparator* validated_canonical_separator_view(
    const StaticReachSeparator& incoming,
    std::optional<StaticReachSeparator>& canonical_storage,
    std::string& validation) {
  if (is_canonical_static_reach_separator_shape(incoming)) {
    validation = validate_static_reach_separator(incoming);
    if (validation.empty()) {
      return &incoming;
    }
  }
  canonical_storage = canonicalize_static_reach_separator(incoming);
  validation = validate_static_reach_separator(*canonical_storage);
  if (!validation.empty()) {
    return nullptr;
  }
  return &*canonical_storage;
}

bool stable_atom_id(AtomId id) {
  return decode_coordinate_atom_id(id).has_value() ||
         decode_port_atom_id(id).has_value();
}

bool policy_seeds_inner(StaticReachSeedPolicy policy) {
  return policy == StaticReachSeedPolicy::kOneBand ||
         policy == StaticReachSeedPolicy::kFirstBand;
}

bool policy_seeds_outer(StaticReachSeedPolicy policy) {
  return policy == StaticReachSeedPolicy::kOneBand ||
         policy == StaticReachSeedPolicy::kFinalBand;
}

std::uint8_t apply_seed_policy(std::uint8_t reach,
                               StaticReachSeedPolicy policy) {
  std::uint8_t allowed = 0;
  if (policy_seeds_inner(policy)) {
    allowed |= kStaticReachInner;
  }
  if (policy_seeds_outer(policy)) {
    allowed |= kStaticReachOuter;
  }
  return reach & allowed;
}

StaticReachSeedPolicy stitched_seed_policy(std::size_t index,
                                           std::size_t count,
                                           bool has_incoming) {
  const bool first_global_band = index == 0 && !has_incoming;
  const bool final_global_band = index + 1 == count;
  if (first_global_band && final_global_band) {
    return StaticReachSeedPolicy::kOneBand;
  }
  if (first_global_band) {
    return StaticReachSeedPolicy::kFirstBand;
  }
  if (final_global_band) {
    return StaticReachSeedPolicy::kFinalBand;
  }
  return StaticReachSeedPolicy::kInteriorBand;
}

void add_edge(std::vector<std::pair<AtomId, AtomId>>& edges, AtomId lhs,
              AtomId rhs) {
  if (lhs == rhs) {
    return;
  }
  if (rhs < lhs) {
    std::swap(lhs, rhs);
  }
  edges.push_back({lhs, rhs});
}

const std::vector<PortRef>& face_ports_or_empty(
    const std::unordered_map<FaceKey, std::vector<PortRef>, FaceKeyHash>&
        by_face,
    const CoordKey& coord,
    campaign::Face face) {
  static const std::vector<PortRef> kEmpty;
  const auto it = by_face.find({coord, static_cast<int>(face)});
  if (it == by_face.end()) {
    return kEmpty;
  }
  return it->second;
}

std::size_t estimated_streaming_port_atom_capacity(
    std::size_t tile_count, std::size_t incoming_atoms) {
  constexpr std::size_t kObservedK36PortsPerTile = 160;
  const std::size_t max_size = std::numeric_limits<std::size_t>::max();
  const std::size_t tile_capacity =
      tile_count > max_size / kObservedK36PortsPerTile
          ? max_size
          : tile_count * kObservedK36PortsPerTile;
  return tile_capacity > max_size - incoming_atoms
             ? max_size
             : tile_capacity + incoming_atoms;
}

}  // namespace

StaticReachSeparator canonicalize_static_reach_separator(
    const StaticReachSeparator& state) {
  StaticReachSeparator out;
  out.carry_atoms = state.carry_atoms;
  std::sort(out.carry_atoms.begin(), out.carry_atoms.end(),
            [](const CarryAtom& a, const CarryAtom& b) {
              if (a.id != b.id) {
                return a.id < b.id;
              }
              return a.norm_sq < b.norm_sq;
            });

  std::vector<std::pair<std::vector<AtomId>, std::uint8_t>> components;
  components.reserve(state.component_partition.size());
  for (std::size_t i = 0; i < state.component_partition.size(); ++i) {
    std::vector<AtomId> component = state.component_partition[i];
    sort_unique_atom_ids(component);
    const std::uint8_t reach =
        i < state.reach_per_component.size() ? state.reach_per_component[i]
                                             : 0;
    components.push_back({std::move(component), reach});
  }

  std::sort(components.begin(), components.end(),
            [](const auto& lhs, const auto& rhs) {
              return std::lexicographical_compare(
                  lhs.first.begin(), lhs.first.end(), rhs.first.begin(),
                  rhs.first.end());
            });

  out.component_partition.reserve(components.size());
  out.reach_per_component.reserve(components.size());
  for (auto& [component, reach] : components) {
    out.component_partition.push_back(std::move(component));
    out.reach_per_component.push_back(reach);
  }
  return out;
}

std::string validate_static_reach_separator(
    const StaticReachSeparator& state) {
  if (state.component_partition.size() != state.reach_per_component.size()) {
    return "reach-bit count does not match component count";
  }

  std::set<AtomId> carry_atoms;
  for (const CarryAtom& atom : state.carry_atoms) {
    if (!stable_atom_id(atom.id)) {
      return "unstable carry atom id";
    }
    const std::optional<CoordinateAtom> coordinate =
        decode_coordinate_atom_id(atom.id);
    if (coordinate.has_value() && coordinate->norm_sq != atom.norm_sq) {
      return "carry atom norm does not match coordinate atom";
    }
    if (!carry_atoms.insert(atom.id).second) {
      return "duplicate carry atom";
    }
  }

  std::set<AtomId> partition_atoms;
  for (std::size_t c = 0; c < state.component_partition.size(); ++c) {
    if ((state.reach_per_component[c] & ~kStaticReachBoth) != 0) {
      return "invalid reach bits";
    }
    const auto& component = state.component_partition[c];
    if (component.empty()) {
      return "empty component";
    }
    if (!is_sorted_unique_atom_ids(component)) {
      return "component atoms are not sorted unique";
    }
    for (const AtomId id : component) {
      if (carry_atoms.find(id) == carry_atoms.end()) {
        return "component references non-carry atom";
      }
      if (!partition_atoms.insert(id).second) {
        return "carry atom appears in multiple components";
      }
    }
  }
  if (partition_atoms != carry_atoms) {
    return "component partition does not cover all carry atoms";
  }
  return "";
}

std::string validate_static_reach_compact_separator(
    const StaticReachCompactSeparator& state) {
  if (state.component_offsets.size() != state.reach_per_component.size() + 1) {
    return "compact offset count does not match component count";
  }
  if (state.component_offsets.empty() || state.component_offsets.front() != 0) {
    return "compact offsets do not start at zero";
  }
  if (state.component_offsets.back() != state.component_carry_atoms.size()) {
    return "compact offsets do not cover component carry atoms";
  }

  std::uint64_t previous_begin = 0;
  std::uint64_t previous_end = 0;
  bool have_previous_component = false;
  std::set<AtomId> partition_atoms;
  for (std::size_t component = 0;
       component < state.reach_per_component.size(); ++component) {
    if ((state.reach_per_component[component] & ~kStaticReachBoth) != 0) {
      return "invalid compact reach bits";
    }
    const std::uint64_t begin = state.component_offsets[component];
    const std::uint64_t end = state.component_offsets[component + 1];
    if (begin > end || end > state.component_carry_atoms.size()) {
      return "compact component offsets are not monotonic";
    }
    if (begin == end) {
      return "empty compact component";
    }
    for (std::uint64_t offset = begin; offset < end; ++offset) {
      const CarryAtom& atom = state.component_carry_atoms[offset];
      if (!stable_atom_id(atom.id)) {
        return "unstable compact carry atom id";
      }
      const std::optional<CoordinateAtom> coordinate =
          decode_coordinate_atom_id(atom.id);
      if (coordinate.has_value() && coordinate->norm_sq != atom.norm_sq) {
        return "compact carry atom norm does not match coordinate atom";
      }
      if (offset > begin &&
          state.component_carry_atoms[offset - 1].id >= atom.id) {
        return "compact component atoms are not sorted unique";
      }
      if (!partition_atoms.insert(atom.id).second) {
        return "compact carry atom appears in multiple components";
      }
    }
    if (have_previous_component &&
        !std::lexicographical_compare(
            state.component_carry_atoms.begin() +
                static_cast<std::ptrdiff_t>(previous_begin),
            state.component_carry_atoms.begin() +
                static_cast<std::ptrdiff_t>(previous_end),
            state.component_carry_atoms.begin() +
                static_cast<std::ptrdiff_t>(begin),
            state.component_carry_atoms.begin() +
                static_cast<std::ptrdiff_t>(end),
            [](const CarryAtom& lhs, const CarryAtom& rhs) {
              return lhs.id < rhs.id;
            })) {
      return "compact components are not canonical sorted";
    }
    previous_begin = begin;
    previous_end = end;
    have_previous_component = true;
  }
  return "";
}

StaticReachCompactSeparator compact_static_reach_separator(
    const StaticReachSeparator& state) {
  const StaticReachSeparator canonical =
      canonicalize_static_reach_separator(state);
  StaticReachCompactSeparator out;
  out.component_offsets.reserve(canonical.component_partition.size() + 1);
  out.reach_per_component = canonical.reach_per_component;
  out.component_offsets.push_back(0);
  for (const std::vector<AtomId>& component :
       canonical.component_partition) {
    for (const AtomId id : component) {
      const auto carry_it = std::lower_bound(
          canonical.carry_atoms.begin(), canonical.carry_atoms.end(), id,
          [](const CarryAtom& atom, AtomId needle) {
            return atom.id < needle;
          });
      assert(carry_it != canonical.carry_atoms.end() && carry_it->id == id);
      out.component_carry_atoms.push_back(*carry_it);
    }
    out.component_offsets.push_back(
        static_cast<std::uint64_t>(out.component_carry_atoms.size()));
  }
  return out;
}

StaticReachSeparator materialize_static_reach_compact_separator(
    const StaticReachCompactSeparator& state) {
  StaticReachSeparator out;
  if (!validate_static_reach_compact_separator(state).empty()) {
    return out;
  }
  out.carry_atoms = state.component_carry_atoms;
  std::sort(out.carry_atoms.begin(), out.carry_atoms.end(),
            [](const CarryAtom& lhs, const CarryAtom& rhs) {
              if (lhs.id != rhs.id) {
                return lhs.id < rhs.id;
              }
              return lhs.norm_sq < rhs.norm_sq;
            });
  out.component_partition.reserve(state.reach_per_component.size());
  out.reach_per_component = state.reach_per_component;
  for (std::size_t component = 0;
       component < state.reach_per_component.size(); ++component) {
    const std::uint64_t begin = state.component_offsets[component];
    const std::uint64_t end = state.component_offsets[component + 1];
    std::vector<AtomId>& ids = out.component_partition.emplace_back();
    ids.reserve(static_cast<std::size_t>(end - begin));
    for (std::uint64_t offset = begin; offset < end; ++offset) {
      ids.push_back(state.component_carry_atoms[offset].id);
    }
  }
  return out;
}

TileOpStaticReachMicrobandResult build_tileop_static_reach_microband(
    const TileOpStaticReachInput& input) {
  TileOpStaticReachMicrobandResult result;
  result.band.k_sq = input.k_sq;
  result.band.outer_radius = input.outer_radius;
  result.band.seed_policy = input.seed_policy;

  if (input.k_sq == 0 || input.outer_radius == 0) {
    result.diagnostic = "k_sq and outer_radius must be positive";
    return result;
  }
  if (input.coords.size() != input.tileops.size()) {
    result.diagnostic = "coords and tileops size mismatch";
    return result;
  }

  std::unordered_map<CoordKey, std::size_t, CoordKeyHash> index_by_coord;
  std::unordered_map<FaceKey, std::vector<PortRef>, FaceKeyHash> ports_by_face;
  std::vector<std::pair<AtomId, AtomId>> internal_edges;
  std::vector<std::pair<AtomId, AtomId>> seam_edges;
  index_by_coord.reserve(input.coords.size());
  ports_by_face.reserve(input.coords.size() * 2);

  for (std::size_t t = 0; t < input.coords.size(); ++t) {
    const campaign::TileCoord& coord = input.coords[t];
    const campaign::TileOp& op = input.tileops[t];
    const CoordKey key{coord.i, coord.j};
    if (!index_by_coord.emplace(key, t).second) {
      result.diagnostic = "duplicate TileOp coordinate";
      return result;
    }

    const TileOpPortDecodedTile decoded =
        decode_tileop_ports(coord, op, policy_seeds_inner(input.seed_policy));
    if (!decoded.accepted()) {
      result.diagnostic = decoded.diagnostic;
      return result;
    }
    if (decoded.overflow) {
      ++result.overflow_tiles;
      result.band.force_overflow = true;
      continue;
    }
    if (decoded.empty) {
      ++result.empty_tiles;
      continue;
    }

    std::array<std::uint8_t, 256> reach_by_label{};
    for (const TileOpDecodedPort& port : decoded.ports) {
      std::uint8_t reach = 0;
      if (port.certified_source) {
        reach |= kStaticReachInner;
      }
      if (policy_seeds_outer(input.seed_policy) && port.certified_sink) {
        reach |= kStaticReachOuter;
      }
      reach_by_label[port.local_label] |= reach;
    }

    for (const TileOpDecodedPort& port : decoded.ports) {
      const std::uint8_t reach = reach_by_label[port.local_label];
      if ((reach & kStaticReachInner) != 0) {
        ++result.inner_seed_ports;
      }
      if ((reach & kStaticReachOuter) != 0) {
        ++result.outer_seed_ports;
      }
      result.band.atoms.push_back(StaticReachBandAtom{
          .id = port.id,
          .norm_sq = port.support_norm_sq,
          .reach = reach,
          .allow_outer_overshoot_carry = true,
      });
      ++result.port_atoms;
    }
    for (const auto& edge : decoded.internal_edges) {
      add_edge(internal_edges, edge.first, edge.second);
    }

    for (const TileOpDecodedPort& port : decoded.ports) {
      ports_by_face[{key, port.face}].push_back(PortRef{port.id});
    }
  }

  for (const auto& [coord, t] : index_by_coord) {
    const campaign::TileOp& op = input.tileops[t];
    if ((op.tile_flags & campaign::OVERFLOW_BIT) != 0) {
      continue;
    }

    const CoordKey above{coord.first, coord.second + 1};
    const auto above_it = index_by_coord.find(above);
    if (above_it != index_by_coord.end() &&
        (input.tileops[above_it->second].tile_flags &
         campaign::OVERFLOW_BIT) == 0) {
      const auto& lower_ports =
          face_ports_or_empty(ports_by_face, coord, campaign::Face::O);
      const auto& upper_ports =
          face_ports_or_empty(ports_by_face, above, campaign::Face::I);
      if (lower_ports.size() != upper_ports.size()) {
        result.diagnostic = "I/O TileOp port count mismatch";
        return result;
      }
      for (std::size_t p = 0; p < lower_ports.size(); ++p) {
        add_edge(seam_edges, lower_ports[p].id, upper_ports[p].id);
      }
    }

    const CoordKey right{coord.first + 1, coord.second};
    const auto right_it = index_by_coord.find(right);
    if (right_it != index_by_coord.end() &&
        (input.tileops[right_it->second].tile_flags &
         campaign::OVERFLOW_BIT) == 0) {
      const auto& left_ports =
          face_ports_or_empty(ports_by_face, coord, campaign::Face::R);
      const auto& right_ports =
          face_ports_or_empty(ports_by_face, right, campaign::Face::L);
      if (left_ports.size() != right_ports.size()) {
        result.diagnostic = "L/R TileOp port count mismatch";
        return result;
      }
      for (std::size_t p = 0; p < left_ports.size(); ++p) {
        add_edge(seam_edges, left_ports[p].id, right_ports[p].id);
      }
    }
  }

  sort_unique_edges(internal_edges);
  sort_unique_edges(seam_edges);
  result.internal_edges = internal_edges.size();
  result.seam_edges = 0;
  result.band.edges = std::move(internal_edges);
  result.band.edges.reserve(result.band.edges.size() + seam_edges.size());
  for (const auto& edge : seam_edges) {
    if (!std::binary_search(result.band.edges.begin(), result.band.edges.end(),
                            edge)) {
      result.band.edges.push_back(edge);
      ++result.seam_edges;
    }
  }
  return result;
}

TileOpStaticReachStreamingResult process_tileop_static_reach_microband_streaming_core(
    const TileOpStaticReachInput& input,
    const StaticReachSeparator* incoming_public,
    const StaticReachCompactSeparator* incoming_compact,
    bool materialize_public_outgoing,
    const StaticReachProcessOptions& options) {
  TileOpStaticReachStreamingResult result;
  const std::uint64_t carry_width = ceil_sqrt(input.k_sq);
  bool spanning_latched = false;
  std::uint64_t resident_edges_since_compaction = 0;
  auto reject_stream = [&](RejectReason reason, std::string diagnostic) {
    result.process = reject(reason, std::move(diagnostic), carry_width);
    return result;
  };

  if (input.k_sq == 0 || input.outer_radius == 0) {
    return reject_stream(RejectReason::kMalformed,
                         "k_sq and outer_radius must be positive");
  }
  if (input.outer_radius >
      std::numeric_limits<std::uint64_t>::max() / input.outer_radius) {
    return reject_stream(RejectReason::kMalformed,
                         "outer radius square overflows");
  }
  if (input.coords.size() != input.tileops.size()) {
    return reject_stream(RejectReason::kMalformed,
                         "coords and tileops size mismatch");
  }

  std::vector<std::size_t> order;
  bool row_major = true;
  for (std::size_t p = 1; p < input.coords.size(); ++p) {
    const campaign::TileCoord& prev = input.coords[p - 1];
    const campaign::TileCoord& curr = input.coords[p];
    if (prev.j > curr.j || (prev.j == curr.j && prev.i > curr.i)) {
      row_major = false;
      break;
    }
  }
  if (!row_major) {
    order.reserve(input.coords.size());
    for (std::size_t i = 0; i < input.coords.size(); ++i) {
      order.push_back(i);
    }
    std::sort(order.begin(), order.end(), [&](std::size_t lhs,
                                              std::size_t rhs) {
      const campaign::TileCoord& a = input.coords[lhs];
      const campaign::TileCoord& b = input.coords[rhs];
      if (a.j != b.j) {
        return a.j < b.j;
      }
      return a.i < b.i;
    });
  }
  const std::size_t ordered_count =
      row_major ? input.coords.size() : order.size();
  auto ordered_index = [&](std::size_t p) {
    return row_major ? p : order[p];
  };
  for (std::size_t p = 1; p < ordered_count; ++p) {
    const campaign::TileCoord& prev = input.coords[ordered_index(p - 1)];
    const campaign::TileCoord& curr = input.coords[ordered_index(p)];
    if (prev.i == curr.i && prev.j == curr.j) {
      return reject_stream(RejectReason::kMalformed,
                           "duplicate TileOp coordinate");
    }
  }

  const std::size_t expected_atoms =
      estimated_streaming_port_atom_capacity(1, 0);
  std::vector<StaticReachBandAtom> all_atoms;
  all_atoms.reserve(expected_atoms);
  std::unordered_map<AtomId, std::size_t> index_by_id;
  index_by_id.reserve(expected_atoms);
  std::vector<std::uint8_t> seen_band_atom_by_index;
  seen_band_atom_by_index.reserve(all_atoms.capacity());
  std::optional<IncomingSeparatorView> incoming_view;
  std::vector<IncomingComponentState> incoming_components;
  ComponentLinks represented_incoming_components;
  represented_incoming_components.reserve_heads(expected_atoms);
  std::unordered_set<AtomId> shadow_retired_ids;
  Dsu dsu;

  auto observe_atom_residency = [&]() {
    result.max_resident_atoms =
        std::max<std::uint64_t>(result.max_resident_atoms,
                                static_cast<std::uint64_t>(all_atoms.size()));
    result.max_live_frontier_atoms =
        std::max<std::uint64_t>(result.max_live_frontier_atoms,
                                static_cast<std::uint64_t>(all_atoms.size()));
    result.max_dsu_nodes =
        std::max<std::uint64_t>(result.max_dsu_nodes,
                                static_cast<std::uint64_t>(dsu.size()));
    result.max_index_entries =
        std::max<std::uint64_t>(
            result.max_index_entries,
            static_cast<std::uint64_t>(index_by_id.size()));
    result.max_represented_incoming_links =
        std::max<std::uint64_t>(
            result.max_represented_incoming_links,
            static_cast<std::uint64_t>(
                represented_incoming_components.link_count()));
  };
  auto attach_incoming_component = [&](std::size_t index,
                                       std::size_t component) {
    represented_incoming_components.add(index, component);
    IncomingComponentState& state = incoming_components[component];
    all_atoms[index].reach |= state.reach;
    if (state.representative.has_value() &&
        *state.representative != index) {
      dsu.unite(*state.representative, index);
    }
    state.representative = index;
  };
  auto add_atom =
      [&](StaticReachBandAtom atom, bool allow_existing,
          const std::vector<IncomingSeparatorRecord>* incoming_port_row,
          bool known_resident_port_row) -> std::optional<std::size_t> {
    if (shadow_retired_ids.find(atom.id) != shadow_retired_ids.end()) {
      ++result.retirement_reobserve_violations;
    }
    if ((atom.reach & ~kStaticReachBoth) != 0) {
      result.process = reject(RejectReason::kMalformed,
                              "invalid band atom reach bits", carry_width);
      return std::nullopt;
    }
    if (!stable_atom_id(atom.id)) {
      result.process = reject(RejectReason::kMalformed,
                              "band atom has unstable id", carry_width);
      return std::nullopt;
    }
    const std::optional<CoordinateAtom> coordinate =
        decode_coordinate_atom_id(atom.id);
    if (coordinate.has_value() && coordinate->norm_sq != atom.norm_sq) {
      result.process = reject(RejectReason::kMalformed,
                              "band atom norm does not match coordinate atom",
                              carry_width);
      return std::nullopt;
    }
    std::optional<std::size_t> incoming_component;
    if (incoming_view.has_value()) {
      const IncomingSeparatorRecord* incoming_record = nullptr;
      if (known_resident_port_row) {
        if (incoming_port_row != nullptr) {
          ++result.incoming_row_lookup_probes;
          incoming_record =
              incoming_view->find_in_port_row(*incoming_port_row, atom.id);
        } else {
          ++result.incoming_row_lookup_skips;
        }
      } else {
        ++result.incoming_row_lookup_probes;
        incoming_record = incoming_view->find(atom.id);
      }
      if (incoming_record != nullptr) {
        if (incoming_record->norm_sq != atom.norm_sq) {
          result.process = reject(
              RejectReason::kMalformed,
              "incoming carry atom norm does not match band atom",
              carry_width);
          return std::nullopt;
        }
        incoming_component = incoming_record->component;
        atom.reach |= incoming_components[*incoming_component].reach;
      }
    }

    const auto existing = index_by_id.find(atom.id);
    if (existing != index_by_id.end()) {
      StaticReachBandAtom& current = all_atoms[existing->second];
      if (!allow_existing) {
        if (seen_band_atom_by_index[existing->second] != 0) {
          result.process = reject(RejectReason::kMalformed,
                                  "duplicate band atom id", carry_width);
          return std::nullopt;
        }
        seen_band_atom_by_index[existing->second] = 1;
      }
      if (current.norm_sq != atom.norm_sq) {
        result.process = reject(
            RejectReason::kMalformed,
            "incoming carry atom norm does not match band atom", carry_width);
        return std::nullopt;
      }
      current.reach |= atom.reach;
      current.allow_outer_overshoot_carry =
          current.allow_outer_overshoot_carry ||
          atom.allow_outer_overshoot_carry;
      if (incoming_component.has_value()) {
        attach_incoming_component(existing->second, *incoming_component);
      }
      observe_atom_residency();
      return existing->second;
    }

    const std::size_t index = dsu.add();
    assert(index == all_atoms.size());
    index_by_id.emplace(atom.id, index);
    all_atoms.push_back(atom);
    seen_band_atom_by_index.push_back(allow_existing ? 0 : 1);
    represented_incoming_components.add_head();
    if (incoming_component.has_value()) {
      attach_incoming_component(index, *incoming_component);
    }
    observe_atom_residency();
    return index;
  };
  auto union_atoms = [&](AtomId lhs, AtomId rhs,
                         bool internal_edge) -> bool {
    if (lhs == rhs) {
      return true;
    }
    if (shadow_retired_ids.find(lhs) != shadow_retired_ids.end() ||
        shadow_retired_ids.find(rhs) != shadow_retired_ids.end()) {
      ++result.retirement_pending_edge_violations;
    }
    const auto ia = index_by_id.find(lhs);
    const auto ib = index_by_id.find(rhs);
    if (ia == index_by_id.end() || ib == index_by_id.end()) {
      ++result.retirement_pending_edge_violations;
      result.process = reject(RejectReason::kMalformed,
                              "edge references missing atom", carry_width);
      return false;
    }
    dsu.unite(ia->second, ib->second);
    if (internal_edge) {
      ++result.internal_edges;
    } else {
      ++result.seam_edges;
    }
    ++resident_edges_since_compaction;
    result.max_resident_edges =
        std::max(result.max_resident_edges, resident_edges_since_compaction);
    return true;
  };
  auto ports_for_decoded_face = [](const TileOpPortDecodedTile& decoded,
                                   campaign::Face face) {
    std::vector<PortRef> ports;
    for (const TileOpDecodedPort& port : decoded.ports) {
      if (port.face == static_cast<std::uint8_t>(face)) {
        ports.push_back(PortRef{port.id});
      }
    }
    return ports;
  };
  auto compact_frontier =
      [&](const RowPortTable& pending_o,
          std::int32_t /*completed_row*/,
          bool /*final_compaction*/) {
        const auto compaction_begin = StaticReachClock::now();
        if (all_atoms.empty()) {
          result.split_telemetry.frontier_compaction_ms +=
              static_reach_elapsed_ms(compaction_begin);
          return;
        }
        ++result.frontier_compactions;

        std::vector<std::uint8_t> root_reach(dsu.size(), 0);
        std::vector<std::size_t> root_atoms(dsu.size(), 0);
        std::vector<std::size_t> root_live_atoms(dsu.size(), 0);
        std::vector<std::uint8_t> live(all_atoms.size(), 0);
        ComponentLinks root_incoming_components;
        root_incoming_components.resize_heads(dsu.size());
        std::uint64_t live_count = 0;

        for (std::size_t i = 0; i < all_atoms.size(); ++i) {
          const std::size_t root = dsu.find(i);
          root_reach[root] |= all_atoms[i].reach;
          ++root_atoms[root];
          represented_incoming_components.for_each(
              i, [&](std::size_t component) {
                root_incoming_components.add_assuming_absent(root, component);
              });
        }
        std::vector<std::size_t> root_incoming_seen_epoch(
            incoming_components.size(), 0);
        std::size_t root_incoming_epoch = 0;
        auto for_each_unique_root_incoming =
            [&](std::size_t root, const auto& fn) {
              ++root_incoming_epoch;
              if (root_incoming_epoch == 0) {
                std::fill(root_incoming_seen_epoch.begin(),
                          root_incoming_seen_epoch.end(), 0);
                ++root_incoming_epoch;
              }
              root_incoming_components.for_each(
                  root, [&](std::size_t component) {
                    assert(component < root_incoming_seen_epoch.size());
                    if (root_incoming_seen_epoch[component] ==
                        root_incoming_epoch) {
                      return;
                    }
                    root_incoming_seen_epoch[component] = root_incoming_epoch;
                    fn(component);
                  });
            };
        auto mark_live = [&](std::size_t index) {
          if (live[index] != 0) {
            return;
          }
          live[index] = 1;
          ++live_count;
          ++root_live_atoms[dsu.find(index)];
        };
        std::uint64_t unique_root_incoming_links = 0;
        for (std::size_t root = 0; root < dsu.size(); ++root) {
          for_each_unique_root_incoming(root, [&](std::size_t component) {
            ++unique_root_incoming_links;
            root_reach[root] |= incoming_components[component].reach;
          });
        }
        result.max_root_incoming_links =
            std::max(result.max_root_incoming_links,
                     unique_root_incoming_links);
        for (std::size_t i = 0; i < all_atoms.size(); ++i) {
          const StaticReachBandAtom& atom = all_atoms[i];
          if (in_final_carry_window(atom.norm_sq, input.outer_radius,
                                    carry_width,
                                    atom.allow_outer_overshoot_carry)) {
            mark_live(i);
          }
        }
        for (const auto& [_, ports] : pending_o) {
          for (const PortRef& port : ports) {
            const auto it = index_by_id.find(port.id);
            if (it != index_by_id.end()) {
              mark_live(it->second);
            }
          }
        }

        result.max_live_frontier_atoms =
            std::max(result.max_live_frontier_atoms, live_count);

        for (std::size_t root = 0; root < root_atoms.size(); ++root) {
          if (root_atoms[root] == 0) {
            continue;
          }
          if ((root_reach[root] & kStaticReachBoth) == kStaticReachBoth) {
            spanning_latched = true;
          }
          for_each_unique_root_incoming(root, [&](std::size_t component) {
            incoming_components[component].reach |= root_reach[root];
            incoming_components[component].representative.reset();
          });
          if (root_live_atoms[root] == 0) {
            ++result.retired_components;
          }
        }

        const auto retirement_begin = StaticReachClock::now();
        result.split_telemetry.frontier_compaction_ms +=
            static_reach_elapsed_ms(compaction_begin, retirement_begin);
        if (options.shadow_frontier_retirement) {
          for (std::size_t i = 0; i < all_atoms.size(); ++i) {
            if (live[i] == 0 && shadow_retired_ids.insert(all_atoms[i].id).second) {
              ++result.retired_atoms;
            }
          }
          result.split_telemetry.retirement_shadow_checks_ms +=
              static_reach_elapsed_ms(retirement_begin);
          return;
        }
        if (!options.enable_frontier_retirement) {
          result.split_telemetry.retirement_shadow_checks_ms +=
              static_reach_elapsed_ms(retirement_begin);
          return;
        }

        std::vector<StaticReachBandAtom> next_atoms;
        std::vector<std::uint8_t> next_seen;
        ComponentLinks next_represented;
        std::unordered_map<AtomId, std::size_t> next_index_by_id;
        std::vector<std::size_t> old_to_new(
            all_atoms.size(), std::numeric_limits<std::size_t>::max());
        Dsu next_dsu;
        next_atoms.reserve(static_cast<std::size_t>(live_count));
        next_seen.reserve(static_cast<std::size_t>(live_count));
        next_represented.reserve_heads(static_cast<std::size_t>(live_count));
        next_index_by_id.reserve(static_cast<std::size_t>(live_count));

        for (std::size_t i = 0; i < all_atoms.size(); ++i) {
          if (live[i] == 0) {
            ++result.retired_atoms;
            continue;
          }
          const std::size_t next = next_dsu.add();
          old_to_new[i] = next;
          next_index_by_id.emplace(all_atoms[i].id, next);
          next_atoms.push_back(all_atoms[i]);
          next_seen.push_back(seen_band_atom_by_index[i]);
          next_represented.add_head();
        }

        std::vector<std::size_t> first_live_by_root(
            dsu.size(), std::numeric_limits<std::size_t>::max());
        std::vector<std::size_t> live_roots;
        live_roots.reserve(static_cast<std::size_t>(live_count));
        for (std::size_t i = 0; i < all_atoms.size(); ++i) {
          if (live[i] == 0) {
            continue;
          }
          const std::size_t old_root = dsu.find(i);
          const std::size_t next = old_to_new[i];
          std::size_t& first_next = first_live_by_root[old_root];
          if (first_next == std::numeric_limits<std::size_t>::max()) {
            first_next = next;
            live_roots.push_back(old_root);
          } else {
            next_dsu.unite(first_next, next);
          }
        }
        for (const std::size_t old_root : live_roots) {
          const std::size_t first_next = first_live_by_root[old_root];
          next_atoms[first_next].reach |= root_reach[old_root];
          for_each_unique_root_incoming(old_root, [&](std::size_t component) {
            next_represented.add_assuming_absent(first_next, component);
            incoming_components[component].reach |= root_reach[old_root];
            incoming_components[component].representative = first_next;
          });
        }

        all_atoms = std::move(next_atoms);
        seen_band_atom_by_index = std::move(next_seen);
        represented_incoming_components = std::move(next_represented);
        index_by_id = std::move(next_index_by_id);
        dsu = std::move(next_dsu);
        resident_edges_since_compaction = 0;
        observe_atom_residency();
        result.split_telemetry.retirement_shadow_checks_ms +=
            static_reach_elapsed_ms(retirement_begin);
      };

  std::optional<StaticReachSeparator> canonical_incoming;
  const StaticReachSeparator* incoming_state = nullptr;
  const auto incoming_validation_begin = StaticReachClock::now();
  if (incoming_public != nullptr) {
    std::string validation;
    incoming_state = validated_canonical_separator_view(
        *incoming_public, canonical_incoming, validation);
    if (!validation.empty()) {
      result.split_telemetry.incoming_validation_view_ms +=
          static_reach_elapsed_ms(incoming_validation_begin);
      return reject_stream(RejectReason::kMalformed,
                           "incoming static reach separator " + validation);
    }
    if (incoming_state == incoming_public) {
      result.incoming_canonical_borrowed = 1;
    } else {
      result.incoming_canonical_copied = 1;
    }
    incoming_components.reserve(incoming_state->component_partition.size());
    for (std::size_t c = 0; c < incoming_state->component_partition.size();
         ++c) {
      incoming_components.push_back(IncomingComponentState{
          .reach = incoming_state->reach_per_component[c],
          .representative = std::nullopt,
      });
      if ((incoming_state->reach_per_component[c] & kStaticReachBoth) ==
          kStaticReachBoth) {
        spanning_latched = true;
      }
    }
    incoming_view.emplace(*incoming_state);
    result.incoming_separator_records =
        static_cast<std::uint64_t>(incoming_view->record_count());
  } else if (incoming_compact != nullptr) {
    const std::string validation =
        validate_static_reach_compact_separator(*incoming_compact);
    if (!validation.empty()) {
      result.split_telemetry.incoming_validation_view_ms +=
          static_reach_elapsed_ms(incoming_validation_begin);
      return reject_stream(RejectReason::kMalformed,
                           "incoming compact static reach separator " +
                               validation);
    }
    incoming_components.reserve(incoming_compact->reach_per_component.size());
    for (std::size_t c = 0; c < incoming_compact->reach_per_component.size();
         ++c) {
      incoming_components.push_back(IncomingComponentState{
          .reach = incoming_compact->reach_per_component[c],
          .representative = std::nullopt,
      });
      if ((incoming_compact->reach_per_component[c] & kStaticReachBoth) ==
          kStaticReachBoth) {
        spanning_latched = true;
      }
    }
    incoming_view.emplace(*incoming_compact);
    result.incoming_canonical_borrowed = 1;
    result.incoming_separator_records =
        static_cast<std::uint64_t>(incoming_view->record_count());
  }
  result.split_telemetry.incoming_validation_view_ms +=
      static_reach_elapsed_ms(incoming_validation_begin);

  const RowPortTable empty_row_o_ports;
  RowPortTable previous_row_o_ports;
  RowPortTable current_row_o_ports;
  std::optional<std::int32_t> active_row;
  std::optional<std::int32_t> previous_i_in_row;
  std::vector<PortRef> previous_right_ports;
  std::size_t rows_since_compaction = 0;
  const std::size_t compaction_interval_rows =
      std::max<std::size_t>(options.frontier_compaction_interval_rows, 1);

  auto finish_row = [&](bool keep_o_for_next_row, bool final_compaction) {
    ++rows_since_compaction;
    const bool compact_now =
        !keep_o_for_next_row ||
        rows_since_compaction >= compaction_interval_rows;
    if (compact_now) {
      compact_frontier(keep_o_for_next_row
                           ? current_row_o_ports
                           : empty_row_o_ports,
                       active_row.value_or(std::numeric_limits<std::int32_t>::max()),
                       final_compaction);
      rows_since_compaction = 0;
    }
    if (keep_o_for_next_row) {
      previous_row_o_ports = std::move(current_row_o_ports);
    } else {
      previous_row_o_ports.clear();
    }
    current_row_o_ports.clear();
    previous_i_in_row.reset();
    previous_right_ports.clear();
  };

  for (std::size_t p = 0; p < ordered_count; ++p) {
    const std::size_t t = ordered_index(p);
    const campaign::TileCoord& coord = input.coords[t];
    const campaign::TileOp& op = input.tileops[t];
    const CoordKey key{coord.i, coord.j};
    if (active_row.has_value() && coord.j != *active_row) {
      finish_row(coord.j == *active_row + 1, false);
      active_row = coord.j;
    } else if (!active_row.has_value()) {
      active_row = coord.j;
    }

    const auto decode_begin = StaticReachClock::now();
    const TileOpPortDecodedTile decoded =
        decode_tileop_ports(coord, op, policy_seeds_inner(input.seed_policy));
    result.split_telemetry.tileop_decode_index_ms +=
        static_reach_elapsed_ms(decode_begin);
    if (!decoded.accepted()) {
      return reject_stream(RejectReason::kMalformed, decoded.diagnostic);
    }
    if (decoded.overflow) {
      ++result.overflow_tiles;
      return reject_stream(RejectReason::kOverflow, "band marked overflow");
    }
    if (decoded.empty) {
      ++result.empty_tiles;
      continue;
    }

    const auto atom_begin = StaticReachClock::now();
    const std::vector<IncomingSeparatorRecord>* incoming_port_row = nullptr;
    if (incoming_view.has_value()) {
      incoming_port_row = incoming_view->port_row_records(coord.j);
      if (incoming_port_row != nullptr) {
        result.max_active_incoming_row_records =
            std::max<std::uint64_t>(
                result.max_active_incoming_row_records,
                static_cast<std::uint64_t>(incoming_port_row->size()));
      }
    }
    std::array<std::uint8_t, 256> reach_by_label{};
    for (const TileOpDecodedPort& port : decoded.ports) {
      std::uint8_t reach = 0;
      if (port.certified_source) {
        reach |= kStaticReachInner;
      }
      if (policy_seeds_outer(input.seed_policy) && port.certified_sink) {
        reach |= kStaticReachOuter;
      }
      reach_by_label[port.local_label] |= reach;
    }

    for (const TileOpDecodedPort& port : decoded.ports) {
      const std::uint8_t reach = reach_by_label[port.local_label];
      if ((reach & kStaticReachInner) != 0) {
        ++result.inner_seed_ports;
      }
      if ((reach & kStaticReachOuter) != 0) {
        ++result.outer_seed_ports;
      }
      const std::optional<std::size_t> added = add_atom(
          StaticReachBandAtom{
              .id = port.id,
              .norm_sq = port.support_norm_sq,
              .reach = reach,
              .allow_outer_overshoot_carry = true,
          },
          false, incoming_port_row, true);
      if (!added.has_value()) {
        result.split_telemetry.atom_insertion_index_ms +=
            static_reach_elapsed_ms(atom_begin);
        return result;
      }
      ++result.port_atoms;
    }
    result.split_telemetry.atom_insertion_index_ms +=
        static_reach_elapsed_ms(atom_begin);

    const auto union_begin = StaticReachClock::now();
    for (const auto& edge : decoded.internal_edges) {
      if (!union_atoms(edge.first, edge.second, true)) {
        result.split_telemetry.union_operations_ms +=
            static_reach_elapsed_ms(union_begin);
        return result;
      }
    }

    const std::vector<PortRef> inner_ports =
        ports_for_decoded_face(decoded, campaign::Face::I);
    const auto below = previous_row_o_ports.find(coord.i);
    if (below != previous_row_o_ports.end()) {
      if (below->second.size() != inner_ports.size()) {
        result.split_telemetry.union_operations_ms +=
            static_reach_elapsed_ms(union_begin);
        return reject_stream(RejectReason::kMalformed,
                             "I/O TileOp port count mismatch");
      }
      for (std::size_t i = 0; i < below->second.size(); ++i) {
        if (!union_atoms(below->second[i].id, inner_ports[i].id, false)) {
          result.split_telemetry.union_operations_ms +=
              static_reach_elapsed_ms(union_begin);
          return result;
        }
      }
    }

    const std::vector<PortRef> left_ports =
        ports_for_decoded_face(decoded, campaign::Face::L);
    if (previous_i_in_row.has_value() && coord.i == *previous_i_in_row + 1) {
      if (previous_right_ports.size() != left_ports.size()) {
        result.split_telemetry.union_operations_ms +=
            static_reach_elapsed_ms(union_begin);
        return reject_stream(RejectReason::kMalformed,
                             "L/R TileOp port count mismatch");
      }
      for (std::size_t i = 0; i < previous_right_ports.size(); ++i) {
        if (!union_atoms(previous_right_ports[i].id, left_ports[i].id, false)) {
          result.split_telemetry.union_operations_ms +=
              static_reach_elapsed_ms(union_begin);
          return result;
        }
      }
    }
    result.split_telemetry.union_operations_ms +=
        static_reach_elapsed_ms(union_begin);
    previous_i_in_row = coord.i;
    previous_right_ports = ports_for_decoded_face(decoded, campaign::Face::R);
    current_row_o_ports[coord.i] =
        ports_for_decoded_face(decoded, campaign::Face::O);

    if (all_atoms.size() > options.max_atoms) {
      return reject_stream(RejectReason::kOverflow,
                           "atom count exceeds reach cap");
    }
  }
  if (active_row.has_value()) {
    finish_row(false, true);
  } else {
    compact_frontier({}, std::numeric_limits<std::int32_t>::max(), true);
  }

  if (incoming_view.has_value()) {
    const bool completed_final_carry =
        incoming_view->for_each_final_carry_candidate(
        input.outer_radius, carry_width,
        [&](const IncomingSeparatorRecord& record) {
          const std::optional<std::size_t> added = add_atom(
              StaticReachBandAtom{
                  .id = record.id,
                  .norm_sq = record.norm_sq,
                  .reach = 0,
                  .allow_outer_overshoot_carry =
                      decode_port_atom_id(record.id).has_value(),
              },
              true, nullptr, false);
          if (!added.has_value()) {
            return false;
          }
          return true;
        });
    if (!completed_final_carry || !result.accepted()) {
      return result;
    }
  }
  if (all_atoms.size() > options.max_atoms) {
    return reject_stream(RejectReason::kOverflow,
                         "atom count exceeds reach cap");
  }

  const auto compact_output_begin = StaticReachClock::now();
  std::vector<std::uint8_t> root_reach(dsu.size(), 0);
  for (std::size_t i = 0; i < all_atoms.size(); ++i) {
    const std::size_t root = dsu.find(i);
    root_reach[root] |= all_atoms[i].reach;
    represented_incoming_components.for_each(
        i, [&](std::size_t component) {
          root_reach[root] |= incoming_components[component].reach;
        });
  }

  std::map<std::size_t, std::vector<AtomId>> carry_by_root;
  std::unordered_map<AtomId, std::uint64_t> norm_by_id;
  norm_by_id.reserve(all_atoms.size());
  bool spanning = spanning_latched;
  for (std::size_t i = 0; i < all_atoms.size(); ++i) {
    norm_by_id.emplace(all_atoms[i].id, all_atoms[i].norm_sq);
    const std::size_t root = dsu.find(i);
    if ((root_reach[root] & kStaticReachBoth) == kStaticReachBoth) {
      spanning = true;
    }
    if (in_final_carry_window(
            all_atoms[i].norm_sq, input.outer_radius, carry_width,
            all_atoms[i].allow_outer_overshoot_carry)) {
      carry_by_root[root].push_back(all_atoms[i].id);
    }
  }

  result.process.carry_width = carry_width;
  result.process.spanning = spanning;
  std::vector<std::pair<std::vector<AtomId>, std::uint8_t>> components;
  components.reserve(carry_by_root.size());
  for (auto& [root, ids] : carry_by_root) {
    sort_unique_atom_ids(ids);
    if (ids.empty()) {
      continue;
    }
    components.push_back({std::move(ids), root_reach[root]});
  }
  std::sort(components.begin(), components.end(),
            [](const auto& lhs, const auto& rhs) {
              return std::lexicographical_compare(
                  lhs.first.begin(), lhs.first.end(), rhs.first.begin(),
                  rhs.first.end());
            });

  result.compact_outgoing.component_offsets.reserve(components.size() + 1);
  result.compact_outgoing.reach_per_component.reserve(components.size());
  result.compact_outgoing.component_offsets.push_back(0);
  for (const auto& [ids, reach] : components) {
    result.compact_outgoing.reach_per_component.push_back(reach);
    for (const AtomId id : ids) {
      result.compact_outgoing.component_carry_atoms.push_back(
          {id, norm_by_id.at(id)});
    }
    result.compact_outgoing.component_offsets.push_back(
        static_cast<std::uint64_t>(
            result.compact_outgoing.component_carry_atoms.size()));
  }

  if (materialize_public_outgoing) {
    result.process.outgoing =
        materialize_static_reach_compact_separator(result.compact_outgoing);
  }
  result.split_telemetry.compact_output_construction_ms +=
      static_reach_elapsed_ms(compact_output_begin);
  if (result.compact_outgoing.component_carry_atoms.size() >
          options.max_carry_atoms ||
      result.compact_outgoing.reach_per_component.size() >
          options.max_components) {
    return reject_stream(RejectReason::kOverflow,
                         "separator state exceeds reach caps");
  }
  return result;
}

TileOpStaticReachStreamingResult
process_tileop_static_reach_microband_streaming(
    const TileOpStaticReachInput& input,
    const std::optional<StaticReachSeparator>& incoming,
    const StaticReachProcessOptions& options) {
  return process_tileop_static_reach_microband_streaming_core(
      input, incoming ? &*incoming : nullptr, nullptr,
      true, options);
}

TileOpStaticReachStreamingResult
process_tileop_static_reach_microband_streaming_compact(
    const TileOpStaticReachInput& input,
    const std::optional<StaticReachCompactSeparator>& incoming,
    const StaticReachProcessOptions& options) {
  return process_tileop_static_reach_microband_streaming_core(
      input, nullptr, incoming ? &*incoming : nullptr,
      false, options);
}

StaticReachProcessResult process_static_reach_band(
    const StaticReachBandInput& band,
    const std::optional<StaticReachSeparator>& incoming,
    const StaticReachProcessOptions& options) {
  const std::uint64_t carry_width = ceil_sqrt(band.k_sq);

  if (band.force_overflow) {
    return reject(RejectReason::kOverflow, "band marked overflow",
                  carry_width);
  }
  if (band.outer_radius > 0 &&
      band.outer_radius >
          std::numeric_limits<std::uint64_t>::max() / band.outer_radius) {
    return reject(RejectReason::kMalformed, "outer radius square overflows",
                  carry_width);
  }

  std::vector<StaticReachBandAtom> all_atoms = band.atoms;
  std::unordered_map<AtomId, std::size_t> index_by_id;
  index_by_id.reserve(all_atoms.size() + (incoming ? incoming->carry_atoms.size()
                                                   : 0));

  for (std::size_t i = 0; i < all_atoms.size(); ++i) {
    if ((all_atoms[i].reach & ~kStaticReachBoth) != 0) {
      return reject(RejectReason::kMalformed, "invalid band atom reach bits",
                    carry_width);
    }
    all_atoms[i].reach = apply_seed_policy(all_atoms[i].reach,
                                           band.seed_policy);
    if (!stable_atom_id(all_atoms[i].id)) {
      return reject(RejectReason::kMalformed, "band atom has unstable id",
                    carry_width);
    }
    const std::optional<CoordinateAtom> coordinate =
        decode_coordinate_atom_id(all_atoms[i].id);
    if (coordinate.has_value() && coordinate->norm_sq != all_atoms[i].norm_sq) {
      return reject(RejectReason::kMalformed,
                    "band atom norm does not match coordinate atom",
                    carry_width);
    }
    if (!index_by_id.emplace(all_atoms[i].id, i).second) {
      return reject(RejectReason::kMalformed, "duplicate band atom id",
                    carry_width);
    }
  }

  std::optional<StaticReachSeparator> canonical_incoming;
  const StaticReachSeparator* incoming_state = nullptr;
  if (incoming) {
    std::string validation;
    incoming_state = validated_canonical_separator_view(
        *incoming, canonical_incoming, validation);
    if (!validation.empty()) {
      return reject(RejectReason::kMalformed,
                    "incoming static reach separator " + validation,
                    carry_width);
    }
    for (const CarryAtom& atom : incoming_state->carry_atoms) {
      const auto existing = index_by_id.find(atom.id);
      if (existing == index_by_id.end()) {
        const std::size_t idx = all_atoms.size();
        all_atoms.push_back(StaticReachBandAtom{
            .id = atom.id,
            .norm_sq = atom.norm_sq,
            .reach = 0,
            .allow_outer_overshoot_carry =
                decode_port_atom_id(atom.id).has_value(),
        });
        index_by_id.emplace(atom.id, idx);
      } else if (all_atoms[existing->second].norm_sq != atom.norm_sq) {
        return reject(RejectReason::kMalformed,
                      "incoming carry atom norm does not match band atom",
                      carry_width);
      }
    }
  }

  if (all_atoms.size() > options.max_atoms) {
    return reject(RejectReason::kOverflow, "atom count exceeds reach cap",
                  carry_width);
  }

  Dsu dsu(all_atoms.size());
  if (incoming_state != nullptr) {
    for (const auto& component : incoming_state->component_partition) {
      const AtomId first_id = component.front();
      const auto first = index_by_id.find(first_id);
      assert(first != index_by_id.end());
      for (std::size_t i = 1; i < component.size(); ++i) {
        const auto it = index_by_id.find(component[i]);
        assert(it != index_by_id.end());
        dsu.unite(first->second, it->second);
      }
    }
  }

  for (const auto& [a, b] : band.edges) {
    const auto ia = index_by_id.find(a);
    const auto ib = index_by_id.find(b);
    if (ia == index_by_id.end() || ib == index_by_id.end()) {
      return reject(RejectReason::kMalformed, "edge references missing atom",
                    carry_width);
    }
    dsu.unite(ia->second, ib->second);
  }

  std::vector<std::uint8_t> root_reach(all_atoms.size(), 0);
  for (std::size_t i = 0; i < all_atoms.size(); ++i) {
    root_reach[dsu.find(i)] |= all_atoms[i].reach;
  }
  if (incoming_state != nullptr) {
    for (std::size_t c = 0; c < incoming_state->component_partition.size();
         ++c) {
      const AtomId id = incoming_state->component_partition[c].front();
      const auto it = index_by_id.find(id);
      assert(it != index_by_id.end());
      root_reach[dsu.find(it->second)] |=
          incoming_state->reach_per_component[c];
    }
  }

  std::map<std::size_t, std::vector<AtomId>> carry_by_root;
  std::unordered_map<AtomId, std::uint64_t> norm_by_id;
  norm_by_id.reserve(all_atoms.size());
  bool spanning = false;
  for (std::size_t i = 0; i < all_atoms.size(); ++i) {
    norm_by_id.emplace(all_atoms[i].id, all_atoms[i].norm_sq);
    const std::size_t root = dsu.find(i);
    if ((root_reach[root] & kStaticReachBoth) == kStaticReachBoth) {
      spanning = true;
    }
    if (in_final_carry_window(
            all_atoms[i].norm_sq, band.outer_radius, carry_width,
            all_atoms[i].allow_outer_overshoot_carry)) {
      carry_by_root[root].push_back(all_atoms[i].id);
    }
  }

  StaticReachProcessResult result;
  result.carry_width = carry_width;
  result.spanning = spanning;
  result.outgoing.component_partition.reserve(carry_by_root.size());
  result.outgoing.reach_per_component.reserve(carry_by_root.size());
  for (auto& [root, ids] : carry_by_root) {
    sort_unique_atom_ids(ids);
    if (ids.empty()) {
      continue;
    }
    result.outgoing.component_partition.push_back(ids);
    result.outgoing.reach_per_component.push_back(root_reach[root]);
    for (const AtomId id : ids) {
      result.outgoing.carry_atoms.push_back({id, norm_by_id.at(id)});
    }
  }
  result.outgoing = canonicalize_static_reach_separator(result.outgoing);
  if (result.outgoing.carry_atoms.size() > options.max_carry_atoms ||
      result.outgoing.component_partition.size() > options.max_components) {
    return reject(RejectReason::kOverflow,
                  "separator state exceeds reach caps", carry_width);
  }
  return result;
}

StaticReachProcessResult process_static_reach_bands(
    const std::vector<StaticReachBandInput>& bands,
    const std::optional<StaticReachSeparator>& incoming,
    const StaticReachProcessOptions& options) {
  std::optional<StaticReachSeparator> state = incoming;
  StaticReachProcessResult last;
  bool spanning = false;
  for (std::size_t i = 0; i < bands.size(); ++i) {
    StaticReachBandInput band = bands[i];
    band.seed_policy = stitched_seed_policy(i, bands.size(),
                                            incoming.has_value());
    last = process_static_reach_band(band, state, options);
    if (!last.accepted()) {
      return last;
    }
    spanning = spanning || last.spanning;
    last.spanning = spanning;
    if (spanning) {
      return last;
    }
    if (i + 1 < bands.size()) {
      state = std::move(last.outgoing);
    }
  }
  return last;
}

}  // namespace lb_source
