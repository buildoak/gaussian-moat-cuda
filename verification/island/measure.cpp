// Separate measurement of the component containing the seed.
// check_cut.cpp does not call any part of this enumeration.
#define DIRECT_TESTING
#include "../direct-annulus/direct.cpp"

static_assert(direct::k_sq == 36, "This experiment uses jumps of length at most six.");

// Sorenson and Webster, Strong Pseudoprimes to Twelve Prime Bases,
// Theorem 1.1 (https://doi.org/10.1090/mcom/3134). The smallest composite
// passing all twelve bases is 318665857834031151167461, above 2^54.
// Use this published threshold only in the optional --primes measurement.
namespace mr {
using u64 = std::uint64_t;
using Wide = __uint128_t;
constexpr u64 bases[] = {2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37};

struct Mod {
    u64 n, inv, one;
    explicit Mod(u64 m) : n(m), inv(m), one((u64(0) - m) % m) {
        // For odd n, n^2 = 1 mod 8. Newton steps double precision.
        for (int k = 0; k < 5; ++k) inv *= 2 - n * inv;
        inv = u64(0) - inv;
    }
    // With a,b < n < 2^54 the sum is below 2^108 + 2^118.
    // The low 64 bits cancel. The high word is below 2n.
    inline u64 mul(u64 a, u64 b) const {
        const Wide t = Wide(a) * b;
        const u64 q = u64(t) * inv;
        const u64 r = u64((t + Wide(q) * n) >> 64);
        return r < n ? r : r - n;
    }
};

// Return zero for an integer passing the first twelve prime bases. Otherwise
// return the first rejecting base. Every call uses 37 < n < 2^54, n odd.
inline unsigned witness(u64 n) {
    if (!(n & 1) || n <= 37 || n >= (u64(1) << 54)) throw std::runtime_error("MR domain");
    const int s = __builtin_ctzll(n - 1);
    const u64 d = (n - 1) >> s;
    Mod m(n);
    u64 v[12], a[12];
    // Raise all bases to the same odd exponent in Montgomery form.
    // m.one < n, so multiplying by a base <= 37 fits in 64 bits.
    for (int i = 0; i < 12; ++i) v[i] = a[i] = (m.one * bases[i]) % n;
    for (int k = 62 - __builtin_clzll(d); k >= 0; --k) {
        // Raise all bases to the same odd exponent in Montgomery form.
        // m.one < n, so multiplying by a base <= 37 fits in 64 bits.
        for (int i = 0; i < 12; ++i) v[i] = m.mul(v[i], v[i]);
        if ((d >> k) & 1)
            for (int i = 0; i < 12; ++i) v[i] = m.mul(v[i], a[i]);
    }
    for (int i = 0; i < 12; ++i) {
        if (v[i] == m.one || v[i] == n - m.one) continue;
        int j = 1;
        for (; j < s; ++j)
            if ((v[i] = m.mul(v[i], v[i])) == n - m.one) break;
        if (j == s) return unsigned(bases[i]);
    }
    return 0;
}
} // namespace mr

namespace island {
using namespace direct;
constexpr u32 cap = 1u << 20;
struct Rect {
    u32 xmax, lo, hi;
    Point seed;
    u32 cutoff = 4096;
    void check() const {
        require(xmax <= 500000 && lo >= 66000000 && hi >= lo && hi < 67500000,
                "outside folded rectangle domain");
        require(sq(xmax) + sq(hi) < (u64(1) << 54), "norm too large");
        require(seed.x <= xmax && lo <= seed.y && seed.y <= hi, "seed outside rectangle");
        require(hi - lo < 700000, "resource guard");
        require(u64(xmax + 1) * (hi - lo + 1) <= 150000000000ULL, "site budget");
    }
};
static bool less_point(Point a, Point b) {
    return a.x < b.x || (a.x == b.x && a.y < b.y);
}
// Aggregates are attached to roots, never boundary occurrences. A tie at
// either squared norm is broken by the lexicographically first point.
struct Extent {
    u64 count;
    u32 axis_count, axis_min, axis_max;
    Point near, far, left, right, bottom, top;
    explicit Extent(Point p = {})
        : count(1), axis_count(p.x == 0), axis_min(p.x == 0 ? p.y : unset),
          axis_max(p.x == 0 ? p.y : 0), near(p), far(p), left(p), right(p), bottom(p), top(p) {}
    void merge(const Extent &o) {
        count += o.count;
        axis_count += o.axis_count;
        axis_min = std::min(axis_min, o.axis_min);
        axis_max = std::max(axis_max, o.axis_max);
        extend(far, o.far);
        if (o.near.norm() < near.norm() ||
            (o.near.norm() == near.norm() && less_point(o.near, near)))
            near = o.near;
        if (less_point(o.left, left)) left = o.left;
        if (o.right.x > right.x || (o.right.x == right.x && o.right.y < right.y)) right = o.right;
        if (o.bottom.y < bottom.y || (o.bottom.y == bottom.y && o.bottom.x < bottom.x))
            bottom = o.bottom;
        if (o.top.y > top.y || (o.top.y == top.y && o.top.x < top.x)) top = o.top;
    }
};

struct Entry {
    Extent e;
    u32 parent, label = unset;
    u8 rank = 0;
};

// At a cut, keep the last six columns of sites and one aggregate per
// component they meet. Links added to later columns preserve the complete
// counts and extrema for sites already retired.
struct Solver {
    bool test_primes;
    Rect r;
    std::vector<Entry> current, next;
    std::array<Column, reach + 1> cols;
    std::vector<u8> live;
    u32 target = unset;
    u64 fermat_pass = 0, pseudoprimes = 0;
    u64 kept = 0, checks = 0, edges = 0, joins = 0, axis = 0;
    u32 peak = 0, done = 0;
    Extent result;
    Solver(Rect rect, bool exact) : test_primes(exact), r(rect) { r.check(); }
    u32 add(Point p) {
        if (current.size() >= cap) throw std::runtime_error("frontier exceeds memory guard");
        const u32 id = u32(current.size());
        current.push_back({Extent(p), id});
        if (p.x == r.seed.x && p.y == r.seed.y) target = id;
        ++kept;
        return id;
    }
    u32 find(u32 i) {
        while (current[i].parent != i) {
            current[i].parent = current[current[i].parent].parent;
            i = current[i].parent;
        }
        return i;
    }
    void link(u32 a, u32 b) {
        ++edges;
        a = find(a);
        b = find(b);
        if (a == b) return;
        ++joins;
        if (current[a].rank < current[b].rank) std::swap(a, b);
        auto &root = current[a];
        auto &child = current[b];
        child.parent = a;
        if (root.rank == child.rank) ++root.rank;
        root.e.merge(child.e);
    }
    // The axis is tested exactly by trial division. Elsewhere odd norms
    // survive a small-divisor sieve and a base-2 Fermat test. In --primes
    // mode every such survivor gets the twelve strong tests above.
    void scan(u32 x, const Sieve &sieve) {
        auto &col = cols[x % cols.size()];
        col.x = x;
        auto &hits = col.hits;
        hits.clear();
        auto keep = [&](u32 y) {
            if (x) {
                ++fermat_pass;
                const auto a = test_primes ? mr::witness(sq(x) + sq(y)) : 0;
                if (a) {
                    ++pseudoprimes;
                    if (pseudoprimes > 10000) throw std::runtime_error("pseudoprime log capacity");
                    std::cerr << "pseudoprime x=" << x << " y=" << y << " n=" << (sq(x) + sq(y))
                              << " witness=" << a << "\n";
                    return;
                }
            }
            const u32 id = add({x, y});
            for (auto it = hits.rbegin(); it != hits.rend() && it->y + reach >= y; ++it)
                link(it->id, id);
            hits.push_back({y, id});
        };
        if (x == 0) {
            for (u32 y = r.lo; y <= r.hi; ++y)
                if (sieve.axis_prime(y)) {
                    keep(y);
                    ++axis;
                }
            return;
        }
        const u32 first = r.lo + ((x ^ r.lo ^ 1u) & 1u);
        if (first > r.hi) return;
        live.assign((r.hi - first) / 2 + 1, 1);
        sieve.strike(x, first, live);
        constexpr unsigned lanes = 8;
        u64 vals[lanes];
        u32 ys[lanes];
        bool passes[lanes];
        unsigned used = 0;
        for (u32 i = 0; i < live.size(); ++i)
            if (live[i]) {
                ++checks;
                const u32 y = first + 2 * i;
                vals[used] = sq(x) + sq(y);
                ys[used++] = y;
                if (used == lanes) {
                    fermat_batch<lanes>(vals, passes);
                    for (unsigned j = 0; j < lanes; ++j)
                        if (passes[j]) keep(ys[j]);
                    used = 0;
                }
            }
        for (unsigned j = 0; j < used; ++j) {
            fermat_batch<1>(&vals[j], passes);
            if (passes[0]) keep(ys[j]);
        }
    }
    // Lists are sorted by y. The horizontal distance fixes the largest
    // permitted vertical difference. Same-column jumps were added in scan.
    void connect(u32 x) {
        const auto &b = cols[x % cols.size()].hits;
        for (u32 dx = 1; dx <= std::min(x, reach); ++dx) {
            const auto &a = cols[(x - dx) % cols.size()].hits;
            u32 dy = 0;
            while (sq(dx) + sq(dy + 1) <= 36) ++dy;
            std::size_t i = 0;
            for (auto h : b) {
                while (i < a.size() && a[i].y + dy < h.y) ++i;
                for (auto j = i; j < a.size() && a[j].y <= h.y + dy; ++j) link(a[j].id, h.id);
            }
        }
    }
    bool shrink(u32 x) {
        // The next x coordinate is x+1. No site with column < x+1-6 can reach it.
        next.clear();
        for (u32 d = 0; d < reach && d <= x; ++d) {
            auto &col = cols[(x - d) % cols.size()];
            require(col.x == x - d, "stale column");
            for (auto &h : col.hits) {
                auto &root = current[find(h.id)];
                if (root.label == unset) {
                    root.label = u32(next.size());
                    next.push_back({root.e, root.label});
                }
                h.id = root.label;
            }
        }
        if (x >= r.seed.x) {
            require(target != unset, "seed absent from candidate graph");
            auto &root = current[find(target)];
            result = root.e;
            target = root.label;
        }
        next.swap(current);
        return x >= r.seed.x && target == unset;
    }
    void run() {
        Config cfg;
        cfg.inner = r.lo;
        cfg.outer = r.hi;
        cfg.cutoff = r.cutoff;
        const Sieve sieve(cfg);
        const auto start = Clock::now();
        for (u32 x = 0; x <= r.xmax; ++x) {
            scan(x, sieve);
            connect(x);
            peak = std::max(peak, u32(current.size()));
            done = x + 1;
            if (done % 13 == 0 || x == r.xmax || current.size() > cap / 2) {
                // Once the seed's component misses the last six columns
                // it can never appear again, even in a later merge.
                if (shrink(x)) break;
            }
            if (done % 8192 == 0) {
                std::cerr << "columns=" << done << " vertices=" << kept << " seconds="
                          << std::chrono::duration<double>(Clock::now() - start).count();
                std::cerr << '\n';
            }
        }
        std::cerr << "finished columns=" << done << " fermat_pass=" << fermat_pass
                  << " peak_nodes=" << peak
                  << " elapsed_s=" << std::chrono::duration<double>(Clock::now() - start).count()
                  << "\n";
    }
    // The first point outside an inclusive boundary is one unit beyond it.
    // Six full unused rows or columns suffice. At x=0 we use the fold.
    void report() const {
        const bool low = result.bottom.y - r.lo < reach, high = r.hi - result.top.y < reach;
        const bool right = done - 1 - result.right.x < reach;
        require(!right || done == r.xmax + 1, "premature retirement");
        auto point = [](Point p) { std::cout << "[" << p.x << "," << p.y << "]"; };
        std::cout << std::boolalpha << "{\n  \"k_sq\":36, \"x_last\":" << done - 1
                  << ", \"x_limit\":" << r.xmax << ", \"y_lo\":" << r.lo << ", \"y_hi\":" << r.hi
                  << ", \"seed\":";
        point(r.seed);
        std::cout << ", \"cutoff\":" << r.cutoff
                  << ",\n  \"lattice\":" << u64(done) * (r.hi - r.lo + 1) << ", \"axis\":" << axis
                  << ", \"fermat_tests\":" << checks << ", \"vertices\":" << kept;
        if (test_primes)
            std::cout << ", \"fermat_pass\":" << fermat_pass
                      << ", \"pseudoprimes\":" << pseudoprimes;
        std::cout << ", \"edges\":" << edges << ", \"components\":" << kept - joins
                  << ",\n  \"seed_component\":" << result.count
                  << ", \"component_axis\":" << result.axis_count << ", \"component_axis_min\":"
                  << (result.axis_count ? std::to_string(result.axis_min) : "null")
                  << ", \"component_axis_max\":"
                  << (result.axis_count ? std::to_string(result.axis_max) : "null")
                  << ", \"nearest\":";
        point(result.near);
        std::cout << ", \"min_norm_sq\":" << result.near.norm() << ", \"farthest\":";
        point(result.far);
        std::cout << ", \"max_norm_sq\":" << result.far.norm() << ",\n  \"left\":";
        point(result.left);
        std::cout << ", \"right\":";
        point(result.right);
        std::cout << ", \"bottom\":";
        point(result.bottom);
        std::cout << ", \"top\":";
        point(result.top);
        std::cout << ",\n  \"exit_low\":" << low << ", \"exit_high\":" << high
                  << ", \"exit_right\":" << right << ", \"isolated\":" << !(low || high || right)
                  << "\n}\n";
    }
};
} // namespace island
int main(int argc, char **argv) {
    try {
        using namespace direct;
        require(argc == 2 || argc == 7,
                "usage: measure (--upper|--primes) [XMAX YLO YHI SEEDX SEEDY]");
        const std::string mode = argv[1];
        require(mode == "--upper" || mode == "--primes", "choose --upper or --primes");
        auto v = [&](int i) {
            std::string s(argv[i]);
            u32 n = 0;
            auto f = std::from_chars(s.data(), s.data() + s.size(), n);
            require(f.ec == std::errc{} && f.ptr == s.data() + s.size(), "bad integer argument");
            return n;
        };
        island::Rect rect{107871, 66845884, 66960022, {40589, 66869520}};
        if (argc == 7) rect = {v(2), v(3), v(4), {v(5), v(6)}};
        island::Solver solver(rect, mode == "--primes");
        solver.run();
        solver.report();
        std::cout.flush();
        require(bool(std::cout), "writing report");
    } catch (const std::exception &e) {
        std::cerr << "error: " << e.what() << '\n';
        return 2;
    }
}
