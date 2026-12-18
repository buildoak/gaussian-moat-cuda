// One proper divisor of each square we propose to omit.
// The proof does not use a claim of primality at any of the other squares.
#include <cstdint>
#include <iostream>
#include <vector>

using U = std::uint64_t;
using Wide = __uint128_t;
// Covers the enclosure in F.10 and every full halo in D.4.
static constexpr unsigned bound = 80016000;

static std::vector<unsigned> primes() {
    std::vector<bool> removed(bound+1);
    std::vector<unsigned> ps;
    for (unsigned i = 2; i <= bound; ++i) {
        if (removed[i]) continue;
        ps.push_back(i);
        if (i <= bound/i)
            for (unsigned d = i*i; d <= bound; d += i) removed[d] = true;
    }
    return ps;
}

// At the few large norms left after trial division by small primes,
// use the same twelve bases as in the independent walk checker.
static bool keep(U n) {
    U d = n-1;
    while ((d&1) == 0) d >>= 1;
    for (U a : {2,3,5,7,11,13,17,19,23,29,31,37}) {
        U x = 1;
        for (U t = d; t; t >>= 1) {
            if (t&1) x = (Wide(x)*a)%n;
            a = (Wide(a)*a)%n;
        }
        if (x == 1) continue;
        for (U t = d; t < (n-1)/2 && x != n-1; t <<= 1) x = (Wide(x)*x)%n;
        if (x != n-1) return false;
    }
    return true;
}

static unsigned witness(U n, const std::vector<unsigned>& ps) {
    for (unsigned p : ps) {
        if (n%p == 0) return p;
        if (p == 97 && keep(n)) return 0;
    }
    return 0;
}

int main() {
    std::ios_base::sync_with_stdio(false);
    std::cin.tie(nullptr);
    const auto ps = primes();
    U x,lo,hi;
    while (std::cin >> x >> lo >> hi) {
        if (!x || !lo || x > bound || hi > bound || hi < lo || hi-lo > 4096) return 1;
        // Every norm in the drawing exceeds every trial divisor.
        if (x*x + lo*lo <= bound || x*x + hi*hi > U(bound)*bound) return 1;
        for (U y=lo; y<=hi; ++y)
            std::cout << witness(x*x + y*y,ps) << (y == hi ? '\n' : ' ');
    }
    return std::cin.eof() && std::cout ? 0 : 2;
}
