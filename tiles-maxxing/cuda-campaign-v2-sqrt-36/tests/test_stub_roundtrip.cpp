#include <cstdint>
#include <cstring>
#include <exception>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <vector>

#include "campaign/campaign_constants.h"
#include "campaign/constants.h"
#include "campaign/grid.h"
#include "campaign/tileop.h"
#include "cuda_campaign/kernels.cuh"

int main() {
  try {
    // The first excluded radius is an exact tile origin on the y-axis.
    // The tile beginning there contains its bottom endpoint, even though
    // the rest of its proper region is outside the annulus.
    constexpr auto last = cuda_campaign::MAX_SIEVE_RADIUS;
    constexpr auto max_coord = std::numeric_limits<std::int32_t>::max();
    constexpr auto end = [](std::uint64_t r) {
      return (r / campaign::S + 1) * campaign::S + campaign::C;
    };
    static_assert(end(last) <= max_coord && end(last + 1) > max_coord);
    const auto outside = campaign::CampaignConstants::from_radii(
        last - 8192, last + 1, campaign::k_sq_value);
    try {
      cuda_campaign::upload_cuda_constants(outside);
      std::cerr << "expected rejection of a halo beyond INT32_MAX\n";
      return 1;
    } catch (const std::invalid_argument&) {
      // The host must reject this case before writing device constants.
    }

    // A valid annulus can have an invalid K1 mask. Even the separate
    // boundary check is clean at 99..478 with K=32.
    static_assert(cuda_campaign::MIN_SIEVE_RADIUS == 100);
    const auto too_small = campaign::CampaignConstants::from_radii(
        99, 478, campaign::k_sq_value);
    try {
      cuda_campaign::upload_cuda_constants(too_small);
      std::cerr << "expected rejection of the missing prime (57,82)\n";
      return 1;
    } catch (const std::invalid_argument&) {
    }

    const auto constants = campaign::CampaignConstants::from_radii(
        100, 500, static_cast<std::uint32_t>(campaign::k_sq_value));
    cuda_campaign::upload_cuda_constants(constants);
    const auto grid = campaign::Grid::build(
        100, 500, static_cast<std::uint32_t>(campaign::k_sq_value));
    const std::vector<campaign::TileCoord> coords = grid.enumerate_active_tiles();
    if (coords.empty()) {
      std::cerr << "expected at least one active tile\n";
      return 1;
    }

    const campaign::TileOp cpu =
        campaign::process_tile(coords.front(), constants, grid);
    const campaign::TileOp cuda =
        cuda_campaign::run_stub_passthrough(cpu);
    if (std::memcmp(&cpu, &cuda, sizeof(cpu)) != 0) {
      std::cerr << "stub roundtrip changed TileOp bytes\n";
      return 1;
    }

    return 0;
  } catch (const std::exception& e) {
    std::cerr << "test_stub_roundtrip: " << e.what() << "\n";
    return 1;
  }
}
