// Standalone cross-check of the K32 column generator. No campaign inputs.
#include "primes.hpp"

#include <algorithm>
#include <array>
#include <cstdint>
#include <iostream>
#include <random>
#include <stdexcept>
#include <string>
#include <vector>

namespace {
using u32 = std::uint32_t;
using u64 = std::uint64_t;
using whole32::Sieve;
constexpr u32 R = 2823061;
constexpr u64 sq(u32 x) { return u64(x) * x; }

void require(bool ok, const std::string& what) {
    if (!ok) throw std::runtime_error(what);
}

u32 last_y(u32 x, u32 radius) {
    u32 lo = 0, hi = radius + 1;
    const u64 n = sq(radius) - sq(x);
    while (lo + 1 < hi) {
        const u32 m = (lo + hi) / 2;
        if (sq(m) <= n) lo = m; else hi = m;
    }
    return lo;
}

// Test small norms by an ordinary one-dimensional sieve. For large norms
// trial-divide by each ordinary prime p with p*p <= n. Neither check needs
// modular roots, step-two progressions, or local lattice connectivity.
struct Reference {
    static constexpr u32 small = 4096;
    std::vector<bool> prime;
    std::vector<u32> divisors;

    Reference() : prime(sq(small) + 1, true) {
        prime[0] = prime[1] = false;
        for (u32 p = 2; p <= small; ++p)
            if (prime[p])
                for (u32 m = p * p; m < prime.size(); m += p) prime[m] = false;
        for (u32 p = 2; p <= R; ++p) if (prime[p]) divisors.push_back(p);
    }

    bool operator()(u32 x, u32 y) const {
        if (x == 0) return y % 4 == 3 && prime[y];
        const u64 n = sq(x) + sq(y);
        if (n < prime.size()) return prime[n];
        for (u32 p : divisors) {
            if (sq(p) > n) break;
            if (n % p == 0) return false;
        }
        return true;
    }
};

struct Cases {
    Reference reference;
    std::vector<u32> actual;
    u64 sites = 0, calls = 0, primes = 0;
    void check(Sieve& sieve, u32 x, u32 lo, u32 hi) {
        actual.push_back(UINT32_MAX);
        sieve.column(x, lo, hi, actual);
        std::size_t j = 0;
        for (u32 y = lo; y <= hi; ++y) {
            if (!reference(x, y)) continue;
            if (j == actual.size() || actual[j++] != y)
                throw std::runtime_error("missing or unordered prime at x=" +
                    std::to_string(x) + ", y=" + std::to_string(y));
        }
        require(j == actual.size(), "unexpected candidate or duplicate");
        ++calls;
        sites += hi - lo + 1;
        primes += j;
    }

    void disk(u32 radius) {
        Sieve sieve(radius);
        for (u32 x = 0; 2 * sq(x) <= sq(radius); ++x)
            check(sieve, x, x, last_y(x, radius));
    }
};

void invalid_inputs() {
    auto reject = [](u32 r, u32 x, u32 lo, u32 hi) {
        std::vector<u32> ys;
        try {
            Sieve(r).column(x, lo, hi, ys);
        } catch (const std::invalid_argument&) {
            return;
        }
        throw std::runtime_error("invalid slice was accepted");
    };
    reject(R + 1, 0, 0, 0);
    reject(UINT32_MAX, 0, 0, 0);
    reject(100, 12, 11, 50);
    reject(100, 10, 15, 14);
    reject(100, 0, 0, 101);
    reject(100, 1, 1, 100);
    reject(100, 99, 99, 99);
}

void traps(Cases& cases) {
    // Norm p² at the outer boundary, with p the final sieve divisor.
    constexpr u32 p = 2823053;
    static_assert(sq(672315) + sq(2741828) == sq(p));
    Sieve boundary(p);
    require(cases.reference.prime[p], "test needs a prime boundary");
    cases.check(boundary, 672315, 2741828, 2741828);

    // Here n = p is a prime on the table / line-sieve boundary.
    static_assert(sq(1037) + sq(1322) == p);
    cases.check(boundary, 1037, 1321, 1323);

    // n = q² p with q < 9000 < p. Only q can remove the point. Exercise
    // both the inert-divisor loop and coincident lines of a split prime.
    Sieve common(9000);
    for (u32 q : {3U, 5U}) cases.check(common, q * 1037, q * 1322, q * 1322);

    // Pseudoprimes and a repeated common factor.
    static_assert(sq(27240) + sq(680669) == 4261ULL * 8521 * 12781);
    cases.check(boundary, 27240, 680669, 680669);
    cases.check(boundary, 998001, 1996002, 1996002);
    Sieve small(2000);
    cases.check(small, 19, 54, 54);       // 3277 = 29 * 113
    cases.check(small, 8, 63, 63);        // 4033 = 37 * 109
    cases.check(small, 153, 1162, 1162);  // 1373653 = 829 * 1657
}

void slices(Cases& cases) {
    Sieve sieve(R);
    cases.check(sieve, 0, 0, R);
    for (u32 y = 0; y < 8; ++y) cases.check(sieve, 0, y, y);
    cases.check(sieve, 1, 1, 4096);
    cases.check(sieve, 1037, 1320, 1328);
    cases.check(sieve, 1879505, 2106442, 2106442);  // Large prime norm.
    constexpr u32 last_x = 1996205;
    static_assert(2 * sq(last_x) <= sq(R) && 2 * sq(last_x + 1) > sq(R));
    cases.check(sieve, last_x, last_x, last_y(last_x, R));

    // Deliberately nonmonotone columns, inclusive endpoints, arbitrary
    // starting parity and sizes straddling the machine-word boundaries.
    std::mt19937 rng(20261217);
    for (u32 i = 0; i < 96; ++i) {
        const u32 x = 1 + u32(rng() % last_x);
        const u32 last = last_y(x, R);
        const u32 len = std::min(last - x + 1,
            std::array<u32, 8>{1, 2, 127, 128, 129, 511, 2048, 4097}[i % 8]);
        const u32 room = last - x + 1 - len;
        const u32 lo = x + (i % 3 == 0 ? 0 : i % 3 == 1 ? room : u32(rng() % (room + 1)));
        cases.check(sieve, x, lo, lo + len - 1);
    }
}
}  // namespace

int main() try {
    invalid_inputs();
    Cases cases;
    for (u32 r = 0; r <= 160; ++r) cases.disk(r);
    for (u32 r : {255U, 256U, 257U, 509U, 1019U, 2048U, 4096U}) cases.disk(r);
    traps(cases);
    slices(cases);
    std::cout << "PASS exact sieve: " << cases.calls << " intervals, "
              << cases.sites << " sites, " << cases.primes << " primes\n";
} catch (const std::exception& e) {
    std::cerr << "FAIL " << e.what() << '\n';
    return 1;
}
