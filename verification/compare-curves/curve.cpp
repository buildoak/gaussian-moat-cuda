// Independent verification of the first-octant upper certificates, release
// 10.5281/zenodo.24600452. check.py pins and reads the archives, then passes
// checked offsets and a small manifest. Nothing here reads the search code.
#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <exception>
#include <fstream>
#include <iostream>
#include <limits>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <string>
#include <thread>
#include <utility>
#include <vector>

#include <openssl/evp.h>
#include <zstd.h>

namespace curve {

using std::min;
using std::max;
using std::vector;
using U = std::uint64_t;
using Wide = __uint128_t;
using Clock = std::chrono::steady_clock;
constexpr int XMAX = 1'000'000'000, END = XMAX + 100;
constexpr int RMAX = 6;
constexpr int BIN = 1 << 14;             // size of a row-count bucket
constexpr int MAX_ROWS = 4 << 20;        // per in-memory band
constexpr int MAX_SIDES = 40'000'000;   // per in-memory band
constexpr int MAX_RAW = 4 << 20;

void require(bool ok, const std::string &message) {
    if (!ok) throw std::runtime_error(message);
}

U sq(int i) { return U(i) * U(i); }
U norm(int x, int y) { return sq(x) + sq(y); }
U four(int x, int y) { return norm(2*x + 1, 2*y + 1); }

struct Point {
    int x, y;
    bool operator==(Point q) const { return x == q.x && y == q.y; }
    U value() const { return norm(x, y); }
    std::string str() const { return std::to_string(x) + "," + std::to_string(y); }
};

struct Run {
    int l, h;    // both endpoints included
};

using List = vector<Run>;

bool has(const List &a, int x) {
    for (auto t : a)
        if (t.l <= x && x <= t.h) return true;
    return false;
}

// Ceiling of the nonnegative square root. Floating point supplies a guess
// only. The corrections and the membership predicate use exact arithmetic.
int ceil_root(U n) {
    int q = int(std::sqrt(double(n)));
    while (sq(q) < n) ++q;
    while (q > 0 && sq(q - 1) >= n) --q;
    return q;
}

int first_at_least(int b, U n) {
    return sq(b) >= n ? b : max(b, ceil_root(n - sq(b)));
}

// The archive's v1 canonical bytes use these two values. Fence off its
// specified binary64 rounding from the integer tests on the resulting set.
std::pair<U,U> derive_band(U lo4, U hi4) {
    static_assert(std::numeric_limits<double>::is_iec559 &&
                  std::numeric_limits<double>::digits == 53);
    volatile double a = double(lo4), b = double(hi4);
    volatile double l = std::sqrt(a) / 2, h = std::sqrt(b) / 2;
    volatile double x = max(0.0, l - 2), y = h + 2;
    volatile double lo = x*x, hi = y*y;
    return {U(lo), U(hi)+1};
}

bool trial(U n) {
    if (n % 2 == 0) return n == 2;
    if (n < 3) return false;
    for (U i = 3; i*i <= n; i += 2)
        if (n % i == 0) return false;
    return true;
}

bool prime(int x, int b) {
    return b == 0 ? (x%4 == 3 && trial(x)) : trial(norm(x,b));
}

// A failure here is a compositeness witness. A success keeps the point.
// Base 2 alone is sufficient for that purpose. No primality conclusion is
// drawn from the test. Precondition: 3 <= n < 2^62, n odd.
bool survives_two(U n) {
    // R = 2^64. Get inv = -1/n mod R by Newton iteration.
    U inv = 1;
    for (int i = 0; i < 6; ++i) inv *= 2 - n*inv;
    inv = -inv;
    const U one = (-n) % n;
    auto square = [inv,n](U x) {
        Wide p = Wide(x)*x;
        U q = U(p)*inv;
        U r = U((p + Wide(q)*n) >> 64);
        return r >= n ? r - n : r;
    };
    int s = __builtin_ctzll(n-1);
    U odd = (n-1) >> s;
    U x = one;
    // Compute 2^odd in Montgomery form by binary square-and-double.
    for (int i = 63 - __builtin_clzll(odd); i >= 0; --i) {
        x = square(x);
        if ((odd >> i) & 1) x = 2*x >= n ? 2*x-n : 2*x;
    }
    if (x == one || x == n-one) return true;
    for (int j = 1; j < s; ++j) {
        x = square(x);
        if (x == n-one) return true;
    }
    return false;
}

bool possible(int a, int b) {
    if (b == 0) return (a%4 == 3) && trial(a);
    U n = norm(a,b);
    if (n <= 113) return trial(n);
    if ((n & 1) == 0) return false;
    if (n%5 == 0 || n%13 == 0 || n%17 == 0 || n%3 == 0 ||
        n%29 == 0 || n%37 == 0 || n%41 == 0 || n%53 == 0 ||
        n%61 == 0 || n%73 == 0 || n%89 == 0 || n%97 == 0 ||
        n%101 == 0 || n%109 == 0 || n%113 == 0) return false;
    return survives_two(n);
}

class Hash {
    std::unique_ptr<EVP_MD_CTX, decltype(&EVP_MD_CTX_free)> ctx{
        EVP_MD_CTX_new(), EVP_MD_CTX_free
    };
public:
    Hash() {
        require(ctx && EVP_DigestInit_ex(ctx.get(), EVP_sha256(), nullptr) == 1, "SHA setup");
    }
    void add(const void *p, size_t n) {
        require(EVP_DigestUpdate(ctx.get(), p, n) == 1, "SHA update");
    }
    std::string finish() {
        unsigned char b[EVP_MAX_MD_SIZE];
        unsigned n;
        require(EVP_DigestFinal_ex(ctx.get(), b, &n) == 1 && n == 32, "SHA finish");
        const char *hex = "0123456789abcdef";
        std::string s;
        for (unsigned i = 0; i < n; ++i) {
            s += hex[b[i] >> 4];
            s += hex[b[i] & 15];
        }
        return s;
    }
};

std::string digest(const unsigned char *p, size_t n) {
    Hash h;
    h.add(p, n);
    return h.finish();
}

class Canonical {
    Hash hash;
    std::array<unsigned char, 24*4096> buf;
    size_t n = 0;
    void integer(U x) {
        for (int i = 0; i < 8; ++i) buf[n++] = (x >> (8*i)) & 255;
    }
    void flush() { hash.add(buf.data(), n); n = 0; }
public:
    U count = 0;
    Canonical(int k, Point p, U lo, U hi) {
        std::string s = "moat-curve-certificate v1 K=" + std::to_string(k) +
            " P=" + p.str() + " n_lo=" + std::to_string(lo) +
            " n_hi=" + std::to_string(hi) + "\n";
        hash.add(s.data(), s.size());
    }
    void run(int b, int l, int h) {
        if (n == buf.size()) flush();
        integer(b);
        integer(l);
        integer(h);
        ++count;
    }
    std::string finish() { flush(); return hash.finish(); }
};

struct Row {
    int y = -1;
    List inside, outside;

    // Incoming side columns are sorted. Multiplicity matters modulo two.
    // The inclusive cut at i switches membership between i and i+1.
    void build(int b, const int *sides, int count, U lo, U hi, Canonical *canonical) {
        y = b;
        inside.clear();
        outside.clear();
        int left = first_at_least(b, lo);
        int right = first_at_least(b, hi) - 1;
        if (b < left) inside.push_back({b,left-1});
        bool in = count%2 != 0;
        for (int i = 0; i < count && left <= right;) {
            int x = sides[i++];
            int j = i;
            while (j < count && sides[j] == x) ++j;
            if ((j-i)%2 == 0) { // 1+(j-i) copies, so an odd multiplicity
                int last = min(x, right);
                if (in && left <= last) {
                    if (canonical) canonical->run(b, left, last);
                    if (!inside.empty() && inside.back().h+1 == left) inside.back().h = last;
                    else inside.push_back({left,last});
                }
                in = !in;
                left = max(left, x+1);
            }
            i = j;
        }
        int start = b;
        for (Run t : inside) {
            if (start < t.l) outside.push_back({start,t.l-1});
            start = t.h + 1;
        }
        outside.push_back({start,END}); // beyond any possible target
    }
};

// Subtract each expanded outside interval [l-d,h+d] from the active
// inside intervals. Points that remain cannot jump outside via this row.
void remove_near(const List &active, const List &outside, int d, List &next) {
    next.clear();
    size_t j = 0;
    for (auto t : active) {
        int x = t.l;
        while (j < outside.size() && outside[j].h + d < x) ++j;
        while (j < outside.size() && outside[j].l - d <= t.h) {
            int l = outside[j].l - d, h = outside[j].h + d;
            if (x < l) next.push_back({x,l-1});
            x = max(x,h+1);
            if (h >= t.h) break;
            ++j;
        }
        if (x <= t.h) next.push_back({x,t.h});
    }
}

struct Stats {
    U rows = 0, past = 0, danger = 0, kept = 0, pairs = 0, ambiguous = 0;
    bool found = false;
    Stats &operator+=(const Stats &t) {
        rows += t.rows;
        past += t.past;
        danger += t.danger;
        kept += t.kept;
        pairs += t.pairs;
        ambiguous += t.ambiguous;
        found = found || t.found;
        return *this;
    }
};

// Only re-use a compositeness result on an exact (column,row) match.
struct Slot {
    int x = -1, y = -1;
    bool keep = false;
};

struct Window {
    const Row *row;
    int d;
    size_t j;
};

class Exclusion {
    int radius;
    Point p;
    U bound;
    std::array<int, RMAX+1> reach{};
    std::array<Window, 2*RMAX+1> neighbors{};
    int nrows = 0;
    List active, work;
    std::array<std::array<Slot,256>,2*RMAX+1> cache{};

    void inspect(int b, int l, int h) {
        stats.danger += h-l+1;
        for (int x = l; x <= h; ++x) {
            if (!possible(x,b)) continue;
            ++stats.kept;
            for (int i = 0; i < nrows; ++i) {
                Window &w = neighbors[i];
                const List &o = w.row->outside;
                int y = w.row->y;
                int left = x-w.d, right = x+w.d;
                while (w.j < o.size() && o[w.j].h < left) ++w.j;
                for (size_t j = w.j; j < o.size() && o[j].l <= right; ++j) {
                    int end = min(right, o[j].h);
                    for (int a = max(left,o[j].l); a <= end; ++a) {
                        ++stats.pairs;
                        Slot &z = cache[y%(2*RMAX+1)][a%256];
                        if (z.x != a || z.y != y) z = {a,y,possible(a,y)};
                        if (!z.keep) continue;
                        ++stats.ambiguous;
#ifndef CURVE_UNIT_TEST
                        static std::mutex trace;
                        std::lock_guard<std::mutex> lock(trace);
                        std::cerr << "retained pair " << Point{x,b}.str() << " to "
                                  << Point{a,y}.str() << "\n";
                        for (int t = 0; t < nrows; ++t) {
                            const Row &r = *neighbors[t].row;
                            if (r.y != b && r.y != y) continue;
                            std::cerr << "row " << r.y << " inside";
                            for (auto v : r.inside)
                                std::cerr << " [" << v.l << "," << v.h << "]";
                            std::cerr << " outside";
                            for (auto v : r.outside)
                                std::cerr << " [" << v.l << ","
                                          << (v.h == END ? "inf)" : std::to_string(v.h)+"]");
                            std::cerr << "\n";
                        }
#endif
                        if (prime(a,y) && prime(x,b))
                            throw std::runtime_error("prime exit " + Point{x,b}.str() +
                                                     " to " + Point{a,y}.str());
                    }
                }
            }
        }
    }

public:
    Stats stats;
    Exclusion(int k, int r, Point tip) : radius(r), p(tip), bound(tip.value()) {
        for (int i = 0; i <= r; ++i)
            while ((reach[i]+1)*(reach[i]+1) + i*i <= k) ++reach[i];
    }

    template<class ReadRow> void check(int b, ReadRow read) {
        const List &in = read(b).inside;
        ++stats.rows;
        if (b == p.y) stats.found = has(in, p.x);
        for (auto t : in) {
            if (norm(t.h,b) <= bound) continue;
            for (int x = t.h; x >= t.l && norm(x,b) > bound; --x) {
                ++stats.past;
                if (prime(x,b)) throw std::runtime_error("prime past cap " + Point{x,b}.str());
            }
        }
        active = in;
        nrows = 0;
        for (int y = max(0,b-radius); y <= b+radius; ++y) {
            int d = reach[std::abs(y-b)];
            const Row &r = read(y);
            neighbors[nrows++] = {&r,d,0};
            if (!active.empty()) {
                remove_near(active,r.outside,d,work);
                active.swap(work);
            }
        }
        // in \ active is exactly the dangerous set. Visit it from left
        // to right so that each target row's cursor can only advance.
        size_t j = 0;
        for (auto t : in) {
            int x = t.l;
            while (j < active.size() && active[j].l <= t.h) {
                if (x < active[j].l) inspect(b,x,active[j].l-1);
                x = active[j++].h + 1;
            }
            if (x <= t.h) inspect(b,x,t.h);
        }
    }
};

struct Claim {
    int k, radius = 0;
    Point p, start, end;
    U moves;
    int parts;
};

Claim read_claim(std::istream &in) {
    Claim c{};
    in >> c.k >> c.p.x >> c.p.y >> c.start.x >> c.start.y >> c.end.x >> c.end.y
       >> c.moves >> c.parts;
    require(in && 0 < c.k && c.k <= 40 && 0 <= c.p.y && c.p.y <= c.p.x &&
            c.p.x <= XMAX && c.start.y == -1 && 0 <= c.start.x && c.start.x <= XMAX &&
            0 <= c.end.x && c.end.x <= XMAX && c.end.x == c.end.y &&
            c.moves <= 13'000'000'000ULL && 1 <= c.parts && c.parts <= 100,
            "claim header");
    while (sq(c.radius+1) <= U(c.k)) ++c.radius;
    return c;
}

struct Segment {
    int moves;
    Point start;
    Run rows, cols;
};

struct Frame {
    U offset;
    int size, raw;
    std::string hash;
    Point start;
    int low = XMAX+1, high = -1;
};

U little(const unsigned char *p) {
    U x = 0;
    for (int i = 0; i < 8; ++i) x |= U(p[i]) << (8*i);
    return x;
}

void advance(Point &p, unsigned char m) {
    switch (m) {
        case 0: ++p.x; break;
        case 1: ++p.y; break;
        case 2: --p.x; break;
        case 3: --p.y; break;
        default: throw std::runtime_error("invalid move");
    }
}

struct Band {
    int base, end;
    vector<int> index, columns;
    Band(int l, int h) : base(l), end(h), index(size_t(h-l)+1, 0) {}
    void sort_rows() {
        for (size_t j = 1; j < index.size(); ++j)
            if (index[j] - index[j-1] > 1)
                std::sort(columns.begin()+index[j-1],columns.begin()+index[j]);
    }
};

// Only the compressed bytes that actually touch a band are decoded again.
// Their offsets, hashes and true extents all come from our first pass.
class Input {
    std::istream &in;
    std::ifstream bytes;
    vector<int> buckets;
    vector<Frame> frames;
    vector<unsigned char> block, raw;
    Point cursor;
    U read_moves = 0;

    void read_at(U offset, int n) {
        block.resize(n);
        bytes.seekg(offset);
        bytes.read(reinterpret_cast<char *>(block.data()), n);
        require(bool(bytes), "truncated file");
    }

    void decode(const unsigned char *data, int size, int count) {
        require(size_t(size) == ZSTD_findFrameCompressedSize(data,size), "zstd frame size");
        require(size_t(count) == ZSTD_decompress(raw.data(),raw.size(),data,size), "zstd data");
    }

    void part() {
        U at;
        int len, moves, ns;
        std::string sha;
        in >> at >> len >> moves >> ns >> sha;
        require(in && at < 1'800'000'000 && 8 <= len && len <= 32'000'000 &&
                1 <= moves && moves <= 160'000'000 && 1 <= ns && ns <= 1024, "part");
        read_at(at, len);
        require(digest(block.data(),len) == sha, "part hash");
        require(std::memcmp(block.data(), "MCFZ\1\0\0\0", 8) == 0, "part framing");
        vector<Segment> segs(ns);
        U sum = 0;
        for (Segment &s : segs) {
            in >> s.moves >> s.start.x >> s.start.y >> s.rows.l >> s.rows.h
               >> s.cols.l >> s.cols.h;
            require(in && 0 < s.moves && s.moves <= moves, "segment");
            sum += s.moves;
        }
        require(sum == U(moves), "segment lengths");

        int done = 0, si = 0, pos = 0;
        int xmin = 0, xmax = 0, ymin = 0, ymax = 0;
        for (int off = 8; off < len;) {
            require(len-off >= 16, "truncated record");
            U n = little(block.data()+off), z = little(block.data()+off+8);
            off += 16;
            require(n > 0 && n <= MAX_RAW && n <= U(moves-done) &&
                    z > 0 && z <= U(len-off), "record lengths");
            const unsigned char *data = block.data()+off;
            Frame f{at+off, int(z), int(n), digest(data,z), cursor};
            decode(data, int(z), int(n));
            for (int t = 0; t < int(n); ++t) {
                auto &s = segs[si];
                if (!pos) {
                    require(cursor == s.start, "unjoined segment");
                    xmin = xmax = cursor.x;
                    ymin = ymax = cursor.y;
                }
                int old = cursor.y;
                advance(cursor, raw[t]);
                if (std::abs(cursor.x) > XMAX || std::abs(cursor.y) > XMAX)
                    throw std::runtime_error("corner range");
                if (old != cursor.y) {
                    int b = max(old,cursor.y);
                    if (b >= 0) {
                        f.low = min(f.low,b);
                        f.high = max(f.high,b);
                        if (++buckets[b/BIN] > MAX_SIDES)
                            throw std::runtime_error("row bucket too large");
                        ++sides;
                    }
                }
                xmin = min(xmin,cursor.x);
                xmax = max(xmax,cursor.x);
                ymin = min(ymin,cursor.y);
                ymax = max(ymax,cursor.y);
                U value = four(cursor.x, cursor.y);
                lo4 = min(lo4,value);
                hi4 = max(hi4,value);
                if (++pos == s.moves) {
                    require(xmin == s.cols.l && xmax == s.cols.h &&
                            ymin == s.rows.l && ymax == s.rows.h, "segment bounds");
                    ++si;
                    pos = 0;
                }
            }
            frames.push_back(f);
            off += int(z);
            done += int(n);
        }
        require(done == moves && si == ns && pos == 0, "part total");
        read_moves += done;
    }

public:
    U lo4, hi4, sides = 0;
    Input(std::istream &man, const char *path, const Claim &c)
        : in(man), bytes(path,std::ios::binary), buckets(XMAX/BIN+1,0), raw(MAX_RAW),
          cursor(c.start), lo4(four(cursor.x,cursor.y)), hi4(lo4) {
        require(bool(bytes), "archive open");
        for (int i = 0; i < c.parts; ++i) part();
        std::string extra;
        require(!(in >> extra), "manifest trailing data");
        require(cursor == c.end && read_moves == c.moves, "chain endpoint or length");
    }

    // Treat the last bucket as full. Empty rows above the disk can also
    // receive a step and must have their outside intervals constructed.
    Band band(int start, int stop) {
        int count = 0, end = start;
        while (end < stop && end-start < MAX_ROWS && count+buckets[end/BIN] <= MAX_SIDES) {
            count += buckets[end/BIN];
            end += BIN;
        }
        require(end > start, "empty band");
        Band a(start,end);
        vector<Point> points;
        points.reserve(count);
        for (auto &f : frames) {
            if (f.high < start || end <= f.low) continue;
            read_at(f.offset,f.size);
            require(digest(block.data(),block.size()) == f.hash, "frame changed during read");
            decode(block.data(),f.size,f.raw);
            Point p = f.start;
            for (int i = 0; i < f.raw; ++i) {
                int old = p.y;
                advance(p,raw[i]);
                if (old != p.y) {
                    int b = max(old,p.y);
                    if (start <= b && b < end) {
                        ++a.index[b-start+1];
                        points.push_back({p.x,b-start});
                    }
                }
            }
        }
        require(int(points.size()) == count, "lost vertical sides");
        a.columns.resize(count);
        for (size_t j = 1; j < a.index.size(); ++j) a.index[j] += a.index[j-1];
        // Decrement cumulative ends to scatter the columns, restoring
        // exclusive ends afterward. Each row is sorted independently.
        for (Point p : points) a.columns[--a.index[p.y+1]] = p.x;
        for (size_t j = 1; j+1 < a.index.size(); ++j) a.index[j] = a.index[j+1];
        a.index.back() = count;
        a.sort_rows();
        return a;
    }
};

struct Sweep {
    int id, jobs, radius, stop;
    U lo, hi;
    Exclusion test;
    Canonical hash;
    std::array<Row,2*RMAX+1> ring;

    Sweep(int worker, int n, int limit, const Claim &c, U lower, U upper)
        : id(worker), jobs(n), radius(c.radius), stop(limit), lo(lower), hi(upper),
          test(c.k,radius,c.p), hash(c.k,c.p,lo,hi) {}

    void visit(const Band &a) {
        auto row = [this](int b) -> Row & { return ring[b % (2*RMAX+1)]; };
        for (int b = a.base; b < min(a.end,stop); ++b) {
            int start = a.index[b-a.base], n = a.index[b-a.base+1]-start;
            row(b).build(b, n ? a.columns.data()+start : nullptr, n, lo, hi, &hash);
            int center = b-radius;
            if (center >= 0 && center%jobs == id) test.check(center,row);
        }
    }
};

U elapsed(Clock::time_point start) {
    return std::chrono::duration_cast<std::chrono::seconds>(Clock::now()-start).count();
}

void verify(const char *path, int jobs) {
    auto start = Clock::now();
    Claim c = read_claim(std::cin);
    Input source(std::cin,path,c);
    auto [lo,hi] = derive_band(source.lo4,source.hi4);
    require(lo > 2 && lo <= c.p.value() && c.p.value() < hi && hi <= sq(XMAX),
            "norm band");
    require(prime(c.p.x,c.p.y), "cap point is composite");
    std::cerr << "K=" << c.k << " checked moves=" << c.moves << " sides=" << source.sides
              << " n_lo=" << lo << " n_hi=" << hi << " seconds=" << elapsed(start) << "\n";
    // The last possible inside row satisfies 2*b*b < hi.
    int rows = ceil_root((hi+1)/2), stop = rows+c.radius;
    Sweep a(0,jobs,stop,c,lo,hi), b(1,jobs,stop,c,lo,hi);
    for (int next = 0; next < stop;) {
        Band band = source.band(next,stop);
        if (jobs == 2) {
            std::exception_ptr error;
            std::thread other([&] {
                try { b.visit(band); } catch (...) { error = std::current_exception(); }
            });
            try { a.visit(band); } catch (...) { other.join(); throw; }
            other.join();
            if (error) std::rethrow_exception(error);
        } else a.visit(band);
        next = band.end;
        std::cerr << "K=" << c.k << " rows=" << min(stop,next) << "/" << stop
                  << " runs=" << a.hash.count << " danger="
                  << a.test.stats.danger + b.test.stats.danger << " seconds="
                  << elapsed(start) << "\n";
    }
    Stats s = a.test.stats;
    auto sha = a.hash.finish();
    if (jobs == 2) {
        require(b.hash.count == a.hash.count && b.hash.finish() == sha, "worker region mismatch");
        s += b.test.stats;
    }
    require(s.rows == U(rows) && s.found, "row coverage or endpoint membership");
    std::cout << "{\"K\":" << c.k << ",\"P\":[" << c.p.x << "," << c.p.y << "]"
              << ",\"norm\":" << c.p.value() << ",\"moves\":" << c.moves
              << ",\"lo4\":" << source.lo4 << ",\"hi4\":" << source.hi4
              << ",\"n_lo\":" << lo << ",\"n_hi\":" << hi
              << ",\"sides\":" << source.sides << ",\"runs\":" << a.hash.count
              << ",\"rows\":" << s.rows << ",\"cells_past_P\":" << s.past
              << ",\"dangerous_cells\":" << s.danger << ",\"retained_cells\":" << s.kept
              << ",\"target_pairs\":" << s.pairs << ",\"retained_pairs\":" << s.ambiguous
              << ",\"canonical_sha256\":\"" << sha << "\"}\n";
}

} // namespace curve

#ifndef CURVE_UNIT_TEST
int main(int argc, char **argv) {
    try {
        curve::require(argc == 3 && (std::string(argv[2]) == "1" || std::string(argv[2]) == "2"),
                       "expected archive and number of workers");
        curve::verify(argv[1], argv[2][0]-'0');
        return 0;
    } catch (const std::exception &e) {
        std::cerr << "Curve rejected: " << e.what() << "\n";
        return 1;
    }
}
#endif
