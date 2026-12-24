// Independent scan of the three sample classes whose populations can be
// reconstructed without generating any TileOps. Input comes from verify.py.
// An eligible tile preceding the last selected one must already have been
// selected in this class or an earlier class. Only those few indices need a
// lookup, so even a two-billion-tile grid needs only the saved 512 addresses.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <map>
#include <stdexcept>
#include <utility>

namespace {
using U = std::uint64_t;
using Key = std::pair<U, U>;  // rank, then (i,j) as a single integer
constexpr unsigned Axis = 2, Diagonal = 3, General = 5;

void check(bool ok, const char* why) {
    if (!ok) throw std::runtime_error(why);
}

U isqrt(U n) {
    U x = static_cast<U>(std::sqrt(static_cast<double>(n)));
    while (x * x > n) --x;
    while ((x+1) * (x+1) <= n) ++x;
    return x;
}

U combine(U h, U n) {
    return h ^ (n + 0x9e3779b97f4a7c15ULL + (h << 6) + (h >> 2));
}

U mix(U n) {
    n = (n ^ (n >> 30)) * 0xbf58476d1ce4e5b9ULL;
    n = (n ^ (n >> 27)) * 0x94d049bb133111ebULL;
    return n ^ (n >> 31);
}

template<bool V2>
void scan(U inner, U outer, U seed, U columns, U tiles) {
    const U a = inner*inner, b = outer*outer;
    const U turn = isqrt((a-1)/2)+1;
    const U last = isqrt(b/2);
    check(columns == last/256 + 1, "column count differs");
    std::array<U, 6> salt{}, counts{}, population{};
    std::array<Key, 6> worst{};
    std::map<U, unsigned> chosen;
    for (unsigned c = 0; c < 6; ++c) {
        salt[c] = V2 ? mix(mix(mix(seed ^ c) ^ inner) ^ outer)
                     : combine(combine(0x9e3779b97f4a7c15ULL, seed), c);
    }
    auto key = [&](unsigned c, U i, U j) {
        const U addr = (i << 32) | j;
        const U rank = V2 ? mix(salt[c] ^ addr)
                          : combine(combine(combine(combine(salt[c], i), j), inner), outer);
        return Key{rank, addr};
    };
    for (unsigned n = 0; n < 512; ++n) {
        unsigned c;
        U i, j;
        check(bool(std::cin >> c >> i >> j) && c < 6 && i < columns && j <= outer/256,
              "invalid sample address");
        check((c != Axis || i == 0) && (c != Diagonal || i == j), "ineligible sample");
        const auto k = key(c, i, j);
        check(chosen.emplace(k.second, c).second, "duplicate sample");
        ++counts[c];
        worst[c] = std::max(worst[c], k);
    }
    std::cin >> std::ws;
    check(std::cin.eof(), "extra sample data");
    auto inspect = [&](unsigned c, U i, U j) {
        ++population[c];
        const auto candidate = key(c, i, j);
        if (candidate <= worst[c]) {
            const auto it = chosen.find(candidate.second);
            check(it != chosen.end() && it->second <= c, "higher-ranking eligible tile omitted");
        }
    };
    for (U i = 0; i < columns; ++i) {
        const U left = i*256, right = std::min(left+256, last);
        const U bottom = right < turn ? isqrt(a-1-right*right)+1 : std::max(left, turn);
        const U lo = (bottom-1)/256, hi = isqrt(b-left*left)/256;
        check(lo <= hi, "empty column");
        if (!i) {
            for (U j = lo; j <= hi; ++j) inspect(Axis, i, j);
        }
        if (lo <= i && i <= hi) inspect(Diagonal, i, i);
        for (U j = lo; j <= hi; ++j) inspect(General, i, j);
    }
    check(tiles == population[General], "grid count differs");
    check(counts[General] >= 87, "general sample quota");
    for (unsigned c : {Axis, Diagonal}) {
        check(counts[c] == std::min<U>(85, population[c]), "axis or diagonal quota");
    }
}
}  // namespace

int main() {
    try {
        unsigned version;
        U inner, outer, seed, columns, tiles;
        check(bool(std::cin >> version >> inner >> outer >> seed >> columns >> tiles),
              "expected a rank-check header");
        check((version == 1 || version == 2) && outer <= 1000000000 && inner >= 100 &&
              inner < outer && outer-inner >= 2, "unsupported rank or geometry");
        if (version == 1) scan<false>(inner, outer, seed, columns, tiles);
        else scan<true>(inner, outer, seed, columns, tiles);
        std::cout << "Rank check passed\n";
    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
