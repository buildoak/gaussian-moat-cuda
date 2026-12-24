// Fixed, single-tile observations for the TileOp paper. This tool never
// composes an annulus or supplies a verdict. Verify the persisted JSON with
// scripts/check_tile_capture.py, which does not depend on campaign code.
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <vector>

#include <nlohmann/json.hpp>

#include "cuda_campaign/host_driver.h"
#include "cuda_campaign/kernels.cuh"
#include "support/k5_parity_support.h"

namespace {
using nlohmann::json;
namespace gpu = cuda_campaign;

struct Example {
  const char* name;
  std::uint64_t inner, outer;
  std::int32_t x, y;
};

constexpr Example examples[] = {
    {"T",      73000000, 73008192, 19999744, 70206976},
    {"right",  73000000, 73008192, 20000000, 70206976},
    {"left",   73000000, 73008192, 19999488, 70206976},
    {"bottom", 73000000, 73008192, 19999744, 70206720},
    {"top",    73000000, 73008192, 19999744, 70207232},
    {"axis",    4823055,  4831247,        0,  4823040},
    {"tip",    80000000, 80015790, 56579584, 56579584},
};

template <typename T>
std::vector<T> slice(const std::vector<T>& v, std::size_t count, std::size_t start = 0) {
  if (start > v.size() || count > v.size() - start) {
    throw std::runtime_error("truncated debug download");
  }
  return {v.begin() + start, v.begin() + start + count};
}

std::vector<std::uint8_t> bytes(const campaign::TileOp& op) {
  static_assert(sizeof(op) == 256);
  const auto* p = reinterpret_cast<const std::uint8_t*>(&op);
  return {p, p + sizeof(op)};
}

json capture(const Example& ex) {
  static_assert(gpu::k_sq_value == 36 && gpu::S == 256 && gpu::C == 6);
  static_assert(gpu::OFFSET_X == 0 && gpu::OFFSET_Y == 0);
  const campaign::TileCoord tile{ex.x / gpu::S, ex.y / gpu::S, ex.x, ex.y};
  const auto constants = campaign::CampaignConstants::from_radii(
      ex.inner, ex.outer, gpu::k_sq_value, true);

  // Run the kernels with intermediate downloads, then run the normal
  // production dispatcher separately to check its actual 256-byte output.
  const auto debug = gpu::run_k1_to_k5_debug({tile}, constants);
  const auto& d = debug.k1k4;
  const auto n = d.prime_count.at(0);
  if (d.overflow.at(0) || n > gpu::MAX_PRIMES_GPU ||
      d.candidate_count.at(0) > gpu::MAX_CANDIDATES_GPU ||
      d.max_label.at(0) > gpu::MAX_GROUPS_PER_TILE || debug.tileops.at(0).tile_flags) {
    throw std::runtime_error("unexpected empty or overflowed debug tile");
  }
  gpu::DispatchConfig config;
  config.host_chunk_tiles = 1;
  gpu::DispatchStats stats;
  campaign::TileOp production{};
  gpu::dispatch_tile_batch(&tile, 1, constants, &production, config, &stats);
  if (stats.tiles != 1 || stats.device_name.empty() || production.tile_flags ||
      stats.k1_cand_overflow_count || stats.k4_prime_overflow_count ||
      stats.k4_group_overflow_count || stats.k5_port_overflow_count) {
    throw std::runtime_error("invalid production dispatch");
  }

  json faces = json::array();
  for (int f = 0; f < gpu::NUM_FACES; ++f) {
    const auto count = debug.face_counts.at(f);
    if (count > n || debug.face_rep_counts.at(f) > count) {
      throw std::runtime_error("invalid face counts");
    }
    json reps = json::array();
    for (int j = 0; j < debug.face_rep_counts.at(f); ++j) {
      const auto& r = debug.face_reps.at(f * gpu::FACE_REP_STRIDE + j);
      reps.push_back({r.h, r.p_perp, r.prime_index, r.global_wire_label});
    }
    faces.push_back({
        {"indices", slice(debug.face_indices, count, f * gpu::FACE_INDEX_STRIDE)},
        {"roots", slice(debug.face_roots, count, f * gpu::FACE_ROOT_STRIDE)},
        {"representatives", reps},
    });
  }

  // The ordinary CPU wrapper orders primes by (a,b). The row-major helper
  // feeds the existing CPU encoder in (b,a) order for byte comparison.
  const auto cpu = k5_parity::row_major_cpu_tileop(tile, constants);
  return {
      {"name", ex.name}, {"radii", {ex.inner, ex.outer}}, {"origin", {ex.x, ex.y}},
      {"index", {tile.i, tile.j}}, {"constants_sha256", constants.canonical_hash()},
      {"device", stats.device_name}, {"candidates", d.candidate_count.at(0)},
      {"bitmap", d.bitmap}, {"prime_pos", slice(d.prime_pos, n)},
      {"halo_roots", slice(d.parent, n)}, {"marks", slice(d.prime_geo_bits, n)},
      {"labels_by_root", slice(d.wire_label_by_raw_root, n)},
      {"group_marks", slice(d.group_flags, d.max_label.at(0))}, {"faces", faces},
      {"debug_report", bytes(debug.tileops.at(0))}, {"dispatch_report", bytes(production)},
      {"cpu_report", bytes(cpu)},
  };
}
}  // namespace

int main() {
  try {
    json doc = {
        {"schema", "tileop-k36-capture-v1"}, {"commit", GAUSSIAN_MOAT_GIT_COMMIT},
        {"cuda_arch", GAUSSIAN_MOAT_CUDA_ARCH},
        {"cpu_fj64_sha256", campaign::CampaignConstants::mr_witness_set_sha256()},
        {"capacities", {gpu::MAX_CANDIDATES_GPU, gpu::MAX_PRIMES_GPU,
                        gpu::MAX_GROUPS_PER_TILE, gpu::MAX_PORTS_PER_TILE}},
        {"tiles", json::array()},
    };
    bool match = true;
    for (const auto& ex : examples) {
      std::cerr << "Capturing " << ex.name << '\n';
      auto sample = capture(ex);
      if (sample.at("debug_report") != sample.at("dispatch_report") ||
          sample.at("cpu_report") != sample.at("dispatch_report")) {
        std::cerr << "Report mismatch on " << ex.name << '\n';
        match = false;
      }
      doc.at("tiles").push_back(std::move(sample));
    }
    std::cout << doc.dump() << std::endl;
    return match && std::cout.good() ? 0 : 1;
  } catch (const std::exception& e) {
    std::cerr << "cuda_tile_capture: " << e.what() << '\n';
    return 1;
  }
}
