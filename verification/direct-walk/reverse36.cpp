// Follow genuine K=36 or K=40 jumps backwards from one specified tip to the inner collar.
// The search receives no selected edges, components, candidate lists or paths.
// Build: c++ -O3 -std=c++17 reverse36.cpp -o walk
// Run: ./walk --k-sq 40 INNER FULL_OUTER X Y [MEMORY_MiB] > path.json
// With --outward supply a start in the inner collar and look for an outer mark.
#include <algorithm>
#include <array>
#include <charconv>
#include <chrono>
#include <cstdint>
#include <cstring>
#include <deque>
#include <iostream>
#include <queue>
#include <stdexcept>
#include <system_error>
#include <sys/resource.h>
#include <unordered_map>
#include <unordered_set>
#include <vector>

using u64 = std::uint64_t;
using u128 = unsigned __int128;
using Byte = std::uint8_t;
using Clock = std::chrono::steady_clock;

static void require(bool ok, const char *msg) {
    if (!ok) throw std::runtime_error(msg);
}
static int number(const char *s) {
    int n = 0;
    auto end = s + std::strlen(s);
    auto r = std::from_chars(s, end, n);
    require(r.ec == std::errc{} && r.ptr == end && n >= 0, "expected a nonnegative integer");
    return n;
}
static u64 sq(int x) { return u64(x) * u64(x); }
// Is sqrt(x) <= sqrt(y) + sqrt(K)? A second squaring is needed only
// for a positive difference. All inputs to the subtraction fit in 64 bits.
static bool within(u64 x, u64 y, int k) {
    if (x <= y+u64(k)) return true;
    u64 d = x-y-u64(k);
    return u128(d)*d <= u128(4)*y*u64(k);
}

struct Point {
    int a, b;
    u64 norm() const { return sq(a) + sq(b); }
    Point operator+(Point t) const { return {a+t.a,b+t.b}; }
    Point operator-(Point t) const { return {a-t.a,b-t.b}; }
};
static int floor_root(u64 n) {
    int lo = 0, hi = 1000000001;
    while (hi > lo+1) {
        int m = lo + (hi-lo)/2;
        if (sq(m) <= n) lo = m;
        else hi = m;
    }
    return lo;
}

// floor(sqrt(n) + sqrt(K)) must be floor(sqrt(n)) + 6 or one more.
[[maybe_unused]] static int last_outer(u64 n, int k) {
    const int s = floor_root(n)+6;
    return s + int(within(sq(s+1), n, k));
}

struct Incomplete : std::runtime_error { using std::runtime_error::runtime_error; };
struct Exhausted : std::runtime_error { using std::runtime_error::runtime_error; };

// n <= 10^18 < 2^60. With a,b<n and the low-word multiplier below 2^64,
// a*b plus the correction is below 2^120 + 2^124 and fits unsigned 128 bits.
// The quotient is <2*n, so one conditional subtraction suffices.
struct Modular {
    u64 n, neg_inv, one, r2;
    explicit Modular(u64 m): n(m), neg_inv(1) {
        for (int i=0; i<6; ++i) neg_inv *= 2 - n*neg_inv;
        neg_inv = 0 - neg_inv;
        one = u64((u128(1) << 64) % n);
        r2 = u64(u128(one)*one % n);
    }
    u64 product(u64 a, u64 b) const {
        u128 t = u128(a) * b;
        return u64((t + u128(u64(t)*neg_inv)*n) >> 64);
    }
    u64 mul(u64 a, u64 b) const {
        const u64 z = product(a,b);
        return z >= n ? z-n : z;
    }
    // 16*n < 2^64. Starting with x < 4*n, the square is below n*2^64,
    // so product(x,x) < 2*n. A double then restores the starting bound.
    // For a base of two a set exponent bit costs just that double.
    u64 power_two(u64 e) const {
        u64 x = one;
        for (int i=e ? 63-__builtin_clzll(e) : -1; i>=0; --i)
            x = product(x,x) << ((e>>i)&1);
        while (x >= n) x -= n;
        return x;
    }
    u64 power(u64 a, u64 e) const {
        u64 x = mul(a,r2), y = one;
        while (e) {
            if (e & 1) y = mul(y,x);
            x = mul(x,x);
            e >>= 1;
        }
        return y;
    }
};

// Deterministic seven-base Miller-Rabin for 64-bit integers.
static bool prime(u64 n) {
    if (n < 2) return false;
    static constexpr u64 small[] = {2,3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,
                       59,61,67,71,73,79,83,89,97,101,103,107,109,113,127,131};
    for (u64 d : small) {
        if (n%d == 0) return n == d;
    }
    const Modular mod(n);
    const int s = __builtin_ctzll(n-1);
    const u64 d = (n-1) >> s;
    static constexpr u64 bases[] = {2,325,9375,28178,450775,9780504,1795265022};
    for (u64 a : bases) {
        if (a >= n) a %= n;
        if (!a) continue;
        u64 x = mod.power(a,d);
        if (x == mod.one || x == n-mod.one) continue;
        int i = 1;
        for (; i<s; ++i) {
            x = mod.mul(x,x);
            if (x == n-mod.one) break;
        }
        if (i == s) return false;
    }
    return true;
}
static bool gaussian(Point p) {
    return p.a == 0 ? p.b%4 == 3 && prime(u64(p.b)) : prime(p.norm());
}

// A cheap necessary condition for a large off-axis Gaussian prime. This is
// only a search heuristic. Check every vertex in the final path with the
// complete deterministic prime test and restart exactly if that check fails.
static bool candidate(Point p) {
    const u64 n = p.norm();
    if (p.a == 0 || n <= 4096) return gaussian(p);
    // Favor small primes 1 mod 4, which can divide a norm without
    // dividing both coordinates. Constant divisors avoid hardware division.
    if (n%5==0 || n%13==0 || n%17==0 || n%3==0 ||
        n%29==0 || n%37==0 || n%41==0 || n%53==0 ||
        n%61==0 || n%73==0 || n%89==0 || n%97==0 ||
        n%7==0 || n%101==0 || n%109==0 || n%113==0 ||
        n%137==0 || n%149==0 || n%157==0 || n%173==0 ||
        n%181==0 || n%193==0 || n%197==0 || n%229==0 ||
        n%233==0 || n%241==0 || n%257==0 || n%269==0 ||
        n%277==0 || n%281==0 || n%293==0 || n%313==0) return false;
    const Modular mod(n);
    const int s = __builtin_ctzll(n-1);
    u64 x = mod.power_two((n-1)>>s);
    if (x == mod.one || x == n-mod.one) return true;
    for (int i=1; i<s; ++i) {
        x = mod.mul(x,x);
        if (x == n-mod.one) return true;
    }
    return false;
}

// Keep every square visited by the first path and its eight neighbors.
// Side is a multiple of 128, so a visited bitmap block is wholly in or out.
struct Corridor {
    const int side;
    std::unordered_set<u64> cells;
    static u64 key(int x, int y) { return (u64(x)<<32) | unsigned(y); }
    bool contains(Point p) const {
        return cells.count(key(p.a/side,p.b/side));
    }
    void mark(Point p) {
        int x = p.a/side, y = p.b/side;
        for (int a=std::max(0,x-1); a<=x+1; ++a)
            for (int b=std::max(0,y-1); b<=y+1; ++b)
                cells.insert(key(a,b));
    }
};
static u64 rss() {
    rusage usage{};
    require(getrusage(RUSAGE_SELF, &usage) == 0, "getrusage failed");
#if defined(__APPLE__)
    return u64(usage.ru_maxrss);
#else
    return u64(usage.ru_maxrss) * 1024;
#endif
}

// A block marks every tested odd-sum site with a single bit. An explored
// vertex never needs a second test. A 128 by 128 square costs 1024 bytes.
struct Block { std::array<u64,128> bits{}; };
using Id = std::uint32_t;
struct Node { Point p; Id link; };

// With --greedy, take the pending point closest to the destination collar.
// The same vertices and edges are available. Jump counts can be larger.
struct Closer {
    bool outward;
    bool operator()(Node u, Node v) const {
        const u64 x = u.p.norm(), y = v.p.norm();
        return x != y ? (outward ? x < y : x > y) : u.p.a > v.p.a;
    }
};
class Frontier {
    std::deque<Node> fifo;
    std::priority_queue<Node, std::vector<Node>, Closer> heap;
public:
    const bool greedy, forward;
    explicit Frontier(bool g, bool f) : heap(Closer{f}), greedy(g), forward(f) {}
    void push(Node n) {
        if (greedy) heap.push(n);
        else fifo.push_back(n);
    }
    Node pop() {
        Node n = greedy ? heap.top() : fifo.front();
        if (greedy) heap.pop();
        else fifo.pop_front();
        return n;
    }
    u64 size() const { return greedy ? heap.size() : fifo.size(); }
};

// A predecessor is needed only on paths leading to the
// frontier. A link has one reference while its point awaits expansion
// and one from every surviving child. Reuse a slot once both vanish.
// At most 68 different children can point to a link, so a byte suffices.
struct Link { Id parent; Byte step, refs; };
class Search {
    std::deque<Link> links = {{0,0,0}};
    Id unused = 0;
    Id save(Id parent, Byte step) {
        if (parent) ++links[parent].refs;
        Id id = unused;
        if (id) unused = links[id].parent;
        else {
            if (links.size() >= UINT32_MAX) throw Incomplete("predecessor index limit");
            id = Id(links.size());
            links.emplace_back();
        }
        links[id] = {parent, step, 1};
        return id;
    }
    void retire(Id id) {
        while (id && --links[id].refs == 0) {
            Id next = links[id].parent;
            links[id].parent = unused;
            unused = id;
            id = next;
        }
    }
    static constexpr u64 MiB=1u<<20;
    const int k;
    const u64 minNorm, maxNorm, cap, limit;
    u64 smallest;
    unsigned directions = 0;
    std::array<Point,69> steps{};
    std::deque<Block> storage;
    std::unordered_map<u64,Block*> blocks;
    Frontier queue;
    const bool screened;
    const Corridor *region;
    u64 cachedKey = UINT64_MAX;
    Block *cached = nullptr;
    u64 explored=0, tested=0, discovered=1, peakFront=1;
    Clock::time_point start = Clock::now();

    void budget() const {
        const u64 mask = region ? region->cells.size()*64 : 0;
        if (8*MiB + mask + u64(blocks.size()+1)*1216 + queue.size()*24 + links.size()*16 >= cap) {
            progress();
            throw Incomplete("conservative memory limit reached");
        }
        if (!(blocks.size() & 1023) && rss()+8*MiB >= cap) {
            progress();
            throw Incomplete("RSS guard reached");
        }
    }
    bool first_test(Point p) {
        const auto key = (u64(p.a >> 7) << 32) | unsigned(p.b >> 7);
        if (key != cachedKey) {
            cachedKey = key;
            cached = nullptr;
            auto i = blocks.find(key);
            if (i == blocks.end()) {
                if (region && !region->contains(p)) return false;
                budget();
                i = blocks.try_emplace(key, &storage.emplace_back()).first;
            }
            // Appending blocks to the deque preserves all previous addresses.
            cached = i->second;
        }
        if (!cached) return false;
        auto& bits = cached->bits[unsigned(p.a) & 127];
        const u64 mark = u64(1) << ((p.b & 127) >> 1);
        if (bits & mark) return false;
        bits |= mark;
        return true;
    }
    void progress(Point p = {-1,-1}) const {
        std::cerr << "expanded=" << explored << " discovered=" << discovered
                  << " tested=" << tested << " blocks=" << blocks.size()
                  << " queue=" << queue.size() << " peak_queue=" << peakFront
                  << " link_slots=" << links.size();
        if (p.a >= 0) std::cerr << " radius_floor=" << floor_root(p.norm());
        std::cerr << " min_radius_floor=" << floor_root(smallest)
                  << " peak_MiB=" << double(rss())/MiB
                  << " wall_s=" << std::chrono::duration<double>(Clock::now()-start).count()
                  << '\n';
    }
public:
    Search(int kSq, int inner, u64 norm, int capMiB, u64 maxVisits, bool greedy,
           bool screen, const Corridor *mask = nullptr, bool forward = false)
        : k(kSq), minNorm(sq(inner)), maxNorm(norm), cap(u64(capMiB)*MiB),
          limit(maxVisits), smallest(norm), queue(greedy,forward), screened(screen), region(mask) {
        for (int a=-6; a<=6; ++a) for (int b=-6; b<=6; ++b) {
            const int d = a*a+b*b;
            if (d && d<=k && !(d&1)) steps.at(++directions)={a,b};
        }
        require(directions == (k == 34 ? 56u : k == 36 ? 60u : 68u), "bad stencil");
    }
    Node run(Point target) {
        require(gaussian(target), "tip is composite");
        require(first_test(target), "tip outside the search region");
        queue.push({target, save(0,0)});
        while (queue.size()) {
            const Node active = queue.pop();
            const Point p = active.p;
            if (limit && explored == limit) {
                progress(p);
                throw Incomplete("pilot expansion limit reached");
            }
            ++explored;
            if (!(explored % 1000000)) progress(p);
            if (!(explored % 32768)) budget();
            for (unsigned j=1; j<=directions; ++j) {
                const Point q = p+steps[j];
                // A newly discovered site has exactly one predecessor.
                if (q.a < 0 || q.b < q.a) continue;
                const u64 n = q.norm();
                if (n<minNorm || n>maxNorm) continue;
                if (!first_test(q)) continue;
                ++tested;
                if (!(screened ? candidate(q) : gaussian(q))) continue;
                const Node child{q, save(active.link,Byte(j))};
                ++discovered;
                smallest = std::min(smallest,n);
                // A zero inner radius is reserved for origin.cpp. Finish
                // within one jump of the exceptional prime, outside this
                // odd-coordinate-sum search.
                if (queue.forward ? within(maxNorm,n,k) :
                    minNorm ? within(n,minNorm,k) : (q-Point{1,1}).norm()<=u64(k)) {
                    progress(q);
                    return child;
                }
                queue.push(child);
                peakFront = std::max(peakFront, u64(queue.size()));
            }
            retire(active.link);
        }
        progress(target);
        if (queue.forward) throw Exhausted("no path to the outer collar in this search");
        throw Exhausted("no path to the inner collar within the supplied norm cap");
    }
    u64 visits() const { return explored; }
    // Visit the certificate outwards, including both endpoints. Caller
    // checks the landing sites and chooses a representation for the jumps.
    template<class F> void outward(Node hit, F visit) const {
        Point p = hit.p;
        u64 n = 0;
        for (Id i = hit.link; i; i = links.at(i).parent) {
            const Link& link = links.at(i);
            require(++n <= links.size() && link.refs && link.step <= directions &&
                    (link.step == 0) == (link.parent == 0), "invalid link");
            visit(p);
            p = p-steps.at(link.step);
        }
    }
    // Trace the first walk to obtain its squares, or verify the final walk.
    bool trace(Node hit, Corridor *mask) const {
        Point p = hit.p;
        u64 length = 0;
        for (Id i = hit.link; i; i = links.at(i).parent) {
            require(++length <= links.size(), "predecessor cycle");
            if (mask) mask->mark(p);
            else if (!gaussian(p)) return false;
            p = p-steps.at(links.at(i).step);
        }
        if (mask) std::cerr << "first_points=" << length << " squares=" << mask->cells.size() << '\n';
        return true;
    }
    void emit(Node hit, int inner, int nested, u64 maxPoints) {
        Point p = hit.p;
        Id id = hit.link;
        require(queue.forward ? within(maxNorm,p.norm(),k) : within(p.norm(),minNorm,k),
                "wrong terminal collar");
        // Bound the complete output before producing any of it.
        u64 length = 0;
        for (Id i = id; i; i = links.at(i).parent)
            require(++length <= links.size(), "predecessor cycle");
        if (maxPoints && length > maxPoints) {
            std::cerr << "path_points=" << length << '\n';
            throw Incomplete("output length limit reached");
        }
        std::vector<Point> rev;
        if (queue.forward) {
            const u64 measured = rss();
            if (measured >= cap || length > (cap-measured)/sizeof(Point))
                throw Incomplete("output memory limit reached");
            rev.reserve(length);
            outward(hit,[&](Point v){rev.push_back(v);});
            require(within(rev.back().norm(),minNorm,k),"bad inner start");
        }
        std::cout << "{\n  \"schema_version\":1, \"k_sq\":" << k << ", \"region\":\"full-octant\",\n"
                     "  \"r_inner\":" << inner << ", \"r_outer\":" << nested
                  << ",\n  \"source\":\"" << (queue.forward ? "outward" : "reverse")
                  << k << " independent prime ";
        if (region) std::cout << "corridor " << region->side;
        else std::cout << (queue.greedy ? "best-first" : "BFS");
        std::cout << "\",\n  \"path\":[\n";
        u64 count=0;
        auto print=[&](Point v){
            require(++count <= discovered, "predecessor cycle");
            if (count>1) std::cout << ",\n";
            std::cout << "    {\"a\":" << v.a << ",\"b\":" << v.b << '}';
        };
        if (queue.forward) {
            for (auto i=rev.rbegin(); i!=rev.rend(); ++i) print(*i);
        } else for (;;) {
            require(id && links.at(id).refs, "missing predecessor");
            unsigned j = links[id].step;
            id = links[id].parent;
            require((j==0)==(id==0) && j<=directions, "invalid predecessor");
            print(p);
            if (!id) break;
            p = p-steps[j];
        }
        std::cout << "\n  ]\n}\n" << std::flush;
        require(bool(std::cout), "write failed");
        std::cerr << "path_points=" << count << " jumps=" << count-1 << '\n';
    }
};

#ifndef MOAT_SEARCH_ONLY
int main(int argc, char** argv) {
    try {
        int k = 36, i = 1, side = 0;
        u64 limit = 0, maxPoints = 1000000;
        bool greedy = false, forward = false;
        while (i+1 < argc && argv[i][0] == '-') {
            if (!std::strcmp(argv[i], "--greedy")) { greedy = true; ++i; continue; }
            if (!std::strcmp(argv[i], "--outward")) { forward = true; ++i; continue; }
            if (!std::strcmp(argv[i], "--k-sq")) k = number(argv[i+1]);
            else if (!std::strcmp(argv[i], "--corridor")) side = number(argv[i+1]);
            else if (!std::strcmp(argv[i], "--max-expanded")) limit = u64(number(argv[i+1]));
            else if (!std::strcmp(argv[i], "--max-points")) maxPoints = u64(number(argv[i+1]));
            else throw std::runtime_error("unknown option");
            i += 2;
        }
        require(argc-i==4 || argc-i==5,
                "usage: walk [--k-sq 36|40] [--outward] [--greedy | --corridor SIDE] [--max-expanded N] [--max-points N] INNER OUTER X Y [MEMORY_MiB]");
        const int inner=number(argv[i]), outer=number(argv[i+1]);
        const Point target{number(argv[i+2]),number(argv[i+3])};
        const int cap=argc-i==5 ? number(argv[i+4]) : 768;
        require(k==36 || k==40, "only K=36 or K=40");
        require(side == 0 || (!greedy && side <= 8192 && side%128 == 0),
                "corridor side must be a multiple of 128 up to 8192, without --greedy");
        require(2 <= inner && inner < outer && outer <= 1000000000, "invalid radii");
        require(cap>=32, "need at least 32 MiB");
        require(target.a<=target.b && target.b<=outer && target.norm()<=sq(outer) &&
                target.norm()>=sq(inner), "point outside the specified shell");
        if (forward) require(within(target.norm(),sq(inner),k) && !within(sq(outer),target.norm(),k),
                             "expected a start in the inner collar only");
        else require(!within(target.norm(),sq(inner),k), "tip must be beyond the inner collar");
        const int nested=forward ? outer : std::min(outer, last_outer(target.norm(),k));
        const u64 ceiling=forward ? sq(outer) : target.norm();
        std::cerr << "K=" << k << " inner=" << inner << " full_outer=" << outer
                  << " certificate_outer=" << nested << " tip=(" << target.a << ',' << target.b
                  << ") norm=" << target.norm() << " cap_MiB=" << cap
                  << " max_expanded=" << limit << " max_points=" << maxPoints
                  << " order=" << (side ? "corridor" : greedy ? "best-first" : "BFS")
                  << " side=" << side << '\n';
        u64 used = 0;
        auto remaining = [&]() -> u64 {
            if (!limit) return 0;
            if (used >= limit) throw Incomplete("pilot expansion limit reached");
            return limit-used;
        };
        for (bool screen = side != 0; ; screen = false) {
            Corridor region{side,{}};
            if (side) {
                Search first(k,inner,ceiling,cap,remaining(),true,screen,nullptr,forward);
                first.trace(first.run(target),&region);
                used += first.visits();
            }
            Search search(k,inner,ceiling,cap,remaining(),greedy,screen,side ? &region : nullptr,forward);
            const Node hit = search.run(target);
            used += search.visits();
            if (screen && !search.trace(hit,nullptr)) {
                std::cerr << "Composite in provisional path. Restarting with exact primality.\n";
                continue;
            }
            search.emit(hit,inner,nested,maxPoints);
            return 0;
        }
    } catch (const std::bad_alloc&) {
        std::cerr << "INCOMPLETE: allocation failed\n";
        return 3;
    } catch (const Incomplete& e) {
        std::cerr << "INCOMPLETE: " << e.what() << '\n';
        return 3;
    } catch (const Exhausted& e) {
        std::cerr << "EXHAUSTED: " << e.what() << '\n';
        return 2;
    } catch (const std::exception& e) {
        std::cerr << "ERROR: " << e.what() << '\n';
        return 1;
    }
}
#endif
