// Compare letters.py with the project's C++ reference encoder at side 256.
// The point order follows the CUDA compactor, as in k5_parity_support.cpp.
#include <algorithm>
#include <cstdint>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <vector>

#include "campaign/geo_tests.h"
#include "tileop_internal.h"

namespace c = campaign;

constexpr std::uint64_t composite = 731188657998898037ull;
static_assert(c::S == 256 && c::C == 6 && c::k_sq_value == 40);

void run(std::int64_t x, std::int64_t y) {
  const auto cc = c::CampaignConstants::from_radii(855000001, 855262145, 40, true);
  const c::TileCoord tile{int(x / c::S), int(y / c::S), x - x % c::S, y - y % c::S};
  auto points = c::sieve_tile(tile, cc);
  if (std::uint64_t(x*x + y*y) != composite ||
      std::any_of(points.begin(), points.end(), [](const auto& p) {
        return p.norm_sq == composite;
      })) {
    throw std::logic_error("expected one omitted composite");
  }

  for (bool add : {false, true}) {
    if (add) {
      const auto row = y - tile.b_lo + c::C;
      const auto col = x - tile.a_lo + c::C;
      points.push_back({x, y, composite, std::uint32_t(row * c::SIDE_EXP + col)});
    }
    std::sort(points.begin(), points.end(), [](const auto& p, const auto& q) {
      return p.packed_pos < q.packed_pos;
    });
    std::vector<c::internal::PrimeGeoFlags> flags;
    for (const auto& p : points) {
      const auto n = std::int64_t(p.norm_sq);
      flags.push_back({c::is_inner_prime(n, cc), c::is_outer_prime(n, cc)});
      if (flags.back().inner || flags.back().outer) throw std::logic_error("marked dot");
    }
    const auto packet = c::internal::build_tileop_for_primes_in_input_order(
        points, flags, tile, cc);
    if (packet.tile_flags) throw std::logic_error("unexpected tile status");
    const auto* raw = reinterpret_cast<const unsigned char*>(&packet);
    for (std::size_t i = 0; i < sizeof(packet); ++i) {
      std::cout << std::hex << std::setw(2) << std::setfill('0') << unsigned(raw[i]);
    }
    std::cout << '\n';
  }
}

int main() {
  run(175926686, 836802521);
  run(280907479, 807638314);
}
