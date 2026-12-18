// Count exact repeat visits on the already checked walk. Read each
// position from the displacements, including only one copy of each join.
// A count from a piece is its serial length. The comparison below uses
// complete pairs of coordinates, not a digest of a pair.
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <iostream>
#include <map>
#include <stdexcept>
#include <utility>
#include <vector>

using U = std::uint32_t;
using V = std::uint64_t;
constexpr U positions = 30;
constexpr U shift = 12;
constexpr U side = 1 << shift;
constexpr U stride = 512;
constexpr U blockbits = positions - 9;
constexpr U binbits = positions - shift;
static_assert((1u << blockbits) == (1u << positions) / stride);
static_assert(2 * binbits + blockbits <= 64 && 2 * shift + positions <= 64);
struct XY {
    int x, y;
};
bool operator==(XY a, XY b) {
    return a.x == b.x && a.y == b.y;
}
XY operator+(XY a, XY b) {
    return {a.x + b.x, a.y + b.y};
}
void require(bool ok, const char *what) {
    if (!ok)
        throw std::runtime_error(what);
}
V bin(XY p) {
    return (V(U(p.x) >> shift) << binbits) | (U(p.y) >> shift);
}
V packed(XY p, U i) {
    U local = (U(p.x) % side) * side + U(p.y) % side;
    return (V(local) << positions) | i;
}
XY unstep(unsigned char b) {
    return {int(b & 15) - 7, int(b >> 4) - 7};
}
unsigned char encode(XY p) {
    require(std::max(std::abs(p.x), std::abs(p.y)) <= 6, "step size");
    return static_cast<unsigned char>(p.x + 7 + 16 * (p.y + 7));
}
constexpr U mask = (1u << positions) - 1;
using Pair = std::pair<U, U>;

struct Walk {
    // One byte per jump, plus an absolute position every 512 points.
    // The first byte is a dummy. Position zero is (1,1).
    std::vector<unsigned char> jumps;
    std::vector<XY> first;
    std::vector<V> bins;
    std::vector<U> offsets;
    XY now{1, 1};
    XY lower{}, upper{};
    U n = 0;
    explicit Walk(U length) {
        require(length > 0 && length <= 600000000, "path length");
        jumps.reserve(length);
        first.reserve(1 + length / stride);
        bins.reserve(2u * (1 + length / stride));
        record({0, 0});
    }
    void close() {
        // A block spans at most 511 * 6 < 4096 units in either direction.
        // Enter every square of its bounding box, at most four of them.
        U no = static_cast<U>(first.size() - 1);
        for (int a = lower.x >> shift; a <= upper.x >> shift; ++a) {
            for (int b = lower.y >> shift; b <= upper.y >> shift; ++b) {
                V cell = (V(a) << binbits) | b;
                bins.push_back((cell << blockbits) | no);
            }
        }
    }
    void record(XY delta) {
        now = now + delta;
        require(0 <= now.y && now.y <= now.x && now.x < (1 << positions), "octant");
        if (n % stride == 0) {
            if (n)
                close();
            first.push_back(now);
            lower = upper = now;
        } else {
            lower = {std::min(lower.x, now.x), std::min(lower.y, now.y)};
            upper = {std::max(upper.x, now.x), std::max(upper.y, now.y)};
        }
        jumps.push_back(encode(delta));
        ++n;
    }
    XY point(U i) const {
        require(i < n, "point index");
        XY p = first[i / stride];
        for (U j = (i / stride) * stride + 1; j <= i; ++j)
            p = p + unstep(jumps[j]);
        return p;
    }
    Pair where(U i) const {
        // At a join use the piece which arrived first.
        if (i == 0)
            return {0, 0};
        auto it = std::lower_bound(offsets.begin(), offsets.end(), i);
        U j = static_cast<U>(it - offsets.begin() - 1);
        return {j, i - offsets[j]};
    }
    void feed(int expected, U pieces, U total) {
        require(pieces > 0 && pieces < 1000 && expected >= 2 && expected <= 40, "group");
        for (U piece = 0; piece < pieces; ++piece) {
            int k, m;
            U length;
            V cap;
            XY src{}, dst{};
            require(bool(std::cin >> k >> length >> m >> cap >> src.x >> src.y >> dst.x >> dst.y),
                    "piece header");
            require(k == expected && 1 <= m && m <= 256 && length >= 2 &&
                        length <= total - n + 1 && src == now,
                    "join");
            offsets.push_back(n - 1);
            std::array<XY, 256> delta{};
            for (int i = 0; i < m; ++i) {
                int x, y;
                require(bool(std::cin >> x >> y) && x >= -128 && y >= -128 && x <= 127 && y <= 127,
                        "offset");
                delta[i] = {x, y};
            }
            require(std::cin.get() == '\n', "header delimiter");
            std::array<unsigned char, 65536> raw;
            U left = length - 1;
            while (left) {
                U count = std::min<U>(left, raw.size());
                require(bool(std::cin.read(reinterpret_cast<char *>(raw.data()), count)),
                        "short stream");
                for (U j = 0; j < count; ++j) {
                    require(raw[j] < m, "index");
                    XY p = delta[raw[j]];
                    int cost = p.x * p.x + p.y * p.y;
                    require(cost > 0 && cost <= k, "jump");
                    record(p);
                    require(V(now.x) * now.x + V(now.y) * now.y <= cap, "past the endpoint");
                }
                left -= count;
            }
            require(now == dst, "end");
        }
        require(total == n && std::cin.get() == EOF, "stream length");
        close();
    }
    void report(FILE *witness) {
        std::sort(bins.begin(), bins.end());
        // Process one 4096 by 4096 square at a time. Its address supplies
        // the high 18 bits of each coordinate. Sort by both remaining
        // 12-bit parts and then by the position on the walk.
        std::vector<V> values;
        std::vector<Pair> to_last;
        std::map<U, U> multiplicities;
        U accounted = 0, different = 0, batch = 0, largest = 0;
        for (size_t lo = 0; lo < bins.size();) {
            ++batch;
            V bucket = bins[lo] >> blockbits;
            values.clear();
            while (lo < bins.size() && (bins[lo] >> blockbits) == bucket) {
                U block = bins[lo++] & ((1u << blockbits) - 1);
                U start = block * stride;
                XY p = first[block];
                for (U i = start; i < std::min(start + stride, n); ++i) {
                    if (i != start)
                        p = p + unstep(jumps[i]);
                    if (bin(p) == bucket)
                        values.push_back(packed(p, i));
                }
            }
            largest = std::max<U>(largest, values.size());
            accounted += values.size();
            std::sort(values.begin(), values.end());
            for (size_t s = 0; s < values.size();) {
                size_t t = s + 1;
                while (t < values.size() && values[t] >> positions == values[s] >> positions)
                    ++t;
                ++different;
                ++multiplicities[t - s];
                U final = values[t - 1] & mask;
                for (size_t j = s; j + 1 < t; ++j)
                    to_last.emplace_back(values[j] & mask, final);
                s = t;
            }
        }
        require(accounted == n && different + to_last.size() == n, "partition");
        std::sort(to_last.begin(), to_last.end());
        std::vector<Pair> cuts;
        std::map<Pair, U> pairs;
        U widest = 0, lost = 0, prior = 0;
        if (witness)
            std::fprintf(witness,
                         "first,last,x,y,first_piece,first_index,last_piece,last_index,cut\n");
        for (auto [i, j] : to_last) {
            require(i < j && (i == 0 || prior < i), "sorted visits");
            prior = i;
            XY p = point(i);
            require(p == point(j), "not a loop");
            auto a = where(i), b = where(j);
            ++pairs[{a.first, b.first}];
            widest = std::max(widest, j - i);
            bool use = cuts.empty() || i > cuts.back().second;
            // Keep i and take the jump out of the last copy of p[i].
            if (use) {
                cuts.emplace_back(i, j);
                lost += j - i;
                if (j + 1 < n)
                    require(p + unstep(jumps[j + 1]) == point(j + 1), "splice");
            }
            if (witness)
                std::fprintf(witness, "%u,%u,%d,%d,%u,%u,%u,%u,%d\n", i, j, p.x, p.y, a.first,
                             a.second, b.first, b.second, use);
        }
        // Each selected pair (i,j) removes positions i+1 through j.
        // Check separately that at most one visit survives for any site.
        auto kept = [&](U t) {
            auto it = std::lower_bound(cuts.begin(), cuts.end(), Pair(t, 0));
            return it == cuts.begin() || (--it)->second < t;
        };
        std::map<U, int> remaining;
        for (auto [i, j] : to_last)
            remaining[j] += kept(i);
        for (auto [j, count] : remaining)
            require(count + kept(j) <= 1, "still a repeated point");
        require(kept(0) && (kept(n - 1) || point(cuts.back().first) == now),
                "endpoints preserved");
        std::cout << "{\"points\":" << n << ",\"unique\":" << different
                  << ",\"extra\":" << to_last.size() << ",\"blocks\":" << first.size()
                  << ",\"buckets\":" << batch << ",\"largest_bucket\":" << largest
                  << ",\"loop_free\":" << (n - lost) << ",\"lost\":" << lost
                  << ",\"cuts\":" << cuts.size() << ",\"longest_gap\":" << widest
                  << ",\"multiplicities\":{";
        bool comma = false;
        for (auto [r, c] : multiplicities) {
            if (comma)
                std::cout << ',';
            std::cout << '"' << r << "\":" << c;
            comma = true;
        }
        std::cout << "},\"pairs\":[";
        comma = false;
        for (auto [p, k] : pairs) {
            if (comma)
                std::cout << ',';
            std::cout << '[' << p.first << ',' << p.second << ',' << k << ']';
            comma = true;
        }
        std::cout << "]}\n";
    }
};

int main(int argc, char **argv) {
    try {
        std::ios::sync_with_stdio(false);
        std::cin.tie(nullptr);
        U pieces = 0, total = 0;
        int k = 0;
        require(argc <= 2 && bool(std::cin >> k >> pieces >> total), "header");
        Walk path(total);
        path.feed(k, pieces, total);
        auto *f = argc == 2 ? std::fopen(argv[1], "wx") : nullptr;
        require(argc == 1 || f, "cannot open witness");
        path.report(f);
        if (f)
            require(std::fclose(f) == 0, "close");
        return 0;
    } catch (const std::exception &e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
