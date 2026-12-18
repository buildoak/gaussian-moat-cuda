// Propose two nested regions from the old outline. The proof needs only
// the regions. All intervals here and in the output have closed ends.
#include <algorithm>
#include <cstdlib>
#include <cstdio>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace {
using U = std::uint64_t;
using Interval = std::pair<int, int>;
using Column = std::vector<Interval>;
using Drawing = std::vector<Column>;
// Maximum vertical displacement for each absolute horizontal displacement.
using Brush = std::vector<int>;
const Brush disk   = {6, 5, 5, 5, 4, 3, 0};
const Brush square = {4, 4, 4, 4, 4};

void require(bool ok, const char* message) {
    if (!ok) throw std::runtime_error(message);
}

// The old file traces lattice corners. A horizontal step contributes
// one toggle in a column. Equal toggles cancel in pairs.
Drawing read_cut(const char* name) {
    std::ifstream in(name, std::ios::binary);
    char header[96];
    require(in.getline(header, sizeof(header)) && !in.eof() &&
            std::string(header, in.gcount()-1) == "gaussian-cut-v1 29891 66960015 3367064",
            "expected the outline in verification/island");
    std::vector<std::vector<int>> toggles(107865);
    int x = 29891, y = 66960015;
    for (int i = 0; i < 3367064/4; ++i) {
        int bits = in.get();
        require(bits >= 0, "truncated outline");
        for (int j = 0; j < 4; ++j, bits >>= 2) {
            const int before = x;
            switch (bits & 3) {
                case 0: ++x; break;
                case 1: ++y; break;
                case 2: --x; break;
                case 3: --y; break;
            }
            require(0 <= x && x <= int(toggles.size()) && 66845892 <= y && y <= 66960015,
                    "outside the recorded rectangle");
            if (before != x) toggles[std::min(before, x)].push_back(y);
        }
    }
    require(x == 29891 && y == 66960015, "open outline");
    require(in.get() == EOF && in.eof() && !in.bad(), "trailing data");
    Drawing d(toggles.size());
    for (std::size_t i = 0; i < toggles.size(); ++i) {
        auto& t = toggles[i];
        std::sort(t.begin(), t.end());
        std::size_t k = 0;
        for (int v : t) {
            if (k && t[k-1] == v) --k;
            else t[k++] = v;
        }
        require(k % 2 == 0, "unpaired toggle");
        for (std::size_t j = 0; j < k; j += 2) d[i].emplace_back(t[j], t[j+1]-1);
    }
    return d;
}

void merge(Column& a) {
    std::sort(a.begin(), a.end());
    std::size_t k = 0;
    for (auto [lo, hi] : a) {
        if (k && a[k-1].second + 1 >= lo)
            a[k-1].second = std::max(a[k-1].second, hi);
        else a[k++] = {lo, hi};
    }
    a.resize(k);
    if (a.capacity() > 4*a.size()) a.shrink_to_fit();
}

// Keep the sites in u whose entire vertical reach fits into v.
Column supported(const Column& u, const Column& v, int reach) {
    Column keep;
    std::size_t i = 0, j = 0;
    while (i < u.size() && j < v.size()) {
        const int lo = std::max(u[i].first, v[j].first + reach);
        const int hi = std::min(u[i].second, v[j].second - reach);
        if (lo <= hi) keep.emplace_back(lo, hi);
        if (u[i].second <= v[j].second - reach) ++i;
        else ++j;
    }
    return keep;
}

// A point belongs to the interior when the whole brush in the
// folded half-plane fits. Negative target columns impose no constraint.
Drawing interior(const Drawing& d, const Brush& brush = disk) {
    Drawing inside(d.size());
    const int r = int(brush.size()) - 1;
    for (int x = 0; x+r < int(d.size()); ++x) {
        Column keep = d[x];
        for (int dx = std::max(-r, -x); dx <= r && !keep.empty(); ++dx)
            keep = supported(keep, d[x+dx], brush[std::abs(dx)]);
        inside[x] = std::move(keep);
    }
    return inside;
}

Drawing expand(const Drawing& d, const Brush& brush = disk) {
    const int r = int(brush.size()) - 1;
    Drawing out(d.size()+r);
    for (int x = 0; x < int(out.size()); ++x) {
        Column& a = out[x];
        for (int dx = -r; dx <= r; ++dx) {
            if (x+dx < 0 || x+dx >= int(d.size())) continue;
            const int h = brush[std::abs(dx)];
            for (auto [lo,hi] : d[x+dx]) a.emplace_back(lo-h, hi+h);
        }
        merge(a);
    }
    while (!out.empty() && out.back().empty()) out.pop_back();
    return out;
}

Column difference(const Column& outer, const Column& inner) {
    Column delta;
    std::size_t i = 0;
    for (auto [lo,hi] : outer) {
        while (i < inner.size() && inner[i].first <= hi) {
            const auto [a,b] = inner[i++];
            require(lo <= a && b <= hi, "intervals not nested");
            if (lo < a) delta.emplace_back(lo,a-1);
            lo = b+1;
        }
        if (lo <= hi) delta.emplace_back(lo,hi);
    }
    require(i == inner.size(), "leftover inner interval");
    return delta;
}

// All primes survive this filter. It is harmless to keep a composite
// if the final drawing can still be certified.
bool candidate(int x, int y) {
    if (x == 0) {
        if (y % 4 != 3) return false;
        for (int d = 3; d*d <= y; d += 2)
            if (y%d == 0) return false;
        return true;
    }
    const U n = U(x)*x + U(y)*y;
    if (n%2 == 0) return false;
    for (int d : {3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,59,61,67,71,73,79})
        if (n%d == 0) return false;
    U base = 2, r = 1;
    for (U k = n-1; k; k >>= 1) {
        if (k & 1) r = U(__uint128_t(r)*base % n);
        base = U(__uint128_t(base)*base % n);
    }
    return r == 1;
}

Column candidates(int x, const Column& spans) {
    Column found;
    for (auto [lo, hi] : spans)
        for (int y = lo; y <= hi; ++y)
            if (candidate(x, y)) found.emplace_back(y, y);
    return found;
}

Drawing propose(const Drawing& c) {
    // Remove any takeoff that could send the impala to a prime outside C.
    Drawing bad = expand(c);
    for (std::size_t x = 0; x < bad.size(); ++x)
        bad[x] = candidates(int(x), x < c.size() ? difference(bad[x], c[x]) : bad[x]);
    bad = expand(bad);
    bad.resize(c.size());
    Drawing safe(c.size());
    for (std::size_t x = 0; x < c.size(); ++x)
        safe[x] = difference(c[x], supported(c[x], bad[x], 0));

    // Keep the union of all 9 by 9 squares that fit. This smooths the
    // drawing. Restore the deep interior and every possible prime in C.
    Drawing smooth = expand(interior(safe, square), square);
    smooth.resize(c.size());
    Drawing takeoff = interior(c);
    for (std::size_t x = 0; x < c.size(); ++x) {
        auto& t = takeoff[x];
        const auto edge = candidates(int(x), difference(c[x], t));
        t.insert(t.end(), edge.begin(), edge.end());
        t.insert(t.end(), smooth[x].begin(), smooth[x].end());
        merge(t);
    }
    return expand(takeoff);
}

void report(const char* name, const Drawing& d) {
    U area = 0, n = 0, maximum = 0;
    for (const auto& col : d) {
        n += col.size();
        maximum = std::max<U>(maximum,col.size());
        for (auto [lo,hi] : col) area += hi-lo+1;
    }
    std::cerr << name << "   columns " << d.size() << "   intervals " << n
              << "   largest column " << maximum << "   sites " << area << '\n';
}

void write(const Drawing& a, const Drawing& b) {
    U count = 0, n = 0, maximum = 0;
    for (std::size_t x = 0; x < b.size(); ++x) {
        U sites = 0;
        for (auto [lo,hi] : difference(b[x],a[x])) {
            ++n;
            sites += hi-lo+1;
        }
        count += sites;
        maximum = std::max(maximum,sites);
        std::cout << x;
        for (const auto* c : {&a[x], &b[x]}) {
            std::cout << ' ' << c->size();
            for (auto [lo,hi] : *c) std::cout << ' ' << lo << ' ' << hi;
        }
        std::cout << '\n';
    }
    std::cout.flush();
    require(bool(std::cout), "write failed");
    std::cerr << "B minus A   sites " << count << "   intervals " << n
              << "   maximum sites in one column " << maximum << '\n';
}
}  // namespace

int main(int argc, char** argv) {
    try {
        std::ios::sync_with_stdio(false);
        require(argc == 2, "usage: propose /path/to/island.cut");
        const Drawing c = read_cut(argv[1]);
        report("C", c);
        const Drawing b = propose(c);
        const Drawing a = interior(b);
        report("A", a);
        report("B", b);
        write(a,b);
    } catch (const std::exception& e) {
        std::cerr << "error: " << e.what() << '\n';
        return 2;
    }
}
