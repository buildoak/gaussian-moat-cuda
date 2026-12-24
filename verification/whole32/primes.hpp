#pragma once

#include <bit>
#include <cstdint>
#include <stdexcept>
#include <vector>

namespace whole32 {

// Exact Gaussian-prime sieve in 0 <= x <= y, x² + y² <= R².
// Each worker keeps an ordinary factor table and one reusable column mask.
// The order of the calls is immaterial.
class Sieve {
    using u32 = std::uint32_t;
    using u64 = std::uint64_t;
    struct Split { u32 p, root; };

    u32 radius_;
    std::vector<u32> factor_;
    std::vector<Split> split_;
    std::vector<u64> live_;

    static constexpr u64 square(u32 a) noexcept { return u64(a) * a; }

    // For p = 1 (mod 4), a nonresidue raised to (p-1)/4 is such a root.
    // Verify the congruence directly before using it.
    static u32 root_minus_one(u32 p) {
        for (u32 z = 2; z < p; ++z) {
            u32 t = 1;
            u32 a = z;
            for (u32 e = (p - 1) / 4; e; e >>= 1) {
                if (e & 1U) t = u32(u64(t) * a % p);
                a = u32(square(a) % p);
            }
            if (square(t) % p == p - 1) return t;
        }
        throw std::logic_error("no verified root of minus one");
    }

    // Mark y = start + 2i with y congruent to r modulo the odd prime p.
    // First take the difference modulo p, then choose its even lift.
    static void strike(u64* live, u32 size, u32 p, u32 start_mod, u32 r) {
        u32 d = r >= start_mod ? r - start_mod : r + p - start_mod;
        if (d & 1U) d += p;
        for (u32 i = d / 2; i < size; i += p)
            live[i / 64] &= ~(u64(1) << (i % 64));
    }

public:
    explicit Sieve(u32 radius) : radius_(radius) {
        if (radius > 2823061) throw std::invalid_argument("radius exceeds K32 disk");
        factor_.resize(radius + 1);
        for (u32 p = 2; p <= radius; ++p) {
            if (factor_[p]) continue;
            factor_[p] = p;
            if (square(p) <= radius) {
                for (u32 m = p * p; m <= radius; m += p)
                    if (!factor_[m]) factor_[m] = p;
            }
            if (p % 4 == 1) split_.push_back({p, root_minus_one(p)});
        }
    }

    // Replace ys by the strictly increasing y coordinates, endpoints included.
    void column(u32 x, u32 lo, u32 hi, std::vector<u32>& ys) {
        if (x > lo || lo > hi || hi > radius_ ||
            square(x) + square(hi) > square(radius_))
            throw std::invalid_argument("column outside the closed octant disk");
        ys.clear();
        if (x == 0) {
            for (u32 y = lo | 3U; y <= hi; y += 4)
                if (factor_[y] == y) ys.push_back(y);
            return;
        }

        // A norm equal to a sieving prime must survive. Test the entire
        // small disk by table lookup, including the diagonal point (1,1).
        const u64 xx = square(x);
        u32 start = lo;
        while (start <= hi && xx + square(start) <= radius_) {
            const u32 n = u32(xx + square(start));
            if (factor_[n] == n) ys.push_back(start);
            ++start;
        }
        if (((x ^ start) & 1U) == 0) ++start;
        if (start > hi) return;

        const u32 size = 1 + (hi - start) / 2;
        live_.assign((size + 63) / 64, ~u64(0));
        if (size % 64) live_.back() = (u64(1) << (size % 64)) - 1;
        u64* const live = live_.data();

        // Here R < n <= R² and n is odd. Every composite n has an odd
        // prime divisor p <= R. For a split p the two possible lines are
        // y = ±root * x (mod p). They coincide when p divides x.
        for (const auto [p, root] : split_) {
            const u32 first = start % p;
            const u32 r = u32(u64(root) * x % p);
            strike(live, size, p, first, r);
            if (r) strike(live, size, p, first, p - r);
        }

        // An inert prime dividing the norm divides both coordinates.
        // Enumerate just the distinct prime divisors of x.
        for (u32 m = x; m > 1;) {
            const u32 p = factor_[m];
            if (p % 4 == 3) strike(live, size, p, start % p, 0);
            do { m /= p; } while (m % p == 0);
        }

        for (u32 j = 0; j < live_.size(); ++j) {
            for (u64 word = live[j]; word; word &= word - 1) {
                const u32 i = 64 * j + u32(std::countr_zero(word));
                ys.push_back(start + 2 * i);
            }
        }
    }
};

}  // namespace whole32
