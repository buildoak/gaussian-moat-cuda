// A cut is a finite union of half-open integer y intervals in each x column.
// The compressed outline is only a way to supply those intervals. We do not
// assume it is simple, follows any graph, or was constructed correctly.
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdio>
#include <fstream>
#include <iostream>
#include <sstream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {
using U = std::uint64_t;
using Byte = std::uint8_t;
using Intervals = std::vector<int>;
static void need(bool pass, const char *msg) {
    if (!pass) throw std::runtime_error(msg);
}
// A vertex of the outline is a grid corner. Subtract 1/2 on each axis
// to plot it with Gaussian integers at their usual coordinates. Horizontal
// segments toggle membership in the column directly beneath them.
struct Cut {
    std::vector<Intervals> columns;
    int xlo = 500001, xhi = -1, ylo = 67500001, yhi = -1;
    U steps = 0, intervals = 0, area = 0, events = 0;
    Intervals empty;
    const Intervals &at(int x) const { return unsigned(x) < columns.size() ? columns[x] : empty; }
    // This checker covers the part of the octant containing the example.
    // Even six lattice steps out, y > x, y > 79 and the axis stays positive.
    static bool vertex(int x, int y) {
        return x >= 0 && x <= 500000 && y >= 66000000 && y <= 67500000;
    }
    explicit Cut(const std::string &file) {
        std::ifstream in(file, std::ios::binary);
        char header[96];
        need(bool(in.getline(header, sizeof(header))), "missing or overlong header");
        need(!in.eof() && in.gcount() > 1, "missing header terminator");
        const std::string line(header, std::size_t(in.gcount() - 1));
        std::istringstream parse(line);
        std::string tag;
        int x, y;
        need(bool(parse >> tag >> x >> y >> steps) && tag == "gaussian-cut-v1" && parse.eof(),
             "cut header");
        need(line == tag + " " + std::to_string(x) + " " + std::to_string(y) + " " +
                         std::to_string(steps),
             "noncanonical cut header");
        need(steps >= 4 && steps <= 130000000 && vertex(x, y), "cut bounds");
        const int x0 = x, y0 = y;
        int packed = 0;
        for (U i = 0; i < steps; ++i) {
            if (i % 4 == 0) {
                packed = in.get();
                need(packed >= 0, "truncated outline");
            }
            const int d = packed & 3;
            packed >>= 2;
            const int old = x;
            switch (d) {
            case 0:
                ++x;
                break;
            case 1:
                ++y;
                break;
            case 2:
                --x;
                break;
            default:
                --y;
            }
            need(vertex(x, y), "outline leaves supported coordinates");
            if (old != x) {
                const int col = std::min(x, old);
                if (col >= int(columns.size())) columns.resize(col + 1);
                columns[col].push_back(y);
                need(++events <= 27000000, "event capacity");
            }
        }
        need(packed == 0 && in.get() == EOF && in.eof() && !in.bad(), "padding or trailing data");
        need(x == x0 && y == y0, "open outline");
        for (int col = 0; col < int(columns.size()); ++col) {
            auto &a = columns[col];
            std::sort(a.begin(), a.end());
            // Crossing twice at the same ordinate is a no-op. Cancel pairs.
            std::size_t k = 0;
            for (int z : a) {
                if (k && a[k - 1] == z)
                    --k;
                else
                    a[k++] = z;
            }
            a.resize(k);
            need(k % 2 == 0, "unpaired interval endpoint");
            if (a.empty()) continue;
            xlo = std::min(xlo, col);
            xhi = col;
            ylo = std::min(ylo, a.front());
            yhi = std::max(yhi, a.back());
            intervals += k / 2;
            for (std::size_t i = 0; i < k; i += 2) {
                need(a[i] < a[i + 1], "invalid interval");
                area += U(a[i + 1] - a[i]);
            }
        }
        need(area > 0 && U(xhi - xlo + 1) * (yhi - ylo) <= 150000000000ULL, "cut span");
    }
    bool contains(int x, int y) const {
        const auto &a = at(x);
        return (std::upper_bound(a.begin(), a.end(), y) - a.begin()) % 2 == 1;
    }
};
// Compute 2^(n-1) mod n directly. The largest supported norm is less
// than 2^53, so multiplying two residues is exact in unsigned 128 bits.
static U fermat_residue(U n) {
    U result = 1, base = 2;
    for (U k = n - 1; k; k >>= 1) {
        if (k & 1) result = U(__uint128_t(result) * base % n);
        base = U(__uint128_t(base) * base % n);
    }
    return result;
}
// Checking column x only needs x-6 through x+6. A byte remembers
// membership and the arithmetic test at each site in those columns.
struct Window {
    int x = -1;
    std::vector<Byte> status;
};

struct Check {
    static constexpr Byte inside = 1, failed = 2, passed = 4, visited = 8;
    const Cut &cut;
    std::array<Window, 13> ring;
    U probes = 0, axes = 0, parity = 0, divisors = 0, fermat = 0, retained = 0;
    U danger = 0, inside_retained = 0, pairs = 0;
    const int low, high;
    explicit Check(const Cut &c) : cut(c), low(c.ylo - 6), high(c.yhi + 6) {}
    void load(int x) {
        auto &column = ring[x % 13];
        column.x = x;
        column.status.assign(high - low, 0);
        const auto &a = cut.at(x);
        for (std::size_t i = 0; i < a.size(); i += 2)
            std::fill(column.status.begin() + (a[i] - low),
                      column.status.begin() + (a[i + 1] - low), inside);
    }
    Byte &state(int x, int y) {
        auto &c = ring[x % 13];
        need(c.x == x && y >= low && y < high, "cache range");
        return c.status[y - low];
    }
    // Every off-axis norm in the supported strip is > 79. A rejected
    // endpoint has an explicit factor or fails a necessary prime congruence.
    bool candidate(int x, int y) {
        ++probes;
        if (x == 0) {
            ++axes;
            if (y % 4 != 3) return false;
            for (int d = 3; d * d <= y; d += 2)
                if (y % d == 0) return false;
            ++retained;
            return true;
        }
        const U n = U(x) * x + U(y) * y;
        if (n % 2 == 0) {
            ++parity;
            return false;
        }
        for (int d = 3; d <= 79; d += 2)
            if (n % d == 0) {
                ++divisors;
                return false;
            }
        if (fermat_residue(n) != 1) {
            ++fermat;
            return false;
        }
        ++retained;
        return true;
    }
    bool keep(int x, int y, Byte &slot) {
        if (!(slot & (failed | passed))) slot |= candidate(x, y) ? passed : failed;
        return slot & passed;
    }
    // The same site can appear in up to thirteen differences. Inspect all
    // its potentially outgoing jumps at the first visit, then skip repeats.
    void examine(int x, int y) {
        Byte &here = state(x, y);
        if (here & visited) return;
        need(here & inside, "outside an asserted interval");
        here |= visited;
        ++danger;
        if (!keep(x, y, here)) return;
        ++inside_retained;
        for (int a = -6; a <= 6; ++a)
            for (int b = -6; b <= 6; ++b) {
                if ((a == 0 && b == 0) || a * a + b * b > 36 || x + a < 0) continue;
                Byte &there = state(x + a, y + b);
                if (there & inside) continue;
                ++pairs;
                if (keep(x + a, y + b, there)) {
                    std::cerr << "retained pair across cut (" << x << "," << y << ") (" << x + a
                              << "," << y + b << ")\n";
                    throw std::runtime_error("unresolved jump");
                }
            }
    }
    // For a horizontal displacement a, a center y is safe if every ordinate
    // in [y-d,y+d] belongs to the target column. Each [l,h) there contributes
    // exactly [l+d,h-d) safe centers, ignoring empty contributions.
    void difference(int x, const Intervals &source, const Intervals &target, int d) {
        std::size_t i = 0;
        for (std::size_t k = 0; k < source.size(); k += 2) {
            int y = source[k], stop = source[k + 1];
            while (i < target.size() && target[i + 1] - d <= y) i += 2;
            for (std::size_t j = i; j < target.size() && y < stop; j += 2) {
                const int a = target[j] + d, b = target[j + 1] - d;
                if (a >= stop) break;
                if (a >= b) continue;
                while (y < a) examine(x, y++);
                y = std::max(y, b);
            }
            while (y < stop) examine(x, y++);
        }
    }
    void run() {
        for (int z = std::max(0, cut.xlo - 6); z < cut.xlo + 6; ++z) load(z);
        for (int x = cut.xlo; x <= cut.xhi; ++x) {
            load(x + 6);
            for (int a = -6; a <= 6; ++a)
                if (x + a >= 0) {
                    int d = 0;
                    while (a * a + (d + 1) * (d + 1) <= 36) ++d;
                    difference(x, cut.at(x), cut.at(x + a), d);
                }
        }
    }
    void report(int sx, int sy) const {
        std::cout << "{\n  \"schema\":\"folded-cut-check-v1\", \"k_sq\":36, \"seed\":[" << sx << ","
                  << sy << "],\n"
                  << "  \"x_min\":" << cut.xlo << ", \"x_max\":" << cut.xhi
                  << ", \"y_min\":" << cut.ylo << ", \"y_max\":" << cut.yhi - 1 << ",\n"
                  << "  \"outline_steps\":" << cut.steps << ", \"horizontal_events\":" << cut.events
                  << ", \"intervals\":" << cut.intervals << ", \"area\":" << cut.area << ",\n"
                  << "  \"boundary_sites\":" << danger
                  << ", \"retained_inside_boundary\":" << inside_retained
                  << ", \"outside_pairs_from_retained\":" << pairs << ",\n"
                  << "  \"tested_sites\":" << probes << ", \"axis_tests\":" << axes
                  << ", \"even_norm_rejections\":" << parity
                  << ", \"odd_factor_rejections\":" << divisors
                  << ", \"fermat_rejections\":" << fermat << ", \"retained\":" << retained
                  << ",\n  \"result\":\"SEPARATED\"\n}\n";
    }
};
} // namespace

int main(int argc, char **argv) {
    try {
        need(argc == 2 || argc == 4, "usage: check_cut outline.bin [seed_x seed_y]");
        auto coord = [](std::string s) {
            int n = 0;
            need(!s.empty() && s.size() <= 8, "invalid coordinate");
            for (char c : s) {
                need(c >= '0' && c <= '9', "invalid digit");
                n = n * 10 + c - '0';
            }
            return n;
        };
        const int sx = argc == 2 ? 40589 : coord(argv[2]),
                  sy = argc == 2 ? 66869520 : coord(argv[3]);
        const Cut cut(argv[1]);
        need(cut.contains(sx, sy), "seed outside");
        need(!cut.contains(0, 0) && !cut.contains(1, 1), "origin start inside");
        Check check(cut);
        check.run();
        check.report(sx, sy);
        std::cout.flush();
        need(bool(std::cout), "writing report");
    } catch (const std::exception &e) {
        std::cerr << "error: " << e.what() << "\n";
        return 2;
    }
}
