// Independent expected output for the two nearest-neighbour experiments.
// Include only the CPU verifier. Each block carries the 229 significant
// bytes, then a row for every group, including the unused ones.
#include "../oracle.hpp"

#include <iostream>
#include <utility>

int main() {
    const moat_verify::RowConfig ring{34, 101, 24289458};
    for (const auto& [x, y] : {std::pair{14014, 93839}, {14015, 93839},
                               {1024, 65527}, {1024, 65528}}) {
        const auto c = source32_check::reconstruct({x, y, 256*x, 256*y}, ring);
        std::cout << "tile " << x << ' ' << y << ' ' << c.owned << ' ' << c.inner_marks << '\n';
        std::cout << "wire";
        for (const auto v : c.wire.n) std::cout << ' ' << unsigned(v);
        for (const auto v : c.wire.face_groups) std::cout << ' ' << unsigned(v);
        for (const auto v : c.wire.inner_flags) std::cout << ' ' << unsigned(v);
        for (const auto v : c.wire.outer_flags) std::cout << ' ' << unsigned(v);
        std::cout << ' ' << unsigned(c.wire.tile_flags) << '\n';
        for (int g = 0; g < 128; ++g)
            std::cout << (g+1) << ' ' << c.count[g] << ' ' << c.max_key[g] << '\n';
    }
    return std::cout.good() ? 0 : 4;
}
