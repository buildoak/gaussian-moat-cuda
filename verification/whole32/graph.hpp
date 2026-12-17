#pragma once

#include <algorithm>
#include <array>
#include <bit>
#include <compare>
#include <cstddef>
#include <cstdint>
#include <limits>
#include <span>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

#include "primes.hpp"

namespace whole32 {

using u32 = std::uint32_t;
using u64 = std::uint64_t;
using u128 = __uint128_t;
inline std::string decimal(u128 n) {
    std::string out;
    do {
        out.push_back(char('0' + n % 10));
        n /= 10;
    } while (n);
    std::reverse(out.begin(),out.end());
    return out;
}
constexpr u32 radius_cap = 2823061;
constexpr u32 parts_cap = 256;
constexpr u32 reach = 5;
constexpr u32 node_cap = 1u << 22;

inline void check(bool value, const char* reason) {
    if (!value) throw std::runtime_error(reason);
}

constexpr u64 sq(u32 x) { return u64(x) * x; }

// All arguments here are at most 128 times the square of the radius cap.
constexpr u32 isqrt(u64 n) {
    u32 lo = 0, hi = 12 * radius_cap + 1;
    while (hi - lo > 1) {
        const u32 m = (lo + hi) / 2;
        if (sq(m) <= n) lo = m;
        else hi = m;
    }
    return lo;
}

struct Disk {
    u32 radius, end;
    u64 outer;
    explicit Disk(u32 r) : radius(r), end(0), outer(0) {
        check(r >= 2 && r <= radius_cap, "radius outside [2,2823061]");
        end = isqrt(sq(r) / 2) + 1;
        // Least integer norm squared in the outer collar. A disk smaller
        // than the permitted jump lies entirely in the collar.
        if (sq(r) > 32) outer = sq(r) + 32 - isqrt(128 * sq(r));
    }
    u32 high(u32 x) const { return isqrt(sq(radius) - sq(x)); }
    u32 height(u32 x) const { return high(x) - x + 1; }
};

// A point in the folded octant has x <= floor(R/√2). This rectangle
// bounds the population, the coordinate sums, and all degrees (<=120).
constexpr u64 disk_bound = u64(isqrt(sq(radius_cap)/2) + 1) * (radius_cap + 1);
static_assert(disk_bound <= std::numeric_limits<u64>::max() / radius_cap);
static_assert(disk_bound <= std::numeric_limits<u64>::max() / parts_cap);
static_assert(u128(disk_bound) * sq(radius_cap) < (u128(1) << 86));

struct Strip {
    u32 begin, end;  // Half open.
    u64 sites;
};

inline std::vector<Strip> partition(const Disk& d, u32 parts) {
    check(parts >= 1 && parts <= parts_cap &&
          (parts == 1 || 2 * reach * parts <= d.end), "invalid number of strips");
    // The first column whose prefix area reaches each target is a deterministic
    // cut, with at least ten columns left for each remaining two-sided strip.
    std::vector<u64> area(d.end + 1);
    for (u32 x = 0; x < d.end; ++x) area[x+1] = area[x] + d.height(x);
    std::vector<Strip> out;
    u32 begin = 0;
    for (u32 i = 1; i <= parts; ++i) {
        u32 end = d.end;
        if (i < parts) {
            const u64 target = (area.back() * i + parts - 1) / parts;
            const auto p = std::lower_bound(area.begin(), area.end(), target);
            end = std::clamp(u32(p - area.begin()), begin + 2*reach,
                             d.end - 2*reach*(parts - i));
        }
        out.push_back({begin, end, area[end] - area[begin]});
        begin = end;
    }
    return out;
}

struct Point {
    u32 x = 0, y = 0;
    constexpr u64 norm() const { return sq(x) + sq(y); }
    auto operator<=>(const Point&) const = default;
};

inline void extend(Point& best, Point p) {
    if (p.norm() > best.norm() || (p.norm() == best.norm() && p > best)) best = p;
}

// Bit 6x+y records one direct neighbor of zero. Such a point has x<=4,
// y<=5. Keep all these identities distinct to test that each occurs in
// the component of 1+i. Zero itself is never a vertex in the census.
constexpr u32 seed = 1u << 7;
constexpr u32 near_bit(Point p) {
    return p.norm() <= 32 ? 1u << (6*p.x + p.y) : 0;
}

inline u32 expected_near(const Disk& d) {
    const auto prime = [](u32 n) {
        if (n < 2) return false;
        for (u32 f = 2; f*f <= n; ++f)
            if (n % f == 0) return false;
        return true;
    };
    u32 bits = 0;
    for (u32 x = 0; x <= 4; ++x) {
        for (u32 y = x; y <= 5; ++y) {
            const Point p{x,y};
            if (p.norm() > sq(d.radius)) continue;
            if (x ? prime(u32(p.norm())) : (y % 4 == 3 && prime(y))) bits |= near_bit(p);
        }
    }
    return bits;
}

struct Group {
    u64 size = 0;
    Point far;
    u32 near = 0;
    // >=0 points at another node, -1 means a live root. During compaction
    // -(new_id+2) names a root already copied to the next forest.
    std::int32_t parent = -1;
    u128 sum = 0;
    bool operator==(const Group&) const = default;
};

struct Census {
    u64 sites = 0, primes = 0, edges = 0, unions = 0, axis = 0, diagonal = 0;
    u64 sum_x = 0, sum_y = 0, moment = 0, collar = 0;
    u64 closed_groups = 0, closed_primes = 0;
    u128 sum = 0, closed_sum = 0;
    Group source{};

    void retire(const Group& g) {
        ++closed_groups;
        closed_primes += g.size;
        closed_sum += g.sum;
        if (g.near) {
            check((g.near & seed) && !source.size, "disconnected or repeated origin neighbor");
            source = g;
        }
    }
    void add(const Census& c) {
        sites += c.sites;
        primes += c.primes;
        edges += c.edges;
        unions += c.unions;
        axis += c.axis;
        diagonal += c.diagonal;
        sum_x += c.sum_x;
        sum_y += c.sum_y;
        moment += c.moment;  // This one checksum is intentionally modulo 2^64.
        collar += c.collar;
        closed_groups += c.closed_groups;
        closed_primes += c.closed_primes;
        sum += c.sum;
        closed_sum += c.closed_sum;
        if (c.source.size) {
            check(!source.size, "two retired sources");
            source = c.source;
        }
    }
    bool operator==(const Census&) const = default;
};

struct Hit { u32 y, id; };
struct Column {
    u32 x = 0;
    std::vector<Hit> hits;
};
using Cut = std::vector<Column>;

struct Piece {
    Strip strip{};
    Census totals{};
    Cut left, right;
    std::vector<Group> boundary;

    void balance() const {
        const auto& c = totals;
        check(c.sites == strip.sites && c.primes <= c.sites &&
              c.axis <= c.primes && c.diagonal <= c.primes && c.collar <= c.primes &&
              c.unions <= c.edges && c.edges <= c.primes * 60 &&
              c.unions <= c.primes && c.closed_groups <= c.closed_primes &&
              c.closed_primes <= c.primes && c.source.size <= c.closed_primes &&
              c.closed_groups + boundary.size() == c.primes - c.unions &&
              c.sum <= u128(c.primes) * sq(radius_cap) &&
              c.source.sum <= c.closed_sum && c.closed_sum <= c.sum,
              "inconsistent graph census");
        u64 remaining = c.primes - c.closed_primes;
        u128 residual = c.sum - c.closed_sum;
        for (const auto& g : boundary) {
            check(g.size > 0 && g.size <= remaining && g.sum <= residual &&
                  g.sum >= g.far.norm() && g.sum <= u128(g.size)*g.far.norm() &&
                  g.parent == -1,
                  "invalid boundary weight");
            remaining -= g.size;
            residual -= g.sum;
        }
        check(!remaining && !residual, "lost boundary population or sum");
    }
};

// Width of allowed vertical offset at horizontal displacement dx.
constexpr std::array<u32,reach+1> vertical = [] {
    std::array<u32,reach+1> v{};
    for (u32 dx = 0; dx <= reach; ++dx) v[dx] = isqrt(32 - sq(dx));
    return v;
}();

struct Forest {
    std::vector<Group> nodes, next;
    u32 root(u32 id) {
        while (nodes[id].parent >= 0) {
            const u32 p = u32(nodes[id].parent);
            if (nodes[p].parent >= 0) nodes[id].parent = nodes[p].parent;
            id = u32(nodes[id].parent);
        }
        return id;
    }

    void link(u32 a, u32 b, Census& c) {
        a = root(a);
        b = root(b);
        if (a == b) return;
        if (nodes[a].size < nodes[b].size) std::swap(a,b);
        Group& p = nodes[a];
        Group& q = nodes[b];
        ++c.unions;
        q.parent = std::int32_t(a);
        p.size += q.size;
        p.near |= q.near;
        p.sum += q.sum;
        extend(p.far,q.far);
    }

    // For each y in the right column process exactly its allowed interval
    // in the earlier column. Consecutive sites in one vertical run already
    // share a node, but all their distinct edges count.
    void between(const Column& a, const Column& b, Census& c) {
        const u32 dx = b.x - a.x;
        if (dx > reach) return;
        const u32 r = vertical[dx];
        std::size_t first = 0;
        for (Hit v : b.hits) {
            while (first < a.hits.size() && a.hits[first].y + r < v.y) ++first;
            u32 last = UINT32_MAX;
            for (std::size_t j = first; j < a.hits.size() && a.hits[j].y <= v.y + r; ++j) {
                ++c.edges;
                const u32 id = a.hits[j].id;
                if (id != last) link(id, v.id, c);
                last = id;
            }
        }
    }

    // This is called only between columns, once for every live contact.
    // No union may occur during this pass. All copies of a root receive
    // the same new id. Uncopied roots have no possible future neighbor.
    template<class Visit> void compact(Census& totals, Visit visit) {
        next.clear();
        visit([&](u32& id) {
            Group& g = nodes[root(id)];
            if (g.parent == -1) {
                next.push_back(g);
                g.parent = -std::int32_t(next.size()) - 1;
            }
            id = u32(-g.parent - 2);
        });
        for (const auto& g : nodes)
            if (g.parent == -1) totals.retire(g);
        nodes.swap(next);
    }
};

template<class Keep> void retain(Cut& cut, Keep& keep) {
    for (auto& col : cut)
        for (auto& h : col.hits) keep(h.id);
}

struct Scanner {
    const Disk& disk;
    Sieve sieve;
    Forest f;
    std::array<Column,reach+1> recent;
    std::vector<u32> ys, anchors;
    u32 peak_nodes = 0;

    explicit Scanner(const Disk& d) : disk(d), sieve(d.radius) {}

    void column(Column& col, Census& c) {
        const u32 x = col.x, hi = disk.high(x);
        sieve.column(x, x, hi, ys);
        c.sites += hi - x + 1;
        c.primes += ys.size();
        if (!x) c.axis += ys.size();
        col.hits.clear();
        col.hits.reserve(ys.size());
        const u64 xx = sq(x);
        std::size_t first = 0;
        for (const u32 y : ys) {
            check(y >= x && y <= hi && (col.hits.empty() || col.hits.back().y < y),
                  "column outside disk or out of order");
            const Point p{x,y};
            const u64 yy = sq(y);
            const u32 mask = near_bit(p);
            c.diagonal += x == y;
            c.collar += xx + yy >= disk.outer;
            c.sum_x += x;
            c.sum_y += y;
            c.sum += xx + yy;
            c.moment += (xx + 1) * (yy + 1);

            while (first < col.hits.size() && col.hits[first].y + reach < y) ++first;
            c.edges += col.hits.size() - first;
            // A run of successive gaps <=5 is connected. At each step
            // count every vertical edge but add the point to the run once.
            u32 id;
            if (first == col.hits.size()) {
                check(f.nodes.size() < node_cap, "sweep node cap exceeded");
                id = u32(f.nodes.size());
                f.nodes.push_back({1, p, mask, -1, xx + yy});
            } else {
                ++c.unions;
                id = col.hits.back().id;
                Group& g = f.nodes[id];
                ++g.size;
                g.near |= mask;
                g.sum += xx + yy;
                g.far = p;
            }
            col.hits.push_back({y,id});
        }
    }

    // The left cut remains fixed for the life of a strip. Only update
    // one representative per left class while processing the middle.
    void freeze_left(Cut& left) {
        anchors.clear();
        std::vector<u32> label(f.nodes.size(), UINT32_MAX);
        for (auto& col : left) {
            for (auto& h : col.hits) {
                const u32 id = f.root(h.id);
                if (label[id] == UINT32_MAX) {
                    label[id] = u32(anchors.size());
                    anchors.push_back(id);
                }
                h.id = label[id];
            }
        }
    }

    template<class Observe> Piece scan(Strip strip, Observe observe) {
        check(strip.begin < strip.end && strip.end <= disk.end &&
              (strip.end - strip.begin >= 2*reach ||
               (!strip.begin && strip.end == disk.end)), "invalid strip");
        Piece p;
        p.strip = strip;
        peak_nodes = 0;
        f.nodes.clear();
        anchors.clear();
        for (auto& col : recent) col.hits.clear();
        for (u32 x = strip.begin; x < strip.end; ++x) {
            auto& now = recent[x % recent.size()];
            now.x = x;
            column(now, p.totals);
            for (u32 dx = 1; dx <= std::min(x - strip.begin, reach); ++dx)
                f.between(recent[(x-dx) % recent.size()], now, p.totals);
            peak_nodes = std::max(peak_nodes,u32(f.nodes.size()));

            const u32 done = x - strip.begin + 1;
            if (strip.begin && done <= reach) {
                p.left.push_back(now);
                if (done == reach) freeze_left(p.left);
            }
            if (x + 1 < strip.end && (done % 10 == 0 || f.nodes.size() > node_cap/2)) {
                // No compaction before the first five columns have frozen.
                check(done >= reach, "left interface exceeds the sweep capacity");
                f.compact(p.totals, [&](auto keep) {
                    for (u32& id : anchors) keep(id);
                    for (auto& col : recent)
                        if (col.x + reach > x)
                            for (auto& h : col.hits) keep(h.id);
                });
            }
            observe(x + 1, p.totals);
        }
        for (auto& col : p.left)
            for (auto& h : col.hits) h.id = anchors[h.id];
        if (strip.end < disk.end)
            for (u32 x = strip.end - reach; x < strip.end; ++x)
                p.right.push_back(std::move(recent[x % recent.size()]));
        f.compact(p.totals, [&](auto keep) {
            retain(p.left,keep);
            retain(p.right,keep);
        });
        p.boundary.swap(f.nodes);
        p.balance();
        return p;
    }
};

// Merge in increasing x. Once an internal seam has been joined, every
// remaining contact is on the new right cut. Neither side overlaps in x.
inline void absorb(Piece& prefix, Piece part) {
    check(prefix.strip.end == part.strip.begin && part.strip.begin &&
          prefix.right.size() == reach && part.left.size() == reach,
          "nonconsecutive strips");
    check(prefix.boundary.size() + part.boundary.size() <= node_cap,
          "merge node cap exceeded");
    prefix.strip.end = part.strip.end;
    prefix.strip.sites += part.strip.sites;
    prefix.totals.add(part.totals);

    Forest f;
    f.nodes = std::move(prefix.boundary);
    const u32 offset = u32(f.nodes.size());
    f.nodes.insert(f.nodes.end(), part.boundary.begin(), part.boundary.end());
    for (Cut* cut : {&part.left,&part.right})
        for (auto& col : *cut)
            for (auto& h : col.hits) h.id += offset;
    for (const auto& a : prefix.right)
        for (const auto& b : part.left) f.between(a, b, prefix.totals);
    prefix.right = std::move(part.right);
    f.compact(prefix.totals, [&](auto keep) { retain(prefix.right,keep); });
    prefix.boundary.swap(f.nodes);
    prefix.balance();
}

inline void complete(const Disk& d, const Piece& p) {
    p.balance();
    const auto& c = p.totals;
    check(!p.strip.begin && p.strip.end == d.end && p.left.empty() && p.right.empty() &&
          p.boundary.empty() && c.closed_primes == c.primes && c.diagonal == 1 &&
          c.source.size > 0 && c.source.near == expected_near(d),
          "incomplete disk or incorrect origin component");
}

}  // namespace whole32
