// A separate four-tile experiment using the same production dispatcher.
// The first pair shares a vertical edge near the reported last prime.
// The second pair shares a horizontal edge near the 48-bit carry.
#include "cuda_campaign/host_driver.h"

#include <iostream>

static_assert(campaign::k_sq_value == 34 && campaign::S == 256);

int main() {
    constexpr campaign::TileCoord tiles[] = {
        {14014, 93839, 14014 * 256, 93839 * 256},
        {14015, 93839, 14015 * 256, 93839 * 256},
        {1024, 65527, 1024 * 256, 65527 * 256},
        {1024, 65528, 1024 * 256, 65528 * 256}
    };
    const auto constants = campaign::CampaignConstants::from_radii(101, 24289458, 34);
    cuda_campaign::DispatchConfig config;
    config.host_chunk_tiles = 4;
    cuda_campaign::TileBatchDispatcher dispatch(constants, config);
    campaign::TileOp report[4]{};
    campaign::Source32Tile supplement[4]{};
    cuda_campaign::DispatchStats stats;
    dispatch.dispatch(tiles, 4, report, &stats, supplement);
    if (stats.tiles != 4 || stats.k1_cand_overflow_count || stats.k4_prime_overflow_count ||
        stats.k4_group_overflow_count || stats.k5_port_overflow_count) return 2;
    for (int k = 0; k < 4; ++k) {
        const auto& c = supplement[k];
        const auto& r = report[k];
        if (c.bad || c.reserved || r.tile_flags) return 3;
        std::cout << "tile " << tiles[k].i << ' ' << tiles[k].j << ' ' << c.owned << ' ' << c.inner << '\n';
        // The 27 unused bytes have no part in either computation.
        std::cout << "wire";
        const auto* bytes = reinterpret_cast<const unsigned char*>(&r);
        for (int j = 0; j < 229; ++j) std::cout << ' ' << unsigned(bytes[j]);
        std::cout << '\n';
        for (int g = 0; g < 128; ++g)
            std::cout << (g+1) << ' ' << c.count[g] << ' ' << c.max_key[g] << '\n';
    }
    return std::cout.good() ? 0 : 4;
}
