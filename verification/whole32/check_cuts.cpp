// What happens if we keep all the strip labels and search their graph at once?
//
// This is a second reader for the 64 published K=32 checkpoints. It shares
// only SHA-256 with the scanner. It trusts the points, connectivity and
// weights reported inside each strip. The links between strips, the search
// from 1+i and the final totals are computed here from those records.
//
// c++ -std=c++20 -O2 check_cuts.cpp -o check_cuts
// ./check_cuts /path/to/tileop-k32-cuts
#include <algorithm>
#include <array>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <limits>
#include <map>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

#include "../direct-annulus/sha256.hpp"

namespace {
namespace fs = std::filesystem;
using U32 = std::uint32_t;
using U64 = std::uint64_t;
using Wide = __uint128_t;
using Bytes = std::vector<std::uint8_t>;

constexpr U32 radius = 2823061, strips = 64, columns = 1996206;
constexpr U32 missing = std::numeric_limits<U32>::max();
constexpr U64 square(U32 x) { return U64(x) * x; }
constexpr U64 norm(U32 x, U32 y) { return square(x) + square(y); }

void require(bool ok, const char* message) {
    if (!ok) throw std::runtime_error(message);
}

std::string decimal(Wide n) {
    std::string s;
    do {
        s.push_back(char('0' + n % 10));
        n /= 10;
    } while (n);
    return std::string(s.rbegin(), s.rend());
}

std::string hex(const seam_hash::Digest& digest) {
    constexpr char digits[] = "0123456789abcdef";
    std::string s;
    for (auto b : digest) {
        s.push_back(digits[b / 16]);
        s.push_back(digits[b % 16]);
    }
    return s;
}

// Reconstruct evidence/strips.sha256 in filename order. Its digest is in
// evidence/SHA256SUMS. Check the exact archive before trusting any lengths.
// Keep the payload digests so that both passes see the same data.
struct Archive {
    fs::path directory;
    std::array<seam_hash::Digest, strips> trailers{};

    static std::string name(U32 i) { return "strip-" + std::to_string(i) + ".cut"; }

    Bytes read(U32 i) const {
        const auto path = directory / name(i);
        require(fs::is_regular_file(fs::symlink_status(path)), "expected a regular checkpoint");
        const auto n = fs::file_size(path);
        require(n >= 256 + 32 && n <= 64 * 1024 * 1024, "invalid checkpoint length");
        Bytes raw(n);
        std::ifstream input(path, std::ios::binary);
        input.read(reinterpret_cast<char*>(raw.data()), std::streamsize(n));
        require(input.good() && input.peek() == std::char_traits<char>::eof(),
                "could not read complete checkpoint");
        return raw;
    }

    explicit Archive(fs::path dir) : directory(std::move(dir)) {
        std::map<std::string, std::string> hashes;
        for (U32 i = 0; i < strips; ++i) {
            auto raw = read(i);
            hashes.emplace(name(i), hex(seam_hash::digest(raw)));
            std::copy_n(raw.end() - 32, 32, trailers[i].begin());
        }
        std::string manifest;
        for (const auto& [file, hash] : hashes) manifest += hash + "  " + file + "\n";
        require(hex(seam_hash::digest(Bytes(manifest.begin(), manifest.end()))) ==
                "c0d75d650ff578cfb6239827b9c67c626f55a588c57a28246ad7fe0ea64924af",
                "files differ from the archived cuts");
    }

    Bytes payload(U32 i) const {
        auto raw = read(i);
        require(std::equal(raw.end() - 32, raw.end(), trailers[i].begin()),
                "checkpoint trailer changed");
        raw.resize(raw.size() - 32);
        require(seam_hash::digest(raw) == trailers[i], "incorrect checkpoint checksum");
        return raw;
    }
};

// Fixed integers are little endian. Variable integers have seven data
// bits per byte and the high bit says whether another byte follows.
struct Reader {
    Bytes data;
    std::size_t pos = 0;

    Wide fixed(unsigned bytes) {
        Wide n = 0;
        for (unsigned i = 0; i < bytes; ++i) n += Wide(data.at(pos++)) << (8*i);
        return n;
    }
    U32 word() { return U32(fixed(4)); }
    U64 count() { return U64(fixed(8)); }

    Wide variable(Wide limit) {
        Wide n = 0;
        for (unsigned i = 0; i < 13; ++i) {
            const auto b = data.at(pos++);
            n += Wide(b % 128) << (7*i);
            if (b < 128) {
                require(n <= limit && (!i || b), "invalid variable integer");
                return n;
            }
        }
        throw std::runtime_error("unterminated variable integer");
    }
};

struct Header {
    U32 begin, end;
    U64 sites, primes, edges, unions, axis, diagonal, sum_x, sum_y, moment, collar;
    U64 closed_groups, closed_primes;
    Wide sum, closed_sum;

    Header(Reader& r, U32 index) {
        const std::string prefix =
            "GMWHL321d44a8f72fa31cec779b270dba5f6b0ab041c9d8645e8cf5b1fc357ab3bc207a2";
        for (char c : prefix) require(r.data.at(r.pos++) == c, "wrong format or source");
        require(r.word() == radius && r.word() == strips && r.word() == index,
                "wrong strip identity");
        begin = r.word();
        end = r.word();
        require(begin < end && end <= columns && end - begin >= 10, "invalid strip limits");
        sites = r.count();
        primes = r.count();
        edges = r.count();
        unions = r.count();
        axis = r.count();
        diagonal = r.count();
        sum_x = r.count();
        sum_y = r.count();
        moment = r.count();
        collar = r.count();
        closed_groups = r.count();
        closed_primes = r.count();
        sum = r.fixed(16);
        closed_sum = r.fixed(16);
        // In this archive the source is still open on the first cut.
        require(r.count() == 0 && r.fixed(16) == 0 && r.fixed(12) == 0,
                "unexpected retired source");
        require(r.pos == 256 && unions <= primes && closed_groups <= primes - unions &&
                closed_primes <= primes && closed_sum <= sum, "inconsistent strip totals");
    }
};

struct Hit { U32 y, label; };
using Side = std::array<std::vector<Hit>, 5>;

struct Weight {
    Wide sum = 0;
    U64 size = 0;
    U32 x = 0, y = 0, start = 0;

    void include(U64 number, Wide total, U32 a, U32 b) {
        size += number;
        sum += total;
        if (norm(a,b) > norm(x,y)) {
            x = a;
            y = b;
        }
    }
};

struct Strip {
    Header header;
    Side left, right;
    std::vector<Weight> weights;

    Strip(Reader r, U32 i, U32 base) : header(r,i) {
        const auto& h = header;
        const U64 labels = h.primes - h.unions - h.closed_groups;
        require(labels <= (1U << 22) && labels < missing - base, "too many labels");
        weights.reserve(labels);
        // Label j in this file becomes base+j in the graph. The first
        // occurrence of each label determines its local number.
        auto side = [&](Side& cut, U32 x) {
            for (auto& col : cut) {
                const U32 n = r.word();
                require(n <= radius + 1, "column too long");
                col.reserve(n);
                U32 y = 0;
                for (U32 k = 0; k < n; ++k) {
                    const U32 dy = U32(r.variable(radius - y));
                    const U32 id = U32(r.variable(missing));
                    y += dy;
                    require(dy && x <= y && norm(x,y) <= square(radius) &&
                            norm(x,y) % 4 == 1, "invalid point on a cut");
                    require(id < labels && id <= weights.size(), "invalid local label");
                    if (id == weights.size()) weights.emplace_back();
                    weights[id].include(1, norm(x,y), x, y);
                    col.push_back({y, base + id});
                }
                ++x;
            }
        };
        if (i > 0) side(left, h.begin);
        if (i + 1 < strips) side(right, h.end - 5);
        require(weights.size() == labels, "missing label");

        // The previous pass over the sides counted their points. The
        // remaining entries give only the additional population and sum,
        // but the maximum and the six starting bits cover the whole group.
        U64 population = h.closed_primes;
        Wide sum = h.closed_sum;
        for (auto& w : weights) {
            const U64 extra = U64(r.variable(h.primes));
            if (extra) {
                const Wide residual = r.variable(Wide(extra) * square(radius));
                const U32 x = U32(r.variable(radius)), y = U32(r.variable(radius));
                w.start = U32(r.variable(missing));
                require(x >= h.begin && x < h.end && x <= y && norm(x,y) <= square(radius) &&
                        norm(x,y) >= norm(w.x,w.y) && residual >= 2*extra &&
                        residual <= Wide(extra)*norm(x,y), "invalid group maximum or weight");
                require(!w.start || (i == 0 && w.start == 165256), "incorrect starting bits");
                w.include(extra, residual, x, y);
            }
            // The one diagonal prime contributes 2. All others give 1 mod 4.
            require(w.sum % 4 == (w.size + (w.start != 0)) % 4, "group sum residue");
            population += w.size;
            sum += w.sum;
        }
        require(population == h.primes && sum == h.sum && r.pos == r.data.size(),
                "group weights or payload length disagree");
    }
};

// Form an ordinary graph. An edge is a pair of labels, one in each
// strip. A hundred possible jumps between the same two labels still
// give only one graph edge. Count all those jumps separately.
struct Graph {
    std::vector<U64> pairs;
    U64 jumps = 0;
    U32 vertices = 0, seed = missing;

    void join(const Side& left, const Side& right, std::vector<U32>& at_y) {
        std::vector<U64> seam;
        // Coordinates are (cut-5+j,y) and (cut+k,z). Use direct y lookup
        // with five padding entries at either end. Try every displacement.
        for (int j = 0; j < 5; ++j) {
            for (Hit p : left[j]) at_y[p.y+5] = p.label;
            for (int k = 0; k < 5; ++k) {
                const int dx = 5 - j + k;
                for (int dy = -5; dy <= 5; ++dy) {
                    if (dx*dx + dy*dy > 32) continue;
                    for (Hit q : right[k]) {
                        const U32 a = at_y[q.y + U32(5+dy)];
                        if (a != missing) seam.push_back((U64(a) << 32) | q.label);
                    }
                }
            }
            for (Hit p : left[j]) at_y[p.y+5] = missing;
        }
        jumps += seam.size();
        std::sort(seam.begin(), seam.end());
        pairs.insert(pairs.end(), seam.begin(), std::unique(seam.begin(), seam.end()));
    }

    // Turn the pairs into a compact adjacency list. First count degrees,
    // then fill each segment backwards. Its end becomes its starting index.
    std::vector<std::uint8_t> search(U32& components) {
        require(seed < vertices && pairs.size() <= missing/2, "invalid graph size or seed");
        std::vector<U32> offset(vertices+1);
        for (U64 pair : pairs) {
            ++offset[U32(pair >> 32)];
            ++offset[U32(pair)];
        }
        for (U32 i = 1; i <= vertices; ++i) offset[i] += offset[i-1];
        std::vector<U32> adjacent(offset.back());
        for (U64 pair : pairs) {
            const U32 a = U32(pair >> 32), b = U32(pair);
            adjacent[--offset[a]] = b;
            adjacent[--offset[b]] = a;
        }
        std::vector<U64>().swap(pairs);

        std::vector<std::uint8_t> color(vertices);
        std::vector<U32> queue;
        auto visit = [&](U32 first, std::uint8_t mark) {
            ++components;
            queue.clear();
            queue.push_back(first);
            color[first] = mark;
            for (std::size_t i = 0; i < queue.size(); ++i) {
                const U32 u = queue[i];
                for (U32 j = offset[u]; j < offset[u+1]; ++j) {
                    const U32 v = adjacent[j];
                    if (!color[v]) {
                        color[v] = mark;
                        queue.push_back(v);
                    }
                }
            }
        };
        visit(seed, 1);
        for (U32 v = 0; v < vertices; ++v)
            if (!color[v]) visit(v, 2);
        return color;
    }
};

// Test sqrt(n)+sqrt(32) >= r directly with unsigned integer arithmetic.
bool touches(U64 n, U32 r) {
    if (square(r) <= n + 32) return true;
    const Wide gap = square(r) - n - 32;
    return gap*gap <= Wide(128)*n;
}

void run(const Archive& archive) {
    Graph graph;
    U64 sites = 0, primes = 0, edges = 0, unions = 0, closed = 0;
    U64 axis = 0, diagonal = 0, collar = 0, x = 0, y = 0, moment = 0, retained = 0;
    Wide sum = 0;
    std::array<U32, strips> base;
    {
        Side previous;
        std::vector<U32> at_y(radius + 11, missing);
        U32 end = 0;
        for (U32 i = 0; i < strips; ++i) {
            base[i] = graph.vertices;
            Strip s({archive.payload(i)}, i, base[i]);
            const auto& h = s.header;
            require(h.begin == end, "strips do not abut");
            end = h.end;
            sites += h.sites;
            primes += h.primes;
            edges += h.edges;
            unions += h.unions;
            closed += h.closed_groups;
            axis += h.axis;
            diagonal += h.diagonal;
            collar += h.collar;
            x += h.sum_x;
            y += h.sum_y;
            moment += h.moment; // This checksum alone wraps modulo 2^64.
            sum += h.sum;
            for (const auto& col : s.left) retained += col.size();
            for (const auto& col : s.right) retained += col.size();
            for (const auto& w : s.weights) {
                if (w.start) {
                    require(graph.seed == missing, "multiple seed labels");
                    graph.seed = graph.vertices;
                }
                ++graph.vertices;
            }
            if (i) graph.join(previous, s.left, at_y);
            previous = std::move(s.right);
        }
        require(end == columns, "incomplete disk");
    }

    U32 components = 0;
    const auto distinct = graph.pairs.size();
    const auto color = graph.search(components);
    // Each label contributes its entire group exactly once. Rereading
    // the weights here avoids storing millions of 128-bit sums during BFS.
    Weight source;
    U32 selected = 0;
    for (U32 i = 0; i < strips; ++i) {
        Strip s({archive.payload(i)}, i, base[i]);
        U32 id = base[i];
        for (const auto& w : s.weights) {
            if (color[id++] != 1) continue;
            ++selected;
            source.include(w.size, w.sum, w.x, w.y);
        }
    }

    // Compare with evidence/disk.json only after completing the search.
    const U64 peak = norm(source.x,source.y);
    require(sites == 3129685838517 && primes == 138994660740 && axis == 102566 &&
            diagonal == 1 && collar == 538153 && x == 96361292992938172 &&
            y == 232636907035173543 && moment == 14710087523554521250ULL &&
            decimal(sum) == "543839847249081686374413", "disk totals disagree");
    require(edges + graph.jumps == 283113108247 &&
            unions + graph.vertices - components == 135505306723 &&
            closed + components == 3489354017, "edge or component totals disagree");
    require(source.size == 103711268594 && decimal(source.sum) == "351029319499945502681863" &&
            source.x == 1879505 && source.y == 2106442 && peak == 7969636944389,
            "source totals disagree");
    constexpr U64 threshold = 7969641470464;
    require(!touches(threshold-1, radius) && touches(threshold, radius) &&
            !touches(peak, radius) && touches(peak, radius-1), "outer collar disagreement");

    std::cout << "PASS 64 archived strips, " << retained << " points on the cuts\n"
              << graph.jumps << " jumps between strips, " << distinct << " distinct label pairs\n"
              << graph.vertices << " labels, " << components << " components on the cuts\n"
              << selected << " labels reached, " << source.size << " primes reached\n"
              << "Sum of squared norms reached " << decimal(source.sum) << "\n"
              << "Farthest (" << source.x << ',' << source.y << "), squared norm " << peak << "\n"
              << "This search assumes the points, labels and weights inside each strip.\n";
}
} // namespace

int main(int argc, char** argv) {
    if (argc != 2) {
        std::cerr << "Usage: check_cuts DIR\n";
        return 2;
    }
    try {
        run(Archive(argv[1]));
        return 0;
    } catch (const std::exception& ex) {
        std::cerr << "check_cuts: " << ex.what() << '\n';
        return 1;
    }
}
