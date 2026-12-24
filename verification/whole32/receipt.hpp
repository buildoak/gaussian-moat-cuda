#pragma once

#include <chrono>
#include <filesystem>
#include <fstream>
#include <string>
#include <string_view>

#include "graph.hpp"
#include "sha256.hpp"

#ifndef WHOLE32_SOURCE_SHA
#error "Build with build.sh to bind the source digest to the checkpoints"
#endif

namespace whole32::receipt {
namespace fs = std::filesystem;

using Bytes = std::vector<std::uint8_t>;
constexpr std::string_view magic = "GMWHL321";
constexpr std::string_view source = WHOLE32_SOURCE_SHA;
static_assert(source.size() == 64);
constexpr std::size_t limit = 64u * 1024u * 1024u;

inline std::string hex(const seam_hash::Digest& d) {
    constexpr char digits[] = "0123456789abcdef";
    std::string out;
    for (const auto b : d) {
        out.push_back(digits[b >> 4]);
        out.push_back(digits[b & 15]);
    }
    return out;
}

// Byte order, length and integer encoding are independent of the compiler.
// Variable integers use one to thirteen little-endian base-128 groups.
struct Writer {
    Bytes bytes;
    void fixed(u128 n, unsigned width) {
        for (unsigned i = 0; i < width; ++i) {
            bytes.push_back(std::uint8_t(n));
            n >>= 8;
        }
        check(!n, "field exceeds checkpoint width");
    }
    void var(u128 n) {
        while (n >= 128) {
            bytes.push_back(std::uint8_t(n) | 0x80);
            n >>= 7;
        }
        bytes.push_back(std::uint8_t(n));
    }
};

struct Reader {
    const Bytes& bytes;
    std::size_t pos = 0;
    std::uint8_t byte() {
        check(pos < bytes.size(), "short checkpoint");
        return bytes[pos++];
    }
    u128 fixed(unsigned width) {
        u128 n = 0;
        for (unsigned i = 0; i < width; ++i) n |= u128(byte()) << (8*i);
        return n;
    }
    void text(std::string_view expected) {
        for (char b : expected)
            check(byte() == std::uint8_t(b), "different format or source");
    }
    template<class T> T var(T max) {
        u128 n = 0;
        for (unsigned i = 0; i < 13; ++i) {
            const auto b = byte();
            n |= u128(b & 127) << (7*i);
            if (b < 128) {
                check((i == 0 || b) && n <= max, "invalid compact integer");
                return T(n);
            }
        }
        throw std::runtime_error("oversized compact integer");
    }
};

inline void write_totals(Writer& w, const Census& c) {
    for (u64 n : {c.sites,c.primes,c.edges,c.unions,c.axis,c.diagonal,
                  c.sum_x,c.sum_y,c.moment,c.collar,c.closed_groups,c.closed_primes})
        w.fixed(n,8);
    w.fixed(c.sum,16);
    w.fixed(c.closed_sum,16);
    w.fixed(c.source.size,8);
    w.fixed(c.source.sum,16);
    for (u32 n : {c.source.far.x,c.source.far.y,c.source.near}) w.fixed(n,4);
}

inline Census read_totals(Reader& r) {
    Census c;
    for (u64* n : {&c.sites,&c.primes,&c.edges,&c.unions,&c.axis,&c.diagonal,
                   &c.sum_x,&c.sum_y,&c.moment,&c.collar,&c.closed_groups,&c.closed_primes})
        *n = u64(r.fixed(8));
    c.sum = r.fixed(16);
    c.closed_sum = r.fixed(16);
    c.source.size = u64(r.fixed(8));
    c.source.sum = r.fixed(16);
    for (u32* n : {&c.source.far.x,&c.source.far.y,&c.source.near}) *n = u32(r.fixed(4));
    return c;
}

// Group ids are assigned at the first retained site in (x,y) order.
// Recompute the contribution of the boundary sites before writing or
// reading the weight of the hidden interior.
inline void observe(std::vector<Group>& visible, Point p, u32 id) {
    check(id <= visible.size() && id < node_cap, "noncanonical boundary id");
    if (id == visible.size()) visible.emplace_back();
    auto& g = visible[id];
    ++g.size;
    g.sum += p.norm();
    g.near |= near_bit(p);
    extend(g.far,p);
}

inline Bytes encode(const Disk& d, u32 parts, u32 index, const Piece& p) {
    p.balance();
    Writer w;
    for (auto s : {magic,source})
        for (char b : s) w.bytes.push_back(std::uint8_t(b));
    for (u32 n : {d.radius,parts,index,p.strip.begin,p.strip.end}) w.fixed(n,4);
    write_totals(w,p.totals);
    std::vector<Group> visible;
    for (auto cut : {&p.left,&p.right}) {
        for (const auto& col : *cut) {
            w.fixed(col.hits.size(),4);
            u32 y = 0;
            for (const auto& h : col.hits) {
                w.var(h.y - y);
                w.var(h.id);
                y = h.y;
                observe(visible,{col.x,y},h.id);
            }
        }
    }
    check(visible.size() == p.boundary.size(), "unreferenced label");
    for (std::size_t j = 0; j < visible.size(); ++j) {
        const auto& a = visible[j];
        const auto& b = p.boundary[j];
        check(b.size >= a.size && b.sum >= a.sum, "negative interior weight");
        w.var(b.size - a.size);
        if (b.size != a.size) {
            w.var(b.sum - a.sum);
            w.var(b.far.x);
            w.var(b.far.y);
            w.var(b.near);
        } else {
            check(a == b, "inconsistent exposed group");
        }
    }
    check(w.bytes.size() + 32 <= limit, "checkpoint exceeds byte limit");
    return std::move(w.bytes);
}

// No interior equivalence can separate a pair that is directly adjacent
// on a retained cut. Test all such forced connections and count their edges.
inline u64 forced(const Column& a, const Column& b) {
    if (b.x - a.x > reach) return 0;
    const u32 dy = vertical[b.x - a.x];
    u64 count = 0;
    std::size_t first = 0;
    for (const auto& v : b.hits) {
        while (first < a.hits.size() && a.hits[first].y + dy < v.y) ++first;
        for (std::size_t k = first; k < a.hits.size() && a.hits[k].y <= v.y + dy; ++k) {
            const auto& u = a.hits[k];
            if (a.x == b.x && u.y >= v.y) break;
            check(u.id == v.id, "forced edge split across boundary groups");
            ++count;
        }
    }
    return count;
}

inline void validate(const Disk& d, const Piece& p) {
    p.balance();
    const auto& c = p.totals;
    const auto s = p.strip;
    const u32 expected = s.begin ? 0 : expected_near(d);
    u32 found = 0;
    const auto group = [&](const Group& g) {
        const Point pt = g.far;
        check(g.size && pt.x >= s.begin && pt.x < s.end && pt.x <= pt.y &&
              pt.y <= d.high(pt.x) && g.sum >= pt.norm() && g.sum <= u128(g.size)*pt.norm(),
              "invalid group extent");
        if (g.near) {
            check(!found && g.near == expected && u32(std::popcount(g.near)) <= g.size,
                  "wrong origin mask");
            found = g.near;
        }
        // Except for 1+i, each squared norm is 1 modulo 4, on the axis too.
        check((g.sum & 3) == ((g.size + bool(g.near)) & 3),
              "inconsistent group norm residue");
    };
    if (c.source.size) {
        check(c.source.near != 0 && c.closed_groups != 0, "unseeded closed source");
        group(c.source);
    } else check(c.source == Group{}, "phantom closed source");
    for (const auto& g : p.boundary) group(g);
    check(found == expected && c.diagonal == u64(!s.begin) &&
          (!s.begin || !c.axis) && c.axis <= d.radius &&
          c.sum <= u128(c.primes)*sq(d.radius) &&
          (c.sum & 3) == ((c.primes + !s.begin) & 3) &&
          c.sum_x <= c.primes*(s.end - 1) && c.sum_y <= c.primes*d.radius &&
          c.sum_x <= c.sum_y && c.closed_sum <= u128(c.closed_primes)*sq(d.radius) &&
          (c.closed_sum & 3) == ((c.closed_primes + bool(c.source.near)) & 3) &&
          bool(c.closed_groups) == bool(c.closed_primes), "incorrect checkpoint totals");
    std::vector<const Column*> cols;
    for (auto cut : {&p.left,&p.right})
        for (const auto& col : *cut) cols.push_back(&col);
    u64 edges = 0;
    for (std::size_t i = 0; i < cols.size(); ++i)
        for (std::size_t j = 0; j <= i; ++j) edges += forced(*cols[j],*cols[i]);
    check(edges <= c.edges, "more edges on cuts than in strip");
}

inline Piece decode(const Bytes& bytes, const Disk& d, u32 parts, u32 index,
                    Strip strip, Sieve& sieve) {
    Reader r{bytes};
    r.text(magic);
    r.text(source);
    for (u32 n : {d.radius,parts,index,strip.begin,strip.end})
        check(r.fixed(4) == n, "wrong strip identity");
    Piece p;
    p.strip = strip;
    p.totals = read_totals(r);
    std::vector<u32> ys;
    const auto read_cut = [&](Cut& cut, u32 start) {
        for (u32 x = start; x < start + reach; ++x) {
            sieve.column(x,x,d.high(x),ys);
            check(r.fixed(4) == ys.size(), "cut population differs from sieve");
            auto& col = cut.emplace_back();
            col.x = x;
            col.hits.reserve(ys.size());
            u32 prev = 0;
            for (u32 y : ys) {
                check(r.var(d.radius) == y - prev, "cut ordinate differs from sieve");
                const u32 id = r.var(node_cap - 1);
                observe(p.boundary,{x,y},id);
                col.hits.push_back({y,id});
                prev = y;
            }
        }
    };
    if (strip.begin) read_cut(p.left,strip.begin);
    if (strip.end != d.end) read_cut(p.right,strip.end - reach);
    for (auto& g : p.boundary) {
        const u64 extra = r.var(strip.sites);
        if (!extra) continue;
        const u128 residual = r.var(u128(extra)*sq(d.radius));
        const Point q{r.var(d.radius),r.var(d.radius)};
        const u32 mask = r.var(UINT32_MAX);
        Point high = g.far;
        extend(high,q);
        check(high == q && (mask & g.near) == g.near && residual >= 2*extra &&
              residual <= u128(extra)*q.norm(), "inconsistent interior weight");
        if (q != g.far) {
            // An unseen maximum must be an interior site of this strip.
            check((!strip.begin || q.x >= strip.begin + reach) &&
                  (strip.end == d.end || q.x + reach < strip.end) &&
                  residual >= q.norm(), "impossible interior maximum");
        }
        g.size += extra;
        g.sum += residual;
        g.far = q;
        g.near = mask;
    }
    check(r.pos == bytes.size(), "checkpoint has trailing data");
    validate(d,p);
    return p;
}

inline fs::path path(const fs::path& dir, u32 index) {
    return dir / ("strip-" + std::to_string(index) + ".cut");
}

inline void publish(const fs::path& dest, const Bytes& bytes) {
    const auto stamp = std::chrono::steady_clock::now().time_since_epoch().count();
    const fs::path pending(dest.string() + ".pending-" + std::to_string(stamp));
    check(fs::create_directory(pending), "failed to create fresh pending directory");
    const fs::path file = pending / "payload";
    const auto digest = seam_hash::digest(bytes);
    {
        std::ofstream out;
        out.exceptions(std::ios::badbit | std::ios::failbit);
        out.open(file,std::ios::binary);
        out.write(reinterpret_cast<const char*>(bytes.data()),std::streamsize(bytes.size()));
        out.write(reinterpret_cast<const char*>(digest.data()),std::streamsize(digest.size()));
        out.close();
    }
    // An incomplete file never occupies the receipt name. A concurrent
    // writer cannot replace an existing receipt.
    fs::create_hard_link(file,dest);
    fs::remove(file);
    fs::remove(pending);
}

inline Bytes read(const fs::path& file) {
    check(fs::is_regular_file(fs::symlink_status(file)), "receipt missing or not a plain file");
    const auto size = fs::file_size(file);
    check(size >= 32 && size <= limit, "bad checkpoint length");
    Bytes bytes(size - 32);
    std::ifstream in;
    in.exceptions(std::ios::badbit | std::ios::failbit);
    in.open(file,std::ios::binary);
    in.read(reinterpret_cast<char*>(bytes.data()),std::streamsize(bytes.size()));
    seam_hash::Digest digest{};
    in.read(reinterpret_cast<char*>(digest.data()),std::streamsize(digest.size()));
    check(in.peek() == std::char_traits<char>::eof() && seam_hash::digest(bytes) == digest,
          "incorrect checkpoint digest");
    return bytes;
}

}  // namespace whole32::receipt
