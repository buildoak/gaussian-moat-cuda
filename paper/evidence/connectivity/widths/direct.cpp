// Private K=36 direct-coordinate prime sweep, adapted from direct-annulus.
// Exact starts only. Slab and global seams retain an inner multiplicity.
// Aggregate each root exactly once when no retained cut sees it.
#include <map>
#include <algorithm>
#include <cerrno>
#include <cstdio>
#include <fcntl.h>
#include <fstream>
#include <unistd.h>
#include "sha256.hpp"
#ifndef DIRECT_SOURCE_SHA
#define DIRECT_SOURCE_SHA ""
#endif
#include <array>
#include <charconv>
#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <cstdlib>
#include <exception>
#include <iomanip>
#include <iostream>
#include <limits>
#include <mutex>
#include <stdexcept>
#include <string>
#include <thread>
#include <utility>
#include <vector>
#if defined(__unix__) || defined(__APPLE__)
#include <sys/resource.h>
#endif

#ifndef DIRECT_SQ
#define DIRECT_SQ 36
#endif
#ifndef DIRECT_LANES
#define DIRECT_LANES 8
#endif

namespace direct {
static constexpr std::uint32_t k_sq = DIRECT_SQ;
static_assert(k_sq == 36);
static_assert(DIRECT_LANES >= 1 && DIRECT_LANES <= 32, "invalid batch size");
using u8 = std::uint8_t;
using u32 = std::uint32_t;
using u64 = std::uint64_t;
using wide = __uint128_t;
using Clock = std::chrono::steady_clock;

constexpr u32 radius_cap = k_sq == 36 ? 100000000 : 1000000000;
constexpr u32 width_cap = k_sq == 36 ? 65536 : 262144;
constexpr u32 node_cap = 1u << 21;
constexpr u32 unset = UINT32_MAX;
constexpr u32 reach = 6;

static void require(bool ok, const std::string& msg) {
    if (!ok) throw std::runtime_error(msg);
}

static constexpr u64 sq(u32 n) { return u64(n) * n; }
static u32 isqrt(u64 n) {
    // All arguments are at most radius_cap^2.
    u32 a = 0, b = radius_cap + 1;
    while (b > a + 1) {
        const u32 m = a + (b-a)/2;
        if (sq(m) <= n) a = m; else b = m;
    }
    return a;
}
static u32 ceil_root(u64 n) {
    const u32 r = isqrt(n);
    return r + (sq(r) != n);
}
static u64 radial_term(u32 r) {
    if constexpr (k_sq == 36) return 12ULL*r;
    // Floor of 2*r*sqrt(K), via binary search in 128 bits.
    const wide target = wide(4)*k_sq*sq(r);
    u64 low=0, high=14ULL*r+1;
    while (high>low+1) {
        const u64 mid=low+(high-low)/2;
        if (wide(mid)*mid <= target) low=mid; else high=mid;
    }
    return low;
}
static u64 inner_limit(u32 r) {return sq(r)+k_sq+radial_term(r);}
static u64 outer_limit(u32 r) {return sq(r)+k_sq-radial_term(r);}

struct Point {
    u32 x = 0, y = 0;
    u64 norm() const { return sq(x) + sq(y); }
};
static void extend(Point& best, Point p) {
    // Maximize norm, then prefer the lexicographically smallest coordinate.
    const u64 a = best.norm(), b = p.norm();
    if (a < b || (a == b && (p.x < best.x || (p.x == best.x && p.y < best.y))))
        best = p;
}

struct Config {
    u32 inner = 0, outer = 0, begin = 0, end = unset;
    u32 cutoff = 4096, width = k_sq == 36 ? 512 : 32, jobs = 1, progress = 0;
    std::vector<u32> nested;
    std::string save;
    std::vector<std::string> merge;
    u32 chunks=0, chunk=unset;
    u32 full_end() const { return isqrt(sq(outer) / 2) + 1; }
    u32 divisor_limit() const { return u32(std::min<u64>(cutoff,sq(inner)-1)); }
    bool full() const { return begin == 0 && end == full_end(); }
    void validate() {
        require(inner >= 1 && outer <= radius_cap && outer > inner && outer-inner > 12,
                "require 1 <= inner < outer <= radius cap and outer - inner > 12");
        require(outer-inner <= width_cap, "width exceeds the bounded sweep domain");
        require(width >= reach && width <= 4096, "slab must be in [6,4096]");
        require(cutoff <= 1000000, "cutoff must be <= 1000000");
        require(jobs >= 1 && jobs <= 4, "jobs must be in [1,4]");
        if (chunks || chunk!=unset) {
            require(chunks>=1 && chunks<=4096 && chunk<chunks, "invalid zero-based chunk");
            require(begin==0 && end==unset && merge.empty() && !save.empty(),
                    "chunk requires --save and no explicit x range or merge");
            const u64 n=full_end();
            begin=u32(n*chunk/chunks);
            end=u32(n*(chunk+1)/chunks);
        }
        if (end == unset) end = full_end();
        require(begin < end && end <= full_end() && end-begin >= reach,
                "x interval must be half-open, in range and at least six columns");
        nested.push_back(outer);
        std::sort(nested.begin(),nested.end());
        nested.erase(std::unique(nested.begin(),nested.end()),nested.end());
        for (u32 r : nested)
            require(r > inner+12 && r <= outer, "nested outer must be in (inner+12,outer]");
    }
};


// Each source component contributes to the bucket floor(sqrt(maximum norm)).
// Exact reachability for any smaller nested annulus follows by truncating a
// path at its first hit on the target collar. Component counts transfer only
// if no start-connected point is removed when truncating the graph.
struct Bin {
    u64 components=0,starts=0,largest=0;
    void add(Bin b) {components+=b.components; starts+=b.starts; largest=std::max(largest,b.largest);}
};
struct Stats {
    std::map<u32,Bin> closed;
    u64 mr7=0;
    void retire(Point p,u64 m) {
        if(m) closed[isqrt(p.norm())].add({1,m,m});
    }
    u64 lattice = 0, odd = 0, tested = 0, axis = 0, diagonal = 0;
    u64 vertices = 0, inner = 0, outer = 0, edges = 0, unions = 0;
    wide sum_x = 0, sum_y = 0;
    u64 moment = 0;
    Point best{};
    void add(const Stats& s) {
        for (auto& [r,b] : s.closed) closed[r].add(b);
        mr7+=s.mr7;
        lattice += s.lattice; odd += s.odd; tested += s.tested;
        axis += s.axis; diagonal += s.diagonal; vertices += s.vertices;
        inner += s.inner; outer += s.outer; edges += s.edges; unions += s.unions;
        sum_x += s.sum_x; sum_y += s.sum_y; moment += s.moment;
        extend(best,s.best);
    }
};

// Binary powering with base 2 in Montgomery form. m odd, 3 <= m < 2^60.
// Each lane always represents (2^prefix * 2^64) mod m in [0,2m).
// Unsigned wraparound below is intentional, all inverses are modulo 2^64.
template<unsigned L>
static inline void fermat_batch(const u64* values, bool* passes) {
    u64 m[L], inv[L], one[L], z[L], mask = 0;
    for (unsigned j=0; j<L; ++j) {
        m[j] = values[j];
        mask |= m[j]-1;
        u64 a = m[j];  // a*m = 1 mod 8 for every odd m
        for (int k=0; k<5; ++k) a *= 2 - a*m[j];
        inv[j] = a;
        one[j] = (u64(0)-m[j]) % m[j];
        z[j] = one[j];
    }
    for (int bit=63-__builtin_clzll(mask); bit>=0; --bit) {
        for (unsigned j=0; j<L; ++j) {
            const unsigned shift = unsigned(((m[j]-1) >> bit) & 1);
            const wide t = wide(z[j]) * (z[j] << shift);
            const u64 q = u64(t) * inv[j];
            // t-q*m is a multiple of R=2^64. Its absolute value is <m*R
            // since t<8*m^2<m*R and q<R. The low words cancel exactly.
            z[j] = m[j] + u64(t >> 64) - u64((wide(q) * m[j]) >> 64);
        }
    }
    for (unsigned j=0; j<L; ++j)
        passes[j] = (z[j] == one[j] || z[j] == one[j]+m[j]);
}


// Same seven fixed bases as thresholds/walk.cpp, evaluated in parallel
// across bases. No FJ table. Input is odd, 3..10^16 and known Fermat-pass.
// R=2^64. mont(a,b) ≡ ab/R, in [0,2n) even with both inputs in [0,2n).
// a*b/R < n since 4*n < R, and (a*b - q*n) has zero low word.
struct Strong7 {
    u64 n,inv,one;
    explicit Strong7(u64 m):n(m),inv(m),one((u64(0)-m)%m) {
       for(int j=0;j<5;++j) inv*=2-n*inv;
    }
    inline u64 mont(u64 a,u64 b) const {
       const wide t=wide(a)*b;
       const u64 q=u64(t)*inv;
       return n+u64(t>>64)-u64((wide(q)*n)>>64);
    }
    bool prime() const {
       constexpr u64 bases[] = {2,325,9375,28178,450775,9780504,1795265022};
       const int s=__builtin_ctzll(n-1);
       const u64 d=(n-1)>>s;
       const u64 rr=u64((wide(one)*one)%n);
       u64 a[7],z[7];
       // The largest base fits below R. Multiply it by a canonical rr < n.
       for(unsigned j=0;j<7;++j) z[j]=a[j]=mont(bases[j],rr);
       for(int bit=62-__builtin_clzll(d);bit>=0;--bit) {
          for(unsigned j=0;j<7;++j) z[j]=mont(z[j],z[j]);
          if((d>>bit)&1)
             for(unsigned j=0;j<7;++j) z[j]=mont(z[j],a[j]);
       }
       const u64 minus=n-one;
       for(unsigned j=0;j<7;++j) {
          auto x=z[j];
          if (x>=n) x-=n;
          if(x==one || x==minus) continue;
          if(x==0 && bases[j]%n==0) continue;
          int k=1;
          for(;k<s;++k) {
              x=mont(x,x);
              if(x>=n)x-=n;
              if(x==minus)break;
          }
          if(k==s)return false;
       }
       return true;
    }
};

static u32 pow_mod(u32 a, u32 k, u32 p) {
    u64 r = 1;
    for (; k; k >>= 1) {
        if (k & 1) r = r * a % p;
        a = u32(sq(a) % p);
    }
    return u32(r);
}

struct Sieve {
    struct Strike { u32 p, root; };
    std::vector<u32> primes;
    std::vector<Strike> split;
    std::vector<u32> inert;
    explicit Sieve(const Config& c) {
        const u32 limit = std::max(c.divisor_limit(), isqrt(c.outer));
        std::vector<u8> composite(limit+1,0);
        for (u32 p=2; p<=limit; ++p) {
            if (composite[p]) continue;
            primes.push_back(p);
            if (sq(p)<=limit) for (u32 j=p*p; j<=limit; j+=p) composite[j]=1;
            if (p==2 || p>c.divisor_limit()) continue;
            if (p%4==3) {
                inert.push_back(p);
                continue;
            }
            u32 t = 0;
            for (u32 a=2; a<p; ++a) {
                t = pow_mod(a,(p-1)/4,p);
                if (sq(t)%p == p-1) break;
            }
            require(sq(t)%p == p-1, "no square root of minus one for split prime");
            split.push_back({p,t});
        }
    }
    bool axis_prime(u32 y) const {
        if ((y & 3) != 3) return false;
        for (u32 p : primes) {
            if (sq(p)>y) break;
            if (y%p == 0) return false;
        }
        return true;
    }
    // Coordinates in this column have y = start + 2*i.
    static void remove(u8* live, u32 len, u32 p, u32 start_mod, u32 residue) {
        u32 r = (residue >= start_mod ? residue : residue+p) - start_mod;
        if (r & 1) r += p;
        for (u32 i=r/2; i<len; i+=p) live[i]=0;
    }
    void strike(u32 x, u32 start, std::vector<u8>& live) const {
        const u32 len = u32(live.size());
        for (const auto s : split) {
            const u32 p=s.p;
            const u32 a = start % p;
            const u32 r = u32((u64(x)*s.root)%p);
            remove(live.data(),len,p,a,r);
            if (r) remove(live.data(),len,p,a,p-r);
        }
        for (const u32 p : inert)
            if (x%p == 0) remove(live.data(),len,p,start%p,0);
    }
};

struct Node {
    u32 parent;
    Point far;
    u32 label = unset;
    u8 rank = 0;
    u64 inner = 0;
};
struct RootData { Point far; u64 inner; };
struct Hit { u32 y, id; };
struct Column {
    u32 x = 0;
    std::vector<Hit> hits;
};
using Cut = std::array<Column,reach>;

struct Forest {
    std::vector<Node> nodes;
    u32 insert(RootData r) {
        if (nodes.size() >= node_cap)
            throw std::runtime_error("node capacity reached; reduce --slab and repeat");
        const auto id = u32(nodes.size());
        nodes.push_back({id,r.far,unset,0,r.inner});
        return id;
    }
    u32 find(u32 i) {
        while (nodes[i].parent != i) {
            nodes[i].parent = nodes[nodes[i].parent].parent;
            i = nodes[i].parent;
        }
        return i;
    }
    void link(u32 i, u32 j, Stats& s) {
        ++s.edges;
        i=find(i); j=find(j);
        if (i==j) return;
        ++s.unions;
        if (nodes[i].rank < nodes[j].rank) std::swap(i,j);
        auto& r = nodes[i];
        auto& t = nodes[j];
        t.parent=i;
        if (r.rank == t.rank) ++r.rank;
        extend(r.far,t.far);
        r.inner += t.inner;
        if (r.inner) extend(s.best,r.far);
    }
    void between(const Column& a, const Column& b, Stats& s) {
        const u32 dx = b.x-a.x;
        if (dx > reach) return;
        // dy[dx] = floor(sqrt(K-dx^2)). Both columns are sorted by y.
        static constexpr std::array<u32,reach+1> dy = [] {
            std::array<u32,reach+1> table{};
            for (u32 i=0; i<=reach; ++i)
                while (sq(i)+sq(table[i]+1)<=k_sq) ++table[i];
            return table;
        }();
        const u32 d = dy[dx];
        std::size_t lo=0;
        for (const Hit v : b.hits) {
            while (lo<a.hits.size() && a.hits[lo].y+d<v.y) ++lo;
            for (std::size_t j=lo; j<a.hits.size() && a.hits[j].y<=v.y+d; ++j)
                link(a.hits[j].id,v.id,s);
        }
    }
    void retire(Stats& s) const {
        for(u32 i=0;i<nodes.size();++i) {
            const auto& v=nodes[i];
            if(v.parent==i && v.label==unset && v.inner) s.retire(v.far,v.inner);
        }
    }
    void export_cut(Cut& cut, std::vector<RootData>& out) {
        for (Column& c : cut) {
            for (Hit& h : c.hits) {
                Node& root = nodes[find(h.id)];
                if (root.label == unset) {
                    root.label=u32(out.size());
                    out.push_back({root.far,root.inner});
                }
                h.id=root.label;
            }
        }
    }
};

struct Piece {
    Stats s;
    Cut left, right;
    std::vector<RootData> boundary;
};
struct Worker {
    const Config& c;
    const Sieve& sieve;
    Forest f;
    std::array<Column,reach+1> recent;
    std::vector<u8> live;
    explicit Worker(const Config& cfg, const Sieve& sieve_) : c(cfg), sieve(sieve_) {}
    void scan(Column& col, Stats& stats) {
        const u32 x=col.x;
        const u64 x2 = sq(x);
        const u32 lo = std::max(x, x>=c.inner ? 0u : ceil_root(sq(c.inner)-x2));
        const u32 hi = isqrt(sq(c.outer)-x2);
        if (lo>hi) return;
        stats.lattice += hi-lo+1;
        const u64 in_mark = inner_limit(c.inner), out_mark = outer_limit(c.outer);
        auto keep = [&](u32 y) {
            const Point p{x,y};
            const bool inner = p.norm() <= in_mark;
            const u32 id = f.insert({p,inner});
            if (inner) extend(stats.best,p);
            ++stats.vertices;
            stats.inner += inner;
            stats.outer += (p.norm() >= out_mark);
            stats.sum_x += x;
            stats.sum_y += y;
            stats.moment += (x2+1) * (sq(y)+1); // modulo 2^64
            for (auto it=col.hits.rbegin(); it!=col.hits.rend() && it->y+reach>=y; ++it)
                f.link(it->id,id,stats);
            col.hits.push_back({y,id});
        };
        if (!x) {
            for (u32 y=lo; y<=hi; ++y)
                if (sieve.axis_prime(y)) { keep(y); ++stats.axis; }
            return;
        }
        if (x==1 && lo<=1 && hi>=1) { keep(1); ++stats.diagonal; }
        const u32 first = lo + ((x^lo^1u)&1u);
        if (first>hi) return;
        const u32 len = (hi-first)/2+1;
        stats.odd += len;
        live.assign(len,1);
        sieve.strike(x,first,live);
        constexpr unsigned lanes = DIRECT_LANES;
        u64 vals[lanes];
        u32 ys[lanes];
        bool passes[lanes];
        unsigned used=0;
        for (u32 i=0; i<len; ++i) {
            if (!live[i]) continue;
            ++stats.tested;
            const u32 y=first+2*i;
            vals[used] = x2 + sq(y);
            ys[used++] = y;
            if (used==lanes) {
                fermat_batch<lanes>(vals,passes);
                for (unsigned j=0; j<lanes; ++j) if (passes[j]) { ++stats.mr7; if(Strong7(vals[j]).prime()) keep(ys[j]); }
                used=0;
            }
        }
        for (unsigned j=0; j<used; ++j) {
            fermat_batch<1>(&vals[j],passes);
            if (passes[0]) { ++stats.mr7; if(Strong7(vals[j]).prime()) keep(ys[j]); }
        }
    }
    Piece run(u32 begin, u32 end) {
        Piece p{};
        f.nodes.clear();
        for (u32 x=begin; x<end; ++x) {
            Column& col=recent[x%recent.size()];
            col.x=x;
            col.hits.clear();
            scan(col,p.s);
            for (u32 dx=1; dx<=std::min(reach,x-begin); ++dx)
                f.between(recent[(x-dx)%recent.size()],col,p.s);
            if (x-begin<reach) p.left[x-begin]=col;
            if (end-x<=reach) p.right[reach-(end-x)]=col;
        }
        // Every inner singleton and every inner-containing union has already
        // contributed to best, including components meeting neither cut.
        f.export_cut(p.left,p.boundary);
        f.export_cut(p.right,p.boundary);
        f.retire(p.s);
        return p;
    }
};

struct Accumulator {
    Stats total{};
    Forest joined{};
    Cut left{}, right{};
    bool keep_left;
    std::vector<RootData> boundary;
    u32 slabs = 0, end = 0;
    explicit Accumulator(u32 start, bool save=false) : keep_left(save),end(start) {}
    void absorb(Piece p) {
        require(p.left.front().x==end, "nonconsecutive slab");
        total.add(p.s);
        if (slabs) {
            joined.nodes.clear();
            for (const auto& r : boundary) joined.insert(r);
            const u32 offset=u32(boundary.size());
            for (const auto& r : p.boundary) joined.insert(r);
            for (Cut* cut : {&p.left,&p.right})
                for (auto& col : *cut)
                    for (Hit& h : col.hits) h.id+=offset;
            for (const auto& a : right)
                for (const auto& b : p.left)
                    joined.between(a,b,total);
            boundary.clear();
            if (keep_left) joined.export_cut(left,boundary);
            joined.export_cut(p.right,boundary);
            joined.retire(total);
        } else {
            if (keep_left) left=std::move(p.left);
            boundary=std::move(p.boundary);
        }
        right=std::move(p.right);
        end=right.back().x+1;
        ++slabs;
    }
};

static double seconds(Clock::time_point start) {
    return std::chrono::duration<double>(Clock::now()-start).count();
}
static void runtime_report(Clock::time_point start, const Accumulator& a) {
    const double wall=seconds(start);
    std::cerr << "slabs=" << a.slabs << " next_x=" << a.end
              << " sites=" << a.total.lattice << " vertices=" << a.total.vertices
              << " max_norm2=" << a.total.best.norm()
              << " elapsed_s=" << std::fixed << std::setprecision(3) << wall
              << " million_sites_s=" << double(a.total.lattice)/(wall*1e6);
#if defined(__unix__) || defined(__APPLE__)
    struct rusage ru{};
    if (getrusage(RUSAGE_SELF,&ru)==0) {
        const double cpu = double(ru.ru_utime.tv_sec)+double(ru.ru_stime.tv_sec)+
            double(ru.ru_utime.tv_usec+ru.ru_stime.tv_usec)/1e6;
#ifdef __APPLE__
        constexpr double rss_unit=1024.0*1024.0;
#else
        constexpr double rss_unit=1024.0;
#endif
        std::cerr << " cpu_s=" << cpu << " peak_MiB=" << double(ru.ru_maxrss)/rss_unit;
    }
#endif
    std::cerr << '\n';
}

#include "seam.hpp"

static Accumulator process(const Config& c) {
    const auto start=Clock::now();
    const Sieve sieve(c);
    if (!c.merge.empty()) {
        Accumulator combined(c.begin,!c.save.empty());
        for (const auto& file : c.merge)
            combined.absorb(seam::load(file,c,sieve,combined.end));
        require(combined.end==c.end,"merged interval has missing suffix");
        runtime_report(start,combined);
        return combined;
    }
    const u32 span=c.end-c.begin;
    u32 count=(span+c.width-1)/c.width;
    if (span-(count-1)*c.width < reach) --count; // absorb short last remainder
    require(count>0,"empty work plan");
    const u32 jobs=std::min(c.jobs,count);
    Accumulator accum(c.begin,!c.save.empty());
    std::mutex m;
    std::condition_variable changed;
    std::exception_ptr failure;
    auto work=[&](u32 worker) {
        try {
            Worker w(c,sieve);
            for (u32 id=worker; id<count; id+=jobs) {
                const u32 begin=c.begin+id*c.width;
                const u32 end=(id+1==count ? c.end : begin+c.width);
                Piece piece=w.run(begin,end);
                std::unique_lock<std::mutex> lock(m);
                changed.wait(lock,[&]{return failure || accum.slabs==id;});
                if (failure) return;
                accum.absorb(std::move(piece));
                if (c.progress && accum.slabs%c.progress==0) runtime_report(start,accum);
                lock.unlock();
                changed.notify_all();
            }
        } catch (...) {
            {
                std::lock_guard<std::mutex> lock(m);
                if (!failure) failure=std::current_exception();
            }
            changed.notify_all();
        }
    };
    std::vector<std::thread> pool;
    try {
        for (u32 j=1; j<jobs; ++j) pool.emplace_back(work,j);
        work(0);
    } catch (...) {
        {
            std::lock_guard<std::mutex> lock(m);
            if (!failure) failure=std::current_exception();
        }
        changed.notify_all();
    }
    for (auto& t : pool) t.join();
    if (failure) std::rethrow_exception(failure);
    require(accum.slabs==count && accum.end==c.end,"incomplete coverage");
    require(accum.total.unions<=accum.total.vertices && accum.total.unions<=accum.total.edges,
            "broken component count");
    runtime_report(start,accum);
    return accum;
}

static std::string decimal(wide x) {
    std::string text;
    do {
        text.push_back(char('0'+unsigned(x%10)));
        x/=10;
    } while (x);
    std::reverse(text.begin(),text.end());
    return text;
}

static void report(const Config& c, const Accumulator& acc) {
    auto s=acc.total;
    for (auto& root : acc.boundary) s.retire(root.far,root.inner);
    Bin all{};
    for(auto& [r,b]:s.closed) {
        require(r>=c.inner && r<=c.outer && b.largest>0 && b.largest<=b.starts &&
                b.components>0 && b.components<=b.starts,"bad source bin");
        all.add(b);
    }
    require(all.starts==s.inner && all.components<=s.vertices-s.unions,"source conservation");
    require(s.closed.empty() || s.closed.rbegin()->first==isqrt(s.best.norm()),"maximum mismatch");
    const u32 stable_from = s.inner ? ceil_root(s.best.norm()) : c.inner;
    Bin cross{};
    for(auto& [r,b]:s.closed) if(r+6>=c.outer) cross.add(b);
    require((cross.starts!=0)==(s.best.norm()>=outer_limit(c.outer)),"crossing mismatch");
    const bool full=c.full();
    const bool crosses=s.best.norm() >= outer_limit(c.outer);
    u32 first_clear=c.inner+13, upper=c.outer+1;
    while (first_clear<upper) {
        const u32 mid=first_clear+(upper-first_clear)/2;
        if (outer_limit(mid)>s.best.norm()) upper=mid; else first_clear=mid+1;
    }
    require((s.inner==0) == (s.best.y==0), "inconsistent inner maximum");
    if (s.best.y) {
        require(c.begin<=s.best.x && s.best.x<c.end && s.best.x<=s.best.y &&
                sq(c.inner)<=s.best.norm() && s.best.norm()<=sq(c.outer),
                "maximum outside processed interval");
    }
    auto& o=std::cout;
    o << "{\n  \"schema\":\"direct" << k_sq << "-prime-starts-v1\",\"k_sq\":" << k_sq << ","
      << "\"inner\":" << c.inner << ",\"outer\":" << c.outer
      << ",\"cutoff\":" << c.cutoff << ",\"effective_cutoff\":" << c.divisor_limit()
      << ",\"fermat_base\":2,\"mr7_bases\":[2,325,9375,28178,450775,9780504,1795265022],\n  \"x_begin\":" << c.begin << ",\"x_end\":" << c.end
      << ",\"full_x_end\":" << c.full_end() << ",\"scope\":\"" << (full?"FULL":"SLICE") << "\","
      << "\n  \"lattice_sites\":" << s.lattice << ",\"odd_offaxis_sites\":" << s.odd
      << ",\"fermat_tests\":" << s.tested << ",\"axis_primes\":" << s.axis
      << ",\"diagonal_primes\":" << s.diagonal
      << ",\n  \"vertices\":" << s.vertices << ",\"edges\":" << s.edges
      << ",\"components\":" << s.vertices-s.unions << ",\"inner_sites\":" << s.inner
      << ",\"outer_sites\":" << s.outer
      << ",\n  \"sum_x\":" << decimal(s.sum_x) << ",\"sum_y\":" << decimal(s.sum_y)
      << ",\"mixed_moment_mod2_64\":" << s.moment << ","
      << "\n  \"max_inner_connected_norm_sq\":" << s.best.norm() << ",\"farthest\":";
    if (s.best.y) o << '[' << s.best.x << ',' << s.best.y << ']'; else o << "null";
    o << ",\n  \"strong_tests\":" << s.mr7
      << ",\"fermat_false_positives\":" << s.mr7+s.axis+s.diagonal-s.vertices
      << ",\"inner_components\":" << all.components
      << ",\"crossing_components\":" << cross.components
      << ",\"successful_starts\":" << cross.starts
      << ",\"stable_from_outer\":" << stable_from
      << ",\"source_bins_floor_radius_components_starts_largest\":[";
    bool sep=false;
    for(const auto& [r,b]:s.closed) {
        if(sep) o << ',';
        sep=true;
        o << '[' << r << ',' << b.components << ',' << b.starts << ',' << b.largest << ']';
    }
    o << "],\n  \"first_outer_without_crossing\":";
    if (full && first_clear<=c.outer) o << first_clear; else o << "null";
    o << ",\n  \"result\":\"" << (!full?"SLICE_ONLY":crosses?"PRIME_CROSSING":"NO_PRIME_CROSSING")
      << "\",\"nested\":[";
    if (full) {
        bool first=true;
        for (const u32 r : c.nested) {
            if (!first) o << ',';
            first=false;
            o << "{\"outer\":" << r << ",\"threshold_sq\":" << outer_limit(r)
              << ",\"crossing\":" << (s.best.norm()>=outer_limit(r)?"true":"false") << '}';
        }
    }
    o << "]\n}\n";
    o.flush();
    require(bool(o),"failed to write result");
}

static Config parse(int argc, char** argv) {
    Config c;
    std::vector<std::string> seen;
    for (int i=1; i<argc; ++i) {
        const std::string key=argv[i];
        require(i+1<argc,"missing value for "+key);
        const std::string val=argv[++i];
        if (key=="--merge" || key=="--save") {
            require(!val.empty() && val.rfind("--",0)!=0,"invalid filename for "+key);
            if (key=="--merge") c.merge.push_back(val);
            else {
                require(c.save.empty(),"duplicate --save");
                c.save=val;
            }
            continue;
        }
        u32 n=0;
        auto e=std::from_chars(val.data(),val.data()+val.size(),n);
        require(e.ec==std::errc{} && e.ptr==val.data()+val.size() && n!=unset,
                "expected unsigned integer for "+key);
        require(key=="--nested" || std::find(seen.begin(),seen.end(),key)==seen.end(),
                "duplicate option "+key);
        seen.push_back(key);
        if (key=="--inner") c.inner=n;
        else if (key=="--outer") c.outer=n;
        else if (key=="--cutoff") c.cutoff=n;
        else if (key=="--slab") c.width=n;
        else if (key=="--jobs") c.jobs=n;
        else if (key=="--x-begin") c.begin=n;
        else if (key=="--x-end") c.end=n;
        else if (key=="--progress") c.progress=n;
        else if (key=="--nested") c.nested.push_back(n);
        else if (key=="--chunks") c.chunks=n;
        else if (key=="--chunk") c.chunk=n;
        else throw std::invalid_argument("unknown option "+key);
    }
    if (std::find(seen.begin(),seen.end(),"--chunks")!=seen.end() ||
        std::find(seen.begin(),seen.end(),"--chunk")!=seen.end()) {
        require(c.chunks && c.chunk!=unset &&
                std::find(seen.begin(),seen.end(),"--x-begin")==seen.end(),
                "supply --chunks N --chunk J (0-based) without x options");
    }
    c.validate();
    if (!c.save.empty()) {
        for (const auto& path : {c.save,c.save+".part"})
            require(::access(path.c_str(),F_OK)!=0 && errno==ENOENT,
                    "output already exists or is inaccessible: "+path);
    }
    return c;
}
} // namespace direct

#ifndef DIRECT_TESTING
int main(int argc, char** argv) {
    try {
        const auto c = direct::parse(argc,argv);
        const auto result = direct::process(c);
        if (!c.save.empty()) direct::seam::save(c,result);
        direct::report(c,result);
        return 0;
    } catch (const std::exception& e) {
        std::cerr << "direct" << direct::k_sq << " failed: " << e.what() << '\n'
                  << "usage: direct" << direct::k_sq << " --inner N --outer N [--nested N ...] [--jobs N] "
                     "[--slab N] [--cutoff N] [--x-begin N] [--x-end N] [--progress N] "
                     "[--chunks N --chunk J] [--save FILE] [--merge FILE ...]\n";
        return 1;
    }
}
#endif
