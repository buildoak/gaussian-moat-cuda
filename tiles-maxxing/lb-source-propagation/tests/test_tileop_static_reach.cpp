#include "lb_source/tileop_static_reach.h"

#include <algorithm>
#include <cstdint>
#include <cstdlib>
#include <iostream>
#include <optional>
#include <string>
#include <vector>

#include "campaign/constants.h"
#include "campaign/grid.h"
#include "campaign/tileop.h"

namespace {

int g_failures = 0;

#define CHECK_TRUE(expr)                                                    \
  do {                                                                      \
    if (!(expr)) {                                                          \
      std::cerr << __FILE__ << ":" << __LINE__ << " check failed: " #expr  \
                << "\n";                                                   \
      ++g_failures;                                                         \
      return;                                                               \
    }                                                                       \
  } while (false)

#define CHECK_EQ(a, b)                                                       \
  do {                                                                       \
    const auto& actual_value = (a);                                           \
    const auto& expected_value = (b);                                         \
    if (!(actual_value == expected_value)) {                                  \
      std::cerr << __FILE__ << ":" << __LINE__ << " check failed: " #a       \
                << " == " #b << "\n";                                       \
      ++g_failures;                                                          \
      return;                                                                \
    }                                                                        \
  } while (false)

campaign::TileCoord coord(std::int32_t i, std::int32_t j) {
  return campaign::TileCoord{
      .i = i,
      .j = j,
      .a_lo = static_cast<std::int64_t>(campaign::S) * i,
      .b_lo = static_cast<std::int64_t>(campaign::S) * j,
  };
}

void add_port(campaign::TileOp& op, campaign::Face face,
              std::uint8_t label) {
  const int f = static_cast<int>(face);
  const int offset = campaign::face_offset(op, face) + op.n[f];
  op.face_groups[offset] = label;
  ++op.n[f];
}

lb_source::AtomId coordinate_id(std::int64_t a, std::int64_t b) {
  const std::optional<lb_source::AtomId> id =
      lb_source::coordinate_atom_id(a, b);
  if (!id.has_value()) {
    std::cerr << "test coordinate atom id overflow\n";
    std::exit(EXIT_FAILURE);
  }
  return *id;
}

bool separator_has_reach(const lb_source::StaticReachSeparator& state,
                         std::vector<lb_source::AtomId> atoms,
                         std::uint8_t reach) {
  std::sort(atoms.begin(), atoms.end());
  for (std::size_t c = 0; c < state.component_partition.size(); ++c) {
    if (state.component_partition[c] == atoms &&
        state.reach_per_component[c] == reach) {
      return true;
    }
  }
  return false;
}

lb_source::AtomId port_id(std::int32_t i, std::int32_t j,
                          campaign::Face face, std::uint8_t ordinal) {
  const std::optional<lb_source::AtomId> id =
      lb_source::port_atom_id(i, j, static_cast<std::uint64_t>(face),
                              ordinal);
  if (!id.has_value()) {
    std::cerr << "test port id overflow\n";
    std::exit(EXIT_FAILURE);
  }
  return *id;
}

std::vector<lb_source::AtomId> synthetic_port_atoms(std::size_t count) {
  std::vector<lb_source::AtomId> atoms;
  atoms.reserve(count);
  for (std::size_t i = 0; i < count; ++i) {
    atoms.push_back(port_id(static_cast<std::int32_t>(i), 0,
                            campaign::Face::O, 0));
  }
  return atoms;
}

lb_source::StaticReachBandInput make_chain_band(
    const std::vector<lb_source::AtomId>& atoms,
    std::size_t begin,
    std::size_t end,
    std::uint64_t outer_radius,
    std::uint64_t carry_norm_sq) {
  lb_source::StaticReachBandInput band;
  band.k_sq = 36;
  band.outer_radius = outer_radius;
  for (std::size_t i = begin; i < end; ++i) {
    std::uint8_t reach = 0;
    if (i == 0) {
      reach |= lb_source::kStaticReachInner;
    }
    if (i + 1 == atoms.size()) {
      reach |= lb_source::kStaticReachOuter;
    }
    band.atoms.push_back(lb_source::StaticReachBandAtom{
        .id = atoms[i],
        .norm_sq = carry_norm_sq,
        .reach = reach,
        .allow_outer_overshoot_carry = true,
    });
  }
  const std::size_t edge_begin = begin == 0 ? 1 : begin;
  for (std::size_t i = edge_begin; i < end; ++i) {
    band.edges.push_back({atoms[i - 1], atoms[i]});
  }
  return band;
}

void check_stitched_chain_matches_big_band(
    const std::vector<std::size_t>& cuts) {
  CHECK_TRUE(cuts.size() >= 2);
  const std::size_t total_atoms = cuts.back();
  const std::uint64_t final_outer =
      1000 + static_cast<std::uint64_t>(cuts.size());
  const std::uint64_t carry_norm_sq = final_outer * final_outer;
  const std::vector<lb_source::AtomId> atoms =
      synthetic_port_atoms(total_atoms);

  std::vector<lb_source::StaticReachBandInput> bands;
  bands.reserve(cuts.size() - 1);
  for (std::size_t b = 0; b + 1 < cuts.size(); ++b) {
    bands.push_back(make_chain_band(
        atoms, cuts[b], cuts[b + 1],
        1000 + static_cast<std::uint64_t>(b + 1), carry_norm_sq));
  }
  const lb_source::StaticReachBandInput big =
      make_chain_band(atoms, 0, total_atoms, final_outer, carry_norm_sq);

  const lb_source::StaticReachProcessResult stitched =
      lb_source::process_static_reach_bands(bands);
  const lb_source::StaticReachProcessResult one_big =
      lb_source::process_static_reach_band(big);
  CHECK_TRUE(stitched.accepted());
  CHECK_TRUE(one_big.accepted());
  CHECK_EQ(stitched.spanning, one_big.spanning);
  CHECK_EQ(stitched.outgoing, one_big.outgoing);
}

void test_stitched_static_reach_equals_one_big_band() {
  const lb_source::AtomId a = coordinate_id(3, 4);
  const lb_source::AtomId b = coordinate_id(6, 8);
  const lb_source::AtomId c = coordinate_id(5, 12);
  const lb_source::AtomId d = coordinate_id(9, 12);
  const std::vector<lb_source::StaticReachBandInput> bands = {
      {.k_sq = 36,
       .outer_radius = 10,
       .atoms = {{a, 25, lb_source::kStaticReachInner, false},
                 {b, 100, 0, false}},
       .edges = {{a, b}}},
      {.k_sq = 36,
       .outer_radius = 15,
       .atoms = {{c, 169, 0, false},
                 {d, 225, lb_source::kStaticReachOuter, false}},
       .edges = {{b, c}, {c, d}}},
  };
  const lb_source::StaticReachBandInput big{
      .k_sq = 36,
      .outer_radius = 15,
      .atoms = {{a, 25, lb_source::kStaticReachInner, false},
                {b, 100, 0, false},
                {c, 169, 0, false},
                {d, 225, lb_source::kStaticReachOuter, false}},
      .edges = {{a, b}, {b, c}, {c, d}},
  };

  const lb_source::StaticReachProcessResult stitched =
      lb_source::process_static_reach_bands(bands);
  const lb_source::StaticReachProcessResult one_big =
      lb_source::process_static_reach_band(big);
  CHECK_TRUE(stitched.accepted());
  CHECK_TRUE(one_big.accepted());
  CHECK_EQ(stitched.spanning, one_big.spanning);
  CHECK_TRUE(stitched.spanning);
}

void test_many_stitched_static_reach_equals_one_big_band() {
  for (const std::size_t band_count : {5U, 10U, 20U}) {
    std::vector<std::size_t> cuts;
    cuts.reserve(band_count + 1);
    for (std::size_t i = 0; i <= band_count; ++i) {
      cuts.push_back(i);
    }
    check_stitched_chain_matches_big_band(cuts);
  }
}

void test_random_stitched_static_reach_partitions_equal_one_big_band() {
  constexpr std::size_t kTotalAtoms = 50;
  for (std::size_t band_count = 2; band_count <= 25; ++band_count) {
    std::vector<std::size_t> cuts{0};
    for (std::size_t b = 1; b < band_count; ++b) {
      cuts.push_back((b * kTotalAtoms) / band_count);
    }
    cuts.push_back(kTotalAtoms);
    std::sort(cuts.begin(), cuts.end());
    cuts.erase(std::unique(cuts.begin(), cuts.end()), cuts.end());
    CHECK_EQ(cuts.size(), band_count + 1);
    check_stitched_chain_matches_big_band(cuts);
  }
}

void test_neutral_carry_does_not_invent_span() {
  const lb_source::AtomId a = coordinate_id(3, 4);
  const lb_source::AtomId b = coordinate_id(6, 8);
  const lb_source::AtomId c = coordinate_id(0, 10);
  const lb_source::AtomId d = coordinate_id(9, 12);
  const std::vector<lb_source::StaticReachBandInput> bands = {
      {.k_sq = 36,
       .outer_radius = 10,
       .atoms = {{a, 25, lb_source::kStaticReachInner, false},
                 {b, 100, 0, false},
                 {c, 100, 0, false}},
       .edges = {{a, b}}},
      {.k_sq = 36,
       .outer_radius = 15,
       .atoms = {{d, 225, lb_source::kStaticReachOuter, false}},
       .edges = {{c, d}}},
  };
  const lb_source::StaticReachBandInput big{
      .k_sq = 36,
      .outer_radius = 15,
      .atoms = {{a, 25, lb_source::kStaticReachInner, false},
                {b, 100, 0, false},
                {c, 100, 0, false},
                {d, 225, lb_source::kStaticReachOuter, false}},
      .edges = {{a, b}, {c, d}},
  };

  const lb_source::StaticReachProcessResult stitched =
      lb_source::process_static_reach_bands(bands);
  const lb_source::StaticReachProcessResult one_big =
      lb_source::process_static_reach_band(big);
  CHECK_TRUE(stitched.accepted());
  CHECK_TRUE(one_big.accepted());
  CHECK_EQ(stitched.spanning, one_big.spanning);
  CHECK_TRUE(!stitched.spanning);
  CHECK_TRUE(separator_has_reach(stitched.outgoing, {c, d},
                                 lb_source::kStaticReachOuter));
}

void test_neutral_bridge_later_becomes_relevant() {
  const std::vector<lb_source::AtomId> atoms = synthetic_port_atoms(4);
  constexpr std::uint64_t kCarryNormSq = 90000;
  const std::vector<lb_source::StaticReachBandInput> bands = {
      {.k_sq = 36,
       .outer_radius = 100,
       .atoms = {{atoms[0], kCarryNormSq, lb_source::kStaticReachInner, true},
                 {atoms[1], kCarryNormSq, 0, true}},
       .edges = {{atoms[0], atoms[1]}}},
      {.k_sq = 36,
       .outer_radius = 200,
       .atoms = {{atoms[2], kCarryNormSq, 0, true}},
       .edges = {{atoms[1], atoms[2]}}},
      {.k_sq = 36,
       .outer_radius = 300,
       .atoms = {{atoms[3], kCarryNormSq, lb_source::kStaticReachOuter, true}},
       .edges = {{atoms[2], atoms[3]}}},
  };
  const lb_source::StaticReachBandInput big{
      .k_sq = 36,
      .outer_radius = 300,
      .atoms = {{atoms[0], kCarryNormSq, lb_source::kStaticReachInner, true},
                {atoms[1], kCarryNormSq, 0, true},
                {atoms[2], kCarryNormSq, 0, true},
                {atoms[3], kCarryNormSq, lb_source::kStaticReachOuter, true}},
      .edges = {{atoms[0], atoms[1]},
                {atoms[1], atoms[2]},
                {atoms[2], atoms[3]}},
  };

  const lb_source::StaticReachProcessResult stitched =
      lb_source::process_static_reach_bands(bands);
  const lb_source::StaticReachProcessResult one_big =
      lb_source::process_static_reach_band(big);
  CHECK_TRUE(stitched.accepted());
  CHECK_TRUE(one_big.accepted());
  CHECK_TRUE(stitched.spanning);
  CHECK_EQ(stitched.spanning, one_big.spanning);
  CHECK_EQ(stitched.outgoing, one_big.outgoing);
}

void test_three_band_interior_local_span_is_not_global_span() {
  const lb_source::AtomId first = coordinate_id(6, 8);
  const lb_source::AtomId middle = coordinate_id(9, 12);
  const lb_source::AtomId final = coordinate_id(12, 16);
  const std::vector<lb_source::StaticReachBandInput> bands = {
      {.k_sq = 36,
       .outer_radius = 10,
       .atoms = {{first, 100, 0, false}}},
      {.k_sq = 36,
       .outer_radius = 15,
       .atoms = {{middle, 225, lb_source::kStaticReachBoth, false}}},
      {.k_sq = 36,
       .outer_radius = 20,
       .atoms = {{final, 400, 0, false}}},
  };

  const lb_source::StaticReachProcessResult stitched =
      lb_source::process_static_reach_bands(bands);
  CHECK_TRUE(stitched.accepted());
  CHECK_TRUE(!stitched.spanning);
  CHECK_TRUE(separator_has_reach(stitched.outgoing, {final}, 0));
}

void test_tileop_flags_drive_two_bit_reach() {
  campaign::TileOp lower{};
  add_port(lower, campaign::Face::I, 1);
  add_port(lower, campaign::Face::O, 1);
  campaign::bit_set(lower.inner_flags, 1);

  campaign::TileOp upper{};
  add_port(upper, campaign::Face::I, 2);
  add_port(upper, campaign::Face::O, 2);
  campaign::bit_set(upper.outer_flags, 2);

  const lb_source::TileOpStaticReachMicrobandResult microband =
      lb_source::build_tileop_static_reach_microband({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 573,
          .coords = {coord(0, 0), coord(0, 1)},
          .tileops = {lower, upper},
      });
  CHECK_TRUE(microband.accepted());
  CHECK_EQ(microband.port_atoms, static_cast<std::uint64_t>(4));
  CHECK_EQ(microband.internal_edges, static_cast<std::uint64_t>(2));
  CHECK_EQ(microband.seam_edges, static_cast<std::uint64_t>(1));
  CHECK_EQ(microband.inner_seed_ports, static_cast<std::uint64_t>(2));
  CHECK_EQ(microband.outer_seed_ports, static_cast<std::uint64_t>(2));

  const lb_source::StaticReachProcessResult result =
      lb_source::process_static_reach_band(microband.band);
  CHECK_TRUE(result.accepted());
  CHECK_TRUE(result.spanning);

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 573,
          .coords = {coord(0, 0), coord(0, 1)},
          .tileops = {lower, upper},
      });
  CHECK_TRUE(streaming.accepted());
  CHECK_EQ(streaming.port_atoms, microband.port_atoms);
  CHECK_EQ(streaming.inner_seed_ports, microband.inner_seed_ports);
  CHECK_EQ(streaming.outer_seed_ports, microband.outer_seed_ports);
  CHECK_EQ(streaming.process.spanning, result.spanning);
  CHECK_EQ(streaming.process.outgoing, result.outgoing);
}

void test_streaming_frontier_compaction_cadence_preserves_output() {
  campaign::TileOp lower{};
  add_port(lower, campaign::Face::I, 1);
  add_port(lower, campaign::Face::O, 1);
  campaign::bit_set(lower.inner_flags, 1);

  campaign::TileOp middle{};
  add_port(middle, campaign::Face::I, 1);
  add_port(middle, campaign::Face::O, 1);

  campaign::TileOp upper{};
  add_port(upper, campaign::Face::I, 1);
  add_port(upper, campaign::Face::O, 1);
  campaign::bit_set(upper.outer_flags, 1);

  const lb_source::TileOpStaticReachInput input{
      .k_sq = campaign::k_sq_value,
      .outer_radius = 2000,
      .coords = {coord(0, 0), coord(0, 1), coord(0, 2)},
      .tileops = {lower, middle, upper},
  };
  const lb_source::TileOpStaticReachMicrobandResult materialized =
      lb_source::build_tileop_static_reach_microband(input);
  const lb_source::StaticReachProcessResult expected =
      lb_source::process_static_reach_band(materialized.band);

  CHECK_TRUE(materialized.accepted());
  CHECK_TRUE(expected.accepted());
  std::uint64_t eager_compactions = 0;
  std::uint64_t delayed_compactions = 0;
  for (const std::size_t interval : {1U, 2U, 512U, 1024U, 2048U, 4096U}) {
    const lb_source::TileOpStaticReachStreamingResult streaming =
        lb_source::process_tileop_static_reach_microband_streaming(
            input, std::nullopt,
            {.frontier_compaction_interval_rows = interval});
    CHECK_TRUE(streaming.accepted());
    CHECK_EQ(streaming.process.spanning, expected.spanning);
    CHECK_EQ(streaming.process.outgoing, expected.outgoing);
    CHECK_EQ(streaming.retirement_reobserve_violations,
             static_cast<std::uint64_t>(0));
    CHECK_EQ(streaming.retirement_pending_edge_violations,
             static_cast<std::uint64_t>(0));
    if (interval == 1) {
      eager_compactions = streaming.frontier_compactions;
    }
    if (interval == 4096) {
      delayed_compactions = streaming.frontier_compactions;
    }
  }
  CHECK_TRUE(eager_compactions > delayed_compactions);
}

void test_tileop_seed_policy_counts_follow_global_boundary_role() {
  campaign::TileOp op{};
  add_port(op, campaign::Face::I, 1);
  add_port(op, campaign::Face::O, 1);
  campaign::bit_set(op.inner_flags, 1);
  campaign::bit_set(op.outer_flags, 1);

  struct Case {
    lb_source::StaticReachSeedPolicy policy;
    std::uint64_t inner_seed_ports;
    std::uint64_t outer_seed_ports;
    bool spanning;
  };
  const std::vector<Case> cases = {
      {lb_source::StaticReachSeedPolicy::kOneBand, 2, 2, true},
      {lb_source::StaticReachSeedPolicy::kFirstBand, 2, 0, false},
      {lb_source::StaticReachSeedPolicy::kInteriorBand, 0, 0, false},
      {lb_source::StaticReachSeedPolicy::kFinalBand, 0, 2, false},
  };
  for (const Case test_case : cases) {
    const lb_source::TileOpStaticReachMicrobandResult microband =
        lb_source::build_tileop_static_reach_microband({
            .k_sq = campaign::k_sq_value,
            .outer_radius = 362,
            .coords = {coord(0, 0)},
            .tileops = {op},
            .seed_policy = test_case.policy,
        });
    CHECK_TRUE(microband.accepted());
    CHECK_EQ(microband.inner_seed_ports, test_case.inner_seed_ports);
    CHECK_EQ(microband.outer_seed_ports, test_case.outer_seed_ports);

    const lb_source::StaticReachProcessResult result =
        lb_source::process_static_reach_band(microband.band);
    CHECK_TRUE(result.accepted());
    CHECK_EQ(result.spanning, test_case.spanning);
  }
}

void test_static_reach_carry_uses_face_support_norm() {
  campaign::TileOp op{};
  add_port(op, campaign::Face::I, 1);
  add_port(op, campaign::Face::O, 2);

  const lb_source::AtomId inner_id = port_id(0, 0, campaign::Face::I, 0);
  const lb_source::AtomId outer_id = port_id(0, 0, campaign::Face::O, 0);
  const lb_source::TileOpStaticReachInput input{
      .k_sq = campaign::k_sq_value,
      .outer_radius = 300,
      .coords = {coord(0, 0)},
      .tileops = {op},
  };

  const lb_source::TileOpStaticReachMicrobandResult materialized =
      lb_source::build_tileop_static_reach_microband(input);
  CHECK_TRUE(materialized.accepted());
  CHECK_EQ(materialized.port_atoms, static_cast<std::uint64_t>(2));
  CHECK_EQ(materialized.band.atoms[0].id, inner_id);
  CHECK_EQ(materialized.band.atoms[0].norm_sq,
           static_cast<std::uint64_t>(campaign::S * campaign::S));
  CHECK_EQ(materialized.band.atoms[1].id, outer_id);
  CHECK_EQ(materialized.band.atoms[1].norm_sq,
           static_cast<std::uint64_t>(2 * campaign::S * campaign::S));

  const lb_source::StaticReachProcessResult expected =
      lb_source::process_static_reach_band(materialized.band);
  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          input, std::nullopt,
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(expected.accepted());
  CHECK_TRUE(streaming.accepted());
  CHECK_EQ(streaming.process.outgoing, expected.outgoing);
  CHECK_EQ(expected.outgoing.carry_atoms.size(), static_cast<std::size_t>(1));
  CHECK_EQ(expected.outgoing.carry_atoms[0].id, outer_id);
  CHECK_EQ(expected.outgoing.carry_atoms[0].norm_sq,
           static_cast<std::uint64_t>(2 * campaign::S * campaign::S));
}

void test_duplicate_boundary_tile_carries_reach_across_microbands() {
  campaign::TileOp first{};
  add_port(first, campaign::Face::I, 1);
  campaign::bit_set(first.inner_flags, 1);

  campaign::TileOp second{};
  add_port(second, campaign::Face::I, 1);
  campaign::bit_set(second.outer_flags, 1);

  const lb_source::TileOpStaticReachMicrobandResult a =
      lb_source::build_tileop_static_reach_microband({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 260,
          .coords = {coord(0, 0)},
          .tileops = {first},
          .seed_policy = lb_source::StaticReachSeedPolicy::kFirstBand,
      });
  CHECK_TRUE(a.accepted());
  const lb_source::StaticReachProcessResult first_result =
      lb_source::process_static_reach_band(a.band);
  CHECK_TRUE(first_result.accepted());
  CHECK_TRUE(!first_result.spanning);

  const lb_source::TileOpStaticReachMicrobandResult b =
      lb_source::build_tileop_static_reach_microband({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 368,
          .coords = {coord(0, 0)},
          .tileops = {second},
          .seed_policy = lb_source::StaticReachSeedPolicy::kFinalBand,
      });
  CHECK_TRUE(b.accepted());
  const lb_source::StaticReachProcessResult stitched =
      lb_source::process_static_reach_band(b.band, first_result.outgoing);
  CHECK_TRUE(stitched.accepted());
  CHECK_TRUE(stitched.spanning);

  const lb_source::TileOpStaticReachStreamingResult first_streaming =
      lb_source::process_tileop_static_reach_microband_streaming({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 260,
          .coords = {coord(0, 0)},
          .tileops = {first},
          .seed_policy = lb_source::StaticReachSeedPolicy::kFirstBand,
      });
  CHECK_TRUE(first_streaming.accepted());
  CHECK_EQ(first_streaming.process.outgoing, first_result.outgoing);

  const lb_source::TileOpStaticReachStreamingResult stitched_streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value,
           .outer_radius = 368,
           .coords = {coord(0, 0)},
           .tileops = {second},
           .seed_policy = lb_source::StaticReachSeedPolicy::kFinalBand},
          first_streaming.process.outgoing);
  CHECK_TRUE(stitched_streaming.accepted());
  CHECK_TRUE(stitched_streaming.process.spanning);
  CHECK_EQ(stitched_streaming.process.outgoing, stitched.outgoing);
  CHECK_TRUE(stitched_streaming.max_represented_incoming_links > 0);
  CHECK_TRUE(stitched_streaming.max_root_incoming_links > 0);
  CHECK_EQ(stitched_streaming.retirement_reobserve_violations,
           static_cast<std::uint64_t>(0));
  CHECK_EQ(stitched_streaming.retirement_pending_edge_violations,
           static_cast<std::uint64_t>(0));
}

void test_compact_separator_round_trip_materializes_canonical_public_state() {
  const lb_source::AtomId b = port_id(11, 10, campaign::Face::O, 0);
  const lb_source::AtomId a = port_id(10, 10, campaign::Face::O, 0);
  const lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{b, 90000}, {a, 90000}},
      .component_partition = {{b, a}},
      .reach_per_component = {lb_source::kStaticReachInner},
  };
  const lb_source::StaticReachSeparator expected =
      lb_source::canonicalize_static_reach_separator(incoming);

  const lb_source::StaticReachCompactSeparator compact =
      lb_source::compact_static_reach_separator(incoming);
  CHECK_EQ(compact.reach_per_component, expected.reach_per_component);
  CHECK_EQ(compact.component_offsets.size(),
           expected.component_partition.size() + 1);
  CHECK_EQ(compact.component_carry_atoms.size(), expected.carry_atoms.size());

  const lb_source::StaticReachSeparator materialized =
      lb_source::materialize_static_reach_compact_separator(compact);
  CHECK_EQ(materialized, expected);
  CHECK_EQ(lb_source::validate_static_reach_separator(materialized),
           std::string());
}

void test_compact_streaming_incoming_matches_public_stitched_state() {
  campaign::TileOp first{};
  add_port(first, campaign::Face::I, 1);
  campaign::bit_set(first.inner_flags, 1);

  campaign::TileOp second{};
  add_port(second, campaign::Face::I, 1);
  campaign::bit_set(second.outer_flags, 1);

  const lb_source::TileOpStaticReachMicrobandResult a =
      lb_source::build_tileop_static_reach_microband({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 260,
          .coords = {coord(0, 0)},
          .tileops = {first},
          .seed_policy = lb_source::StaticReachSeedPolicy::kFirstBand,
      });
  CHECK_TRUE(a.accepted());
  const lb_source::StaticReachProcessResult first_result =
      lb_source::process_static_reach_band(a.band);
  CHECK_TRUE(first_result.accepted());

  const lb_source::TileOpStaticReachMicrobandResult b =
      lb_source::build_tileop_static_reach_microband({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 368,
          .coords = {coord(0, 0)},
          .tileops = {second},
          .seed_policy = lb_source::StaticReachSeedPolicy::kFinalBand,
      });
  CHECK_TRUE(b.accepted());
  const lb_source::StaticReachProcessResult stitched =
      lb_source::process_static_reach_band(b.band, first_result.outgoing);
  CHECK_TRUE(stitched.accepted());

  const lb_source::TileOpStaticReachStreamingResult first_compact =
      lb_source::process_tileop_static_reach_microband_streaming_compact({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 260,
          .coords = {coord(0, 0)},
          .tileops = {first},
          .seed_policy = lb_source::StaticReachSeedPolicy::kFirstBand,
      });
  CHECK_TRUE(first_compact.accepted());
  CHECK_EQ(first_compact.process.outgoing.carry_atoms.size(),
           static_cast<std::size_t>(0));
  CHECK_EQ(lb_source::materialize_static_reach_compact_separator(
               first_compact.compact_outgoing),
           first_result.outgoing);

  for (const std::size_t interval : {1U, 512U, 2048U, 4096U}) {
    const lb_source::TileOpStaticReachStreamingResult stitched_compact =
        lb_source::process_tileop_static_reach_microband_streaming_compact(
            {.k_sq = campaign::k_sq_value,
             .outer_radius = 368,
             .coords = {coord(0, 0)},
             .tileops = {second},
             .seed_policy = lb_source::StaticReachSeedPolicy::kFinalBand},
            first_compact.compact_outgoing,
            {.frontier_compaction_interval_rows = interval});
    CHECK_TRUE(stitched_compact.accepted());
    CHECK_TRUE(stitched_compact.process.spanning);
    CHECK_EQ(lb_source::materialize_static_reach_compact_separator(
                 stitched_compact.compact_outgoing),
             stitched.outgoing);
    CHECK_TRUE(stitched_compact.max_represented_incoming_links > 0);
    CHECK_TRUE(stitched_compact.max_root_incoming_links > 0);
    CHECK_EQ(stitched_compact.retirement_reobserve_violations,
             static_cast<std::uint64_t>(0));
    CHECK_EQ(stitched_compact.retirement_pending_edge_violations,
             static_cast<std::uint64_t>(0));
  }
}

void test_compact_streaming_final_carry_uses_exact_incoming_predicate() {
  const lb_source::AtomId port_overshoot =
      port_id(10, 10, campaign::Face::O, 0);
  const lb_source::AtomId coord_keep = coordinate_id(294, 0);
  const lb_source::AtomId coord_drop = coordinate_id(300, 0);
  lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{port_overshoot, 90000},
                      {coord_keep, 294ULL * 294ULL},
                      {coord_drop, 300ULL * 300ULL}},
      .component_partition = {{coord_drop},
                              {coord_keep},
                              {port_overshoot}},
      .reach_per_component = {0,
                              lb_source::kStaticReachInner,
                              lb_source::kStaticReachOuter},
  };
  incoming = lb_source::canonicalize_static_reach_separator(incoming);

  lb_source::StaticReachSeparator expected{
      .carry_atoms = {{port_overshoot, 90000},
                      {coord_keep, 294ULL * 294ULL}},
      .component_partition = {{coord_keep}, {port_overshoot}},
      .reach_per_component = {lb_source::kStaticReachInner,
                              lb_source::kStaticReachOuter},
  };
  expected = lb_source::canonicalize_static_reach_separator(expected);

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming_compact(
          {.k_sq = campaign::k_sq_value, .outer_radius = 299},
          lb_source::compact_static_reach_separator(incoming),
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(streaming.accepted());
  CHECK_EQ(lb_source::materialize_static_reach_compact_separator(
               streaming.compact_outgoing),
           expected);
}

void test_compact_streaming_incoming_spanning_latch_without_resident_match() {
  const lb_source::AtomId id = port_id(20, 20, campaign::Face::O, 0);
  const lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{id, 100}},
      .component_partition = {{id}},
      .reach_per_component = {lb_source::kStaticReachBoth},
  };

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming_compact(
          {.k_sq = campaign::k_sq_value, .outer_radius = 300},
          lb_source::compact_static_reach_separator(incoming),
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(streaming.accepted());
  CHECK_TRUE(streaming.process.spanning);
  CHECK_EQ(streaming.compact_outgoing.component_carry_atoms.size(),
           static_cast<std::size_t>(0));
}

void test_compact_streaming_rejects_malformed_incoming_shape() {
  const lb_source::AtomId id = port_id(20, 20, campaign::Face::O, 0);
  const lb_source::StaticReachCompactSeparator malformed{
      .component_carry_atoms = {{id, 100}},
      .component_offsets = {0, 2},
      .reach_per_component = {lb_source::kStaticReachInner},
  };

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming_compact(
          {.k_sq = campaign::k_sq_value, .outer_radius = 300}, malformed);

  CHECK_TRUE(!streaming.accepted());
  CHECK_EQ(streaming.process.reject, lb_source::RejectReason::kMalformed);
  CHECK_EQ(streaming.split_telemetry.atom_insertion_index_ms,
           static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.split_telemetry.compact_output_construction_ms,
           static_cast<std::uint64_t>(0));
}

void test_compact_streaming_rejects_duplicate_incoming_membership() {
  const lb_source::AtomId id = coordinate_id(3, 4);
  const lb_source::StaticReachCompactSeparator malformed{
      .component_carry_atoms = {{id, 25}, {id, 25}},
      .component_offsets = {0, 1, 2},
      .reach_per_component = {lb_source::kStaticReachInner,
                              lb_source::kStaticReachOuter},
  };
  CHECK_EQ(lb_source::validate_static_reach_compact_separator(malformed),
           std::string("compact carry atom appears in multiple components"));

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming_compact(
          {.k_sq = campaign::k_sq_value, .outer_radius = 300}, malformed);

  CHECK_TRUE(!streaming.accepted());
  CHECK_EQ(streaming.process.reject, lb_source::RejectReason::kMalformed);
  CHECK_EQ(streaming.split_telemetry.atom_insertion_index_ms,
           static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.split_telemetry.compact_output_construction_ms,
           static_cast<std::uint64_t>(0));
}

void test_streaming_incoming_pin_lasts_until_future_row_reobserve() {
  campaign::TileOp filler{};
  add_port(filler, campaign::Face::I, 1);

  campaign::TileOp delayed{};
  add_port(delayed, campaign::Face::I, 1);
  campaign::bit_set(delayed.outer_flags, 1);

  const lb_source::AtomId delayed_id = port_id(0, 2, campaign::Face::I, 0);
  const std::uint64_t delayed_norm_sq =
      static_cast<std::uint64_t>(campaign::S * campaign::S) +
      static_cast<std::uint64_t>(2 * campaign::S) *
          static_cast<std::uint64_t>(2 * campaign::S);
  const lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{delayed_id, delayed_norm_sq}},
      .component_partition = {{delayed_id}},
      .reach_per_component = {lb_source::kStaticReachInner},
  };

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value,
           .outer_radius = 2000,
           .coords = {coord(0, 0), coord(0, 2)},
           .tileops = {filler, delayed},
           .seed_policy = lb_source::StaticReachSeedPolicy::kFinalBand},
          incoming,
          {.frontier_compaction_interval_rows = 1});
  CHECK_TRUE(streaming.accepted());
  CHECK_TRUE(streaming.process.spanning);
  CHECK_EQ(streaming.incoming_row_lookup_probes, static_cast<std::uint64_t>(1));
  CHECK_EQ(streaming.incoming_row_lookup_skips, static_cast<std::uint64_t>(1));
  CHECK_EQ(streaming.max_active_incoming_row_records,
           static_cast<std::uint64_t>(1));
  CHECK_EQ(streaming.retirement_reobserve_violations,
           static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.retirement_pending_edge_violations,
           static_cast<std::uint64_t>(0));
}

void test_streaming_lazy_incoming_does_not_reside_untouched_atoms() {
  constexpr std::size_t kIncomingAtoms = 4096;
  lb_source::StaticReachSeparator incoming;
  incoming.carry_atoms.reserve(kIncomingAtoms);
  incoming.component_partition.reserve(kIncomingAtoms);
  incoming.reach_per_component.reserve(kIncomingAtoms);
  for (std::size_t i = 0; i < kIncomingAtoms; ++i) {
    const lb_source::AtomId id =
        port_id(static_cast<std::int32_t>(i),
                1000 + static_cast<std::int32_t>(i % 7),
                campaign::Face::O, 0);
    incoming.carry_atoms.push_back({id, 100});
    incoming.component_partition.push_back({id});
    incoming.reach_per_component.push_back(0);
  }
  incoming = lb_source::canonicalize_static_reach_separator(incoming);

  campaign::TileOp local{};
  add_port(local, campaign::Face::I, 1);
  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value,
           .outer_radius = 300,
           .coords = {coord(0, 0)},
           .tileops = {local}},
          incoming,
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(streaming.accepted());
  CHECK_TRUE(streaming.max_resident_atoms < 100);
  CHECK_TRUE(streaming.max_resident_atoms < kIncomingAtoms / 10);
  CHECK_EQ(streaming.incoming_row_lookup_probes, static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.incoming_row_lookup_skips, static_cast<std::uint64_t>(1));
  CHECK_EQ(streaming.max_active_incoming_row_records,
           static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.process.outgoing.carry_atoms.size(),
           static_cast<std::size_t>(0));
}

void test_streaming_lazy_incoming_emits_untouched_final_carry() {
  const lb_source::AtomId a = port_id(10, 10, campaign::Face::O, 0);
  const lb_source::AtomId b = port_id(11, 10, campaign::Face::O, 0);
  lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{a, 90000}, {b, 90000}},
      .component_partition = {{a, b}},
      .reach_per_component = {lb_source::kStaticReachInner},
  };
  incoming = lb_source::canonicalize_static_reach_separator(incoming);

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value, .outer_radius = 300},
          incoming,
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(streaming.accepted());
  CHECK_TRUE(streaming.max_resident_atoms <= incoming.carry_atoms.size());
  CHECK_EQ(streaming.incoming_canonical_borrowed, static_cast<std::uint64_t>(1));
  CHECK_EQ(streaming.incoming_canonical_copied, static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.incoming_separator_records, static_cast<std::uint64_t>(2));
  CHECK_EQ(streaming.incoming_row_lookup_probes, static_cast<std::uint64_t>(2));
  CHECK_EQ(streaming.incoming_row_lookup_skips, static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.process.outgoing, incoming);
}

void test_streaming_canonicalizes_noncanonical_incoming_once() {
  const lb_source::AtomId a = port_id(10, 10, campaign::Face::O, 0);
  const lb_source::AtomId b = port_id(11, 10, campaign::Face::O, 0);
  const lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{a, 90000}, {b, 90000}},
      .component_partition = {{a, b}},
      .reach_per_component = {lb_source::kStaticReachInner},
  };
  const lb_source::StaticReachSeparator expected =
      lb_source::canonicalize_static_reach_separator(incoming);

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value, .outer_radius = 300},
          incoming,
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(streaming.accepted());
  CHECK_EQ(streaming.incoming_canonical_borrowed, static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.incoming_canonical_copied, static_cast<std::uint64_t>(1));
  CHECK_EQ(streaming.incoming_separator_records, static_cast<std::uint64_t>(2));
  CHECK_EQ(streaming.process.outgoing, expected);
}

void test_streaming_rejects_incoming_port_norm_mismatch() {
  campaign::TileOp local{};
  add_port(local, campaign::Face::I, 1);

  const lb_source::AtomId id = port_id(0, 0, campaign::Face::I, 0);
  const std::uint64_t wrong_norm_sq =
      static_cast<std::uint64_t>(campaign::S * campaign::S) + 1;
  const lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{id, wrong_norm_sq}},
      .component_partition = {{id}},
      .reach_per_component = {lb_source::kStaticReachInner},
  };

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value,
           .outer_radius = 300,
           .coords = {coord(0, 0)},
           .tileops = {local}},
          incoming,
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(!streaming.accepted());
  CHECK_EQ(streaming.process.reject, lb_source::RejectReason::kMalformed);
  CHECK_EQ(streaming.incoming_row_lookup_probes, static_cast<std::uint64_t>(1));
  CHECK_EQ(streaming.incoming_row_lookup_skips, static_cast<std::uint64_t>(0));
}

void test_streaming_final_carry_uses_exact_incoming_predicate() {
  const lb_source::AtomId port_overshoot =
      port_id(10, 10, campaign::Face::O, 0);
  const lb_source::AtomId coord_keep = coordinate_id(294, 0);
  const lb_source::AtomId coord_drop = coordinate_id(300, 0);
  lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{port_overshoot, 90000},
                      {coord_keep, 294ULL * 294ULL},
                      {coord_drop, 300ULL * 300ULL}},
      .component_partition = {{coord_drop},
                              {coord_keep},
                              {port_overshoot}},
      .reach_per_component = {0,
                              lb_source::kStaticReachInner,
                              lb_source::kStaticReachOuter},
  };
  incoming = lb_source::canonicalize_static_reach_separator(incoming);

  lb_source::StaticReachSeparator expected{
      .carry_atoms = {{port_overshoot, 90000},
                      {coord_keep, 294ULL * 294ULL}},
      .component_partition = {{coord_keep}, {port_overshoot}},
      .reach_per_component = {lb_source::kStaticReachInner,
                              lb_source::kStaticReachOuter},
  };
  expected = lb_source::canonicalize_static_reach_separator(expected);

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value, .outer_radius = 299},
          incoming,
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(streaming.accepted());
  CHECK_EQ(streaming.process.outgoing, expected);
}

void test_streaming_incoming_spanning_latch_without_resident_match() {
  const lb_source::AtomId id = port_id(20, 20, campaign::Face::O, 0);
  const lb_source::StaticReachSeparator incoming{
      .carry_atoms = {{id, 100}},
      .component_partition = {{id}},
      .reach_per_component = {lb_source::kStaticReachBoth},
  };

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value, .outer_radius = 300},
          incoming,
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(streaming.accepted());
  CHECK_TRUE(streaming.process.spanning);
  CHECK_EQ(streaming.process.outgoing.carry_atoms.size(),
           static_cast<std::size_t>(0));
}

void test_streaming_frontier_retirement_preserves_pending_face_seam() {
  campaign::TileOp lower{};
  add_port(lower, campaign::Face::I, 1);
  add_port(lower, campaign::Face::O, 1);
  campaign::bit_set(lower.inner_flags, 1);

  campaign::TileOp upper{};
  add_port(upper, campaign::Face::I, 2);
  add_port(upper, campaign::Face::O, 2);
  campaign::bit_set(upper.outer_flags, 2);

  const lb_source::TileOpStaticReachInput input{
      .k_sq = campaign::k_sq_value,
      .outer_radius = 2000,
      .coords = {coord(0, 0), coord(0, 1)},
      .tileops = {lower, upper},
  };
  const lb_source::TileOpStaticReachMicrobandResult materialized =
      lb_source::build_tileop_static_reach_microband(input);
  const lb_source::StaticReachProcessResult expected =
      lb_source::process_static_reach_band(materialized.band);
  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          input, std::nullopt,
          {.frontier_compaction_interval_rows = 1});

  CHECK_TRUE(materialized.accepted());
  CHECK_TRUE(expected.accepted());
  CHECK_TRUE(streaming.accepted());
  CHECK_EQ(streaming.process.spanning, expected.spanning);
  CHECK_EQ(streaming.process.outgoing, expected.outgoing);
  CHECK_TRUE(streaming.frontier_compactions >= 2);
  CHECK_TRUE(streaming.retired_atoms > 0);
  CHECK_TRUE(streaming.max_live_frontier_atoms < streaming.port_atoms);
  CHECK_EQ(streaming.retirement_reobserve_violations,
           static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.retirement_pending_edge_violations,
           static_cast<std::uint64_t>(0));
}

void test_streaming_shadow_retirement_reports_no_late_edges() {
  campaign::TileOp isolated{};
  add_port(isolated, campaign::Face::I, 1);

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming(
          {.k_sq = campaign::k_sq_value,
           .outer_radius = 2000,
           .coords = {coord(0, 0), coord(0, 2)},
           .tileops = {isolated, isolated}},
          std::nullopt,
          {.shadow_frontier_retirement = true,
           .frontier_compaction_interval_rows = 1});
  CHECK_TRUE(streaming.accepted());
  CHECK_TRUE(streaming.frontier_compactions >= 2);
  CHECK_TRUE(streaming.retired_atoms > 0);
  CHECK_EQ(streaming.retirement_reobserve_violations,
           static_cast<std::uint64_t>(0));
  CHECK_EQ(streaming.retirement_pending_edge_violations,
           static_cast<std::uint64_t>(0));
}

void test_streaming_rejects_duplicate_tile_coordinates() {
  campaign::TileOp op{};
  add_port(op, campaign::Face::I, 1);

  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 362,
          .coords = {coord(0, 0), coord(0, 0)},
          .tileops = {op, op},
      });
  CHECK_TRUE(!streaming.accepted());
  CHECK_EQ(streaming.process.reject, lb_source::RejectReason::kMalformed);
}

void test_streaming_rejects_port_count_mismatch() {
  campaign::TileOp lower{};
  add_port(lower, campaign::Face::O, 1);

  campaign::TileOp upper{};
  add_port(upper, campaign::Face::I, 1);
  add_port(upper, campaign::Face::I, 2);

  const lb_source::TileOpStaticReachMicrobandResult materialized =
      lb_source::build_tileop_static_reach_microband({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 573,
          .coords = {coord(0, 0), coord(0, 1)},
          .tileops = {lower, upper},
      });
  const lb_source::TileOpStaticReachStreamingResult streaming =
      lb_source::process_tileop_static_reach_microband_streaming({
          .k_sq = campaign::k_sq_value,
          .outer_radius = 573,
          .coords = {coord(0, 0), coord(0, 1)},
          .tileops = {lower, upper},
      });
  CHECK_TRUE(!materialized.accepted());
  CHECK_TRUE(!streaming.accepted());
  CHECK_EQ(streaming.process.reject, lb_source::RejectReason::kMalformed);
}

void run(const char* name, void (*fn)()) {
  const int before = g_failures;
  fn();
  if (g_failures == before) {
    std::cout << "PASS " << name << "\n";
  }
}

}  // namespace

int main() {
  run("stitched_static_reach_equals_one_big_band",
      test_stitched_static_reach_equals_one_big_band);
  run("many_stitched_static_reach_equals_one_big_band",
      test_many_stitched_static_reach_equals_one_big_band);
  run("random_stitched_static_reach_partitions_equal_one_big_band",
      test_random_stitched_static_reach_partitions_equal_one_big_band);
  run("neutral_carry_does_not_invent_span",
      test_neutral_carry_does_not_invent_span);
  run("neutral_bridge_later_becomes_relevant",
      test_neutral_bridge_later_becomes_relevant);
  run("three_band_interior_local_span_is_not_global_span",
      test_three_band_interior_local_span_is_not_global_span);
  run("tileop_flags_drive_two_bit_reach",
      test_tileop_flags_drive_two_bit_reach);
  run("streaming_frontier_compaction_cadence_preserves_output",
      test_streaming_frontier_compaction_cadence_preserves_output);
  run("tileop_seed_policy_counts_follow_global_boundary_role",
      test_tileop_seed_policy_counts_follow_global_boundary_role);
  run("static_reach_carry_uses_face_support_norm",
      test_static_reach_carry_uses_face_support_norm);
  run("duplicate_boundary_tile_carries_reach_across_microbands",
      test_duplicate_boundary_tile_carries_reach_across_microbands);
  run("compact_separator_round_trip_materializes_canonical_public_state",
      test_compact_separator_round_trip_materializes_canonical_public_state);
  run("compact_streaming_incoming_matches_public_stitched_state",
      test_compact_streaming_incoming_matches_public_stitched_state);
  run("compact_streaming_final_carry_uses_exact_incoming_predicate",
      test_compact_streaming_final_carry_uses_exact_incoming_predicate);
  run("compact_streaming_incoming_spanning_latch_without_resident_match",
      test_compact_streaming_incoming_spanning_latch_without_resident_match);
  run("compact_streaming_rejects_malformed_incoming_shape",
      test_compact_streaming_rejects_malformed_incoming_shape);
  run("compact_streaming_rejects_duplicate_incoming_membership",
      test_compact_streaming_rejects_duplicate_incoming_membership);
  run("streaming_incoming_pin_lasts_until_future_row_reobserve",
      test_streaming_incoming_pin_lasts_until_future_row_reobserve);
  run("streaming_lazy_incoming_does_not_reside_untouched_atoms",
      test_streaming_lazy_incoming_does_not_reside_untouched_atoms);
  run("streaming_lazy_incoming_emits_untouched_final_carry",
      test_streaming_lazy_incoming_emits_untouched_final_carry);
  run("streaming_canonicalizes_noncanonical_incoming_once",
      test_streaming_canonicalizes_noncanonical_incoming_once);
  run("streaming_rejects_incoming_port_norm_mismatch",
      test_streaming_rejects_incoming_port_norm_mismatch);
  run("streaming_final_carry_uses_exact_incoming_predicate",
      test_streaming_final_carry_uses_exact_incoming_predicate);
  run("streaming_incoming_spanning_latch_without_resident_match",
      test_streaming_incoming_spanning_latch_without_resident_match);
  run("streaming_frontier_retirement_preserves_pending_face_seam",
      test_streaming_frontier_retirement_preserves_pending_face_seam);
  run("streaming_shadow_retirement_reports_no_late_edges",
      test_streaming_shadow_retirement_reports_no_late_edges);
  run("streaming_rejects_duplicate_tile_coordinates",
      test_streaming_rejects_duplicate_tile_coordinates);
  run("streaming_rejects_port_count_mismatch",
      test_streaming_rejects_port_count_mismatch);

  if (g_failures != 0) {
    std::cerr << g_failures << " test failure(s)\n";
    return EXIT_FAILURE;
  }
  return EXIT_SUCCESS;
}
