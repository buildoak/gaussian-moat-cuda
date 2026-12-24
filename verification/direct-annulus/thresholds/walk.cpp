// Recover the prime walks in §§6.2 and D.4 by searching backwards from the
// reported points. Failure to find a path would give no upper bound.
// Single thread. Independent of the campaign, the annulus scan and the path checker.
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <limits>
#include <memory>
#include <stdexcept>
#include <utility>
#include <vector>

using u64 = uint64_t;
using u32 = uint32_t;
using u128 = unsigned __int128;
static void check(bool ok, const char *msg) {
    if (!ok)
        throw std::runtime_error(msg);
}
static u64 sq(int a) { return u64(a) * a; }
static u64 isqrt(u128 n) {
    u64 a = 0, b = u64(1) << 48;
    while (b > a + 1) {
        u64 c = (a + b) / 2;
        if (u128(c) * c <= n)
            a = c;
        else
            b = c;
    }
    return a;
}
static u64 upper(u64 n, int k) { return n + k + isqrt(u128(4) * n * k); }

// The search uses a seven-base test. Independently check the emitted
// coordinates with check.py or span_cert_check before using them.
// Reduction computes ab/R mod n, where R=2^64.
// The sum (a*b + m*n) fits in 128 bits since a,b < n < 2^60.
struct Mod {
    u64 n, inv, one, r2;
    explicit Mod(u64 p) : n(p) {
        u64 x = n;
        for (int i = 0; i < 5; i++)
            x *= 2 - n * x;
        inv = -x;
        one = (-n) % n;
        r2 = u128(one) * one % n;
    }
    u64 mul(u64 a, u64 b) const {
        u128 prod = u128(a) * b;
        u64 m = u64(prod) * inv;
        u64 c = (prod + u128(m) * n) >> 64;
        return c >= n ? c - n : c;
    }
    bool passes(u64 base, u64 d, int s) const {
        base %= n;
        if (!base)
            return true;
        u64 v = mul(base, r2), a = v;
        for (int i = 62 - __builtin_clzll(d); i >= 0; i--) {
            a = mul(a, a);
            if ((d >> i) & 1)
                a = mul(a, v);
        }
        if (a == one || a == n - one)
            return true;
        for (int i = 1; i < s; i++) {
            a = mul(a, a);
            if (a == n - one)
                return true;
        }
        return false;
    }
};
static u64 tested = 0, mr = 0;
static bool prime(u64 n) {
    tested++;
    if (n < 2 || !(n & 1))
        return n == 2;
// A fixed small-prime presieve. All off-axis candidates are sums of squares.
#define DIV(p)                                                                                     \
    if (n % (p) == 0)                                                                              \
    return n == (p)
    DIV(5);
    DIV(13);
    DIV(3);
    DIV(17);
    DIV(29);
    DIV(37);
    DIV(41);
    DIV(53);
    DIV(61);
    DIV(73);
    DIV(89);
    DIV(97);
    DIV(101);
    DIV(109);
    DIV(113);
    DIV(137);
    DIV(149);
    DIV(157);
    DIV(173);
    DIV(181);
    DIV(193);
    DIV(197);
    DIV(229);
    DIV(233);
    DIV(7);
    DIV(11);
    DIV(19);
    DIV(23);
    DIV(31);
#undef DIV
    mr++;
    Mod mod(n);
    int s = __builtin_ctzll(n - 1);
    const u64 d = (n - 1) >> s;
    for (u64 b : {2ULL, 325ULL, 9375ULL, 28178ULL, 450775ULL, 9780504ULL, 1795265022ULL})
        if (!mod.passes(b, d, s))
            return false;
    return true;
}

// For odd x+y, use integral u=(y+x-1)/2, v=(y-x-1)/2.
// Then x=u-v, y=u+v+1, and squared jumps are 2(du^2+dv^2).
// Allocated lazily. A set bit means a site has already been examined.
struct Block {
    u32 u, v;
    u64 row[64];
};
// Fixed limits for the two searches below. Exceeding a limit stops the
// program with an error. The verifier has no dependence on these limits.
static constexpr u32 nb = 700000, nf = 200000, np = 2000000;
struct Visited {
    static constexpr u32 hsize = 1u << 23;
    std::unique_ptr<u32[]> hash{new u32[hsize]()};
    std::unique_ptr<Block[]> pages{new Block[nb + 1]};
    u32 count = 0;
    Block *page(u32 u, u32 v) {
        u >>= 6;
        v >>= 6;
        u32 h = ((u64(u) << 32 | v) * 0x9e3779b97f4a7c15ULL) >> (64 - 23);
        for (;; h = (h + 1) & (hsize - 1)) {
            u32 j = hash[h];
            if (!j) {
                check(count < nb, "visited page limit");
                j = hash[h] = ++count;
                pages[j].u = u;
                pages[j].v = v;
                std::memset(pages[j].row, 0, sizeof(pages[j].row));
                return &pages[j];
            }
            if (pages[j].u == u && pages[j].v == v)
                return &pages[j];
        }
    }
    static bool take(Block *p, int u, int v) {
        u64 &r = p->row[v & 63];
        const u64 bit = 1ULL << (u & 63);
        if (r & bit)
            return false;
        r |= bit;
        return true;
    }
};
// Keep the ancestors of pending sites. When no child needs a parent,
// the slots up to the first surviving branch can be reused. Each site
// has at most 80 neighbours here, so a byte suffices for refs.
struct Node {
    u32 parent;
    int8_t du, dv;
    uint8_t refs;
};
struct Tree {
    std::unique_ptr<Node[]> p{new Node[np + 1]};
    u32 count = 0, free = 0;
    u32 make(u32 parent, int du, int dv) {
        u32 i = free;
        if (i)
            free = p[i].parent;
        else {
            check(count < np, "parent record limit");
            i = ++count;
        }
        p[i] = {parent, int8_t(du), int8_t(dv), 1};
        if (parent)
            p[parent].refs++;
        return i;
    }
    void release(u32 i) {
        while (i && !--p[i].refs) {
            u32 next = p[i].parent;
            p[i].parent = free;
            free = i;
            i = next;
        }
    }
};
// The least norm comes off the heap first. Keep the other candidates
// as the path to the inner collar need not be radially decreasing.
struct Site {
    u64 norm;
    int u, v;
    u32 node;
    bool operator<(const Site &s) const {
        if (norm != s.norm)
            return norm > s.norm;
        if (u != s.u)
            return u > s.u;
        return v > s.v;
    }
};
struct Problem {
    const char *name;
    int k, inner, x, y;
    u64 expected;
};
static constexpr Problem lower{"lower", 36, 72739560, 2533144, 72728205, 5295808621046761ULL};
static constexpr Problem translate{"translate", 36,       72739432,
                                   2533144,     72728205, 5295808621046761ULL};
static constexpr Problem k40{"k40", 40, 855000001, 98423873, 849525442, 731380735381615493ULL};

static void run(Problem b) {
    const u64 start = sq(b.x) + sq(b.y), lo = sq(b.inner), goal = upper(lo, b.k),
              outer = isqrt(upper(start, b.k));
    check(start == b.expected && start < (u64(1) << 60), "norm mismatch");
    check(prime(start), "recorded extreme is composite");
    check(sq(outer) >= start && sq(outer) <= upper(start, b.k) && sq(outer + 1) > upper(start, b.k),
          "outer mismatch");
    fprintf(stderr,
            "case=%s K=%d inner=%d outer=%llu norm=%llu upper_inner=%llu start_prime=true\n",
            b.name, b.k, b.inner, (unsigned long long)outer, (unsigned long long)start,
            (unsigned long long)goal);
    Visited seen;
    Tree tree;
    std::vector<Site> queue;
    queue.reserve(nf);
    const int u0 = (b.y + b.x - 1) / 2, v0 = (b.y - b.x - 1) / 2;
    seen.take(seen.page(u0, v0), u0, v0);
    queue.push_back({start, u0, v0, tree.make(0, 0, 0)});
    // On these annuli the norm of every off-axis prime is odd. The
    // coordinate of every prime on the axis is odd as well. Generate
    // exactly the allowed displacements in the rotated coordinates.
    std::vector<std::pair<int, int>> jumps;
    for (int dv = -4; dv <= 4; dv++)
        for (int du = -4; du <= 4; du++)
            if ((du || dv) && 2 * (du * du + dv * dv) <= b.k)
                jumps.emplace_back(du, dv);
    u64 best = start, expanded = 0;
    size_t maxq = 0;
    auto stats = [&]() {
        fprintf(stderr,
                "cpu=%.3f sec expanded=%llu tested=%llu MR=%llu pending=%zu peak_pending=%zu "
                "tree=%u pages=%u remaining_radius<=%llu\n",
                double(clock()) / CLOCKS_PER_SEC, (unsigned long long)expanded,
                (unsigned long long)tested, (unsigned long long)mr, queue.size(), maxq, tree.count,
                seen.count, (unsigned long long)(isqrt(best) + 1 - b.inner));
    };
    while (!queue.empty()) {
        maxq = std::max(maxq, queue.size());
        std::pop_heap(queue.begin(), queue.end());
        Site a = queue.back();
        queue.pop_back();
        expanded++;
        best = std::min(best, a.norm);
        if (expanded % 250000 == 0)
            stats();
        if (a.norm <= goal) {
            stats();
            printf("{\"schema_version\":1,\"k_sq\":%d,\"r_inner\":%d,\"r_outer\":%llu,\"region\":"
                   "\"full-octant\",\"path\":[",
                   b.k, b.inner, (unsigned long long)outer);
            int len = 0;
            fprintf(stderr, "first=(%d,%d) norm=%llu\n", a.u - a.v, a.u + a.v + 1,
                    (unsigned long long)a.norm);
            while (a.node) {
                check(len < 1900000, "certificate length guard");
                printf("%s{\"a\":%d,\"b\":%d}", len ? "," : "", a.u - a.v, a.u + a.v + 1);
                Node e = tree.p[a.node];
                a.u -= e.du;
                a.v -= e.dv;
                a.node = e.parent;
                len++;
            }
            check(a.u == u0 && a.v == v0, "broken parent chain");
            printf("]}\n");
            check(!fflush(stdout) && !ferror(stdout), "certificate write failed");
            fprintf(stderr, "points=%d jumps=%d\n", len, len - 1);
            return;
        }
        Block *center = seen.page(a.u, a.v);
        for (auto [du, dv] : jumps) {
            const int u = a.u + du, v = a.v + dv;
            const int x = u - v, y = u + v + 1;
            if (x < 0 || v < 0)
                continue;
            Block *p = (((u ^ a.u) | (v ^ a.v)) & ~63) ? seen.page(u, v) : center;
            if (!seen.take(p, u, v))
                continue;
            const u64 n = sq(x) + sq(y);
            if (n < lo || n > start)
                continue;
            if (x ? !prime(n) : ((y & 3) != 3 || !prime(y)))
                continue;
            check(queue.size() < nf, "pending record limit");
            queue.push_back({n, u, v, tree.make(a.node, du, dv)});
            std::push_heap(queue.begin(), queue.end());
        }
        tree.release(a.node);
    }
    stats();
    throw std::runtime_error("component exhausted");
}

int main(int argc, char **argv) {
    try {
        check(argc == 2, "usage: walk lower|k40|translate");
        if (!strcmp(argv[1], "lower"))
            run(lower);
        else if (!strcmp(argv[1], "k40"))
            run(k40);
        else if (!strcmp(argv[1], "translate"))
            run(translate);
        else
            throw std::runtime_error("unknown case");
        return 0;
    } catch (const std::exception &e) {
        fprintf(stderr, "STOP: %s\n", e.what());
        return 2;
    }
}
