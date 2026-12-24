// Arithmetic kernel for compare.py. Input is its bounded, decompressed table
// and stream of step indices. Output is the canonical text, plus a receipt
// on stderr only after all validity checks pass.
#include <algorithm>
#include <array>
#include <charconv>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>

namespace {
using I = std::int64_t;
using U = std::uint64_t;
using Wide = __uint128_t;
constexpr U limit = U(1) << 60;

void require(bool condition, const char *message) {
    if (!condition) throw std::runtime_error(message);
}

// Deterministic here by Sorenson & Webster, arXiv:1509.00864, Theorem 1.1.
// Run all twelve bases together so independent multiplications can overlap.
bool prime(U n) {
    require(n < limit, "outside primality bound");
    if (n < 2 || n % 2 == 0) return n == 2;
    std::array<U, 12> base{2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37};
    if (n <= base.back())
        return std::find(base.begin(), base.end(), n) != base.end();

    // R = 2^64.  Six doublings yield n * inv == 1 (mod R).
    U inv = 1;
    for (unsigned i = 0; i < 6; ++i) inv *= 2 - n * inv;
    auto mul = [n, inv](U x, U y) -> U {
        // (xy + m*n) / R, with m chosen to cancel the low word.
        // x,y < n < 2^60, so the sum fits and the quotient is < 2n.
        const Wide xy = Wide(x) * y;
        const U m = U(xy) * (-inv);
        const U t = U((xy + Wide(m) * n) >> 64);
        return t >= n ? t - n : t;
    };
    const U one = (-n) % n;  // R mod n
    const U r2 = U(Wide(one) * one % n);
    for (U &a : base) a = mul(a, r2);

    // n-1 = d * 2^s.  First compute a^d mod n, in Montgomery form.
    const int s = __builtin_ctzll(n - 1);
    const U d = (n - 1) >> s;
    auto x = base;
    for (int bit = 62 - __builtin_clzll(d); bit >= 0; --bit) {
        for (U &z : x) z = mul(z, z);
        if ((d >> bit) & 1)
            for (std::size_t j = 0; j < x.size(); ++j) x[j] = mul(x[j], base[j]);
    }
    for (U z : x) {
        if (z == one || z == n - one) continue;
        for (int r = 1; r < s && z != n - one; ++r) z = mul(z, z);
        if (z != n - one) return false;
    }
    return true;
}

struct Point {
    I a, b;
};

U check(Point p, U cap) {
    require(0 <= p.b && p.b <= p.a && p.a <= 1000000000, "coordinate bounds");
    const U norm = U(p.a * p.a + p.b * p.b);
    require(norm <= cap, "beyond final norm");
    if (p.b == 0)
        require(p.a % 4 == 3 && prime(U(p.a)), "invalid axis prime");
    else
        require(prime(norm), "invalid off-axis prime");
    return norm;
}

void emit(Point p) {
    // Up to ten digits per coordinate. No locale or platform line ending.
    char buf[32];
    auto out = std::to_chars(buf, buf + sizeof buf, p.a).ptr;
    *out++ = ',';
    out = std::to_chars(out, buf + sizeof buf, p.b).ptr;
    *out++ = '\n';
    std::cout.write(buf, out - buf);
}

I read_number() {
    I n = 0;
    require(bool(std::cin >> n), "bad header");
    return n;
}

void verify() {
    const I k = read_number(), points = read_number(), entries = read_number();
    const U cap = U(read_number());
    Point p{read_number(), read_number()}, target{read_number(), read_number()};
    require(0 < k && k <= 40 && 0 < points && points <= 216000000 &&
            0 < entries && entries <= 256 && cap < limit, "header range");
    std::array<Point, 256> offsets{};
    for (I i = 0; i < entries; ++i) {
        const Point step{read_number(), read_number()};
        require(-128 <= step.a && step.a <= 127 &&
                -128 <= step.b && step.b <= 127, "offset range");
        offsets[std::size_t(i)] = step;
    }
    require(std::cin.get() == '\n', "missing separator");

    U prev = check(p, cap), low = prev, high = prev;
    I inward = 0, outward = 0, longest = 0;
    emit(p);
    for (I j = 1; j < points; ++j) {
        const int id = std::cin.get();
        require(id >= 0 && id < entries, "truncated or invalid index");
        const Point step = offsets[std::size_t(id)];
        const Point q{p.a + step.a, p.b + step.b};
        const I dx = q.a - p.a, dy = q.b - p.b;
        const I jump = dx * dx + dy * dy;
        require(0 < jump && jump <= k, "invalid jump");
        const U norm = check(q, cap);
        low = std::min(low, norm);
        high = std::max(high, norm);
        longest = std::max(longest, jump);
        inward += norm < prev;
        outward += norm > prev;
        prev = norm;
        p = q;
        emit(p);
    }
    require(std::cin.get() == std::char_traits<char>::eof() &&
            std::cin.eof() && !std::cin.bad(), "trailing index or read error");
    require(p.a == target.a && p.b == target.b, "wrong piece endpoint");
    require(bool(std::cout.flush()), "write error");
    std::cerr << "{\"points\":" << points << ",\"inward\":" << inward
              << ",\"outward\":" << outward << ",\"max_step_sq\":" << longest
              << ",\"min_norm\":" << low << ",\"max_norm\":" << high << "}\n";
}

void self_test() {
    // Independent small primality oracle. The last composite fools the first
    // eight bases and exercises the ninth.
    for (U n = 0; n < 100000; ++n) {
        bool expected = n >= 2;
        for (U d = 2; d * d <= n && expected; ++d) expected = (n % d != 0);
        require(prime(n) == expected, "small prime mismatch");
    }
    for (U n : {2047ULL, 1373653ULL, 25326001ULL, 3215031751ULL,
                2152302898747ULL, 3474749660383ULL, 341550071728321ULL})
        require(!prime(n), "strong pseudoprime accepted");
    require(prime(696944000155135781ULL), "large prime rejected");
    require(!prime(1073741823ULL * 1073741823ULL), "large square accepted");
}
} // namespace

int main(int argc, char **argv) {
    std::ios::sync_with_stdio(false);
    std::cin.tie(nullptr);
    try {
        if (argc == 2 && std::string(argv[1]) == "--self-test") self_test();
        else {
            require(argc == 1, "unexpected arguments");
            verify();
        }
        return 0;
    } catch (const std::exception &err) {
        std::cerr << err.what() << '\n';
        return 1;
    }
}
