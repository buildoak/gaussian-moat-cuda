// The shortest walks in the first two columns, with and without Z.
// c++ -O3 -std=c++17 fastest.cpp -o fastest && ./fastest --numbers

#include <algorithm>
#include <array>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>
#include <vector>

namespace {
using std::vector;
using U = std::uint64_t;
using Wide = __uint128_t;

void need(bool ok, const char *why) {
    if (!ok)
        throw std::runtime_error(why);
}

constexpr int inner = 60'000'000, outer = 60'032'768, cap = 518;
constexpr int k = 40, pad = 6, stride = cap + 1 + 2 * pad;
constexpr int size = stride * (outer - inner + 1 + 2 * pad);
constexpr U square(int n) { return U(std::int64_t(n) * n); }
static_assert(square(inner - 1) + square(cap) < square(inner));

// A six-site empty border lets us add any jump without wrapping around.
constexpr int site(int x, int y) { return (y - inner + pad) * stride + x + pad; }
int x(int z) { return z % stride - pad; }
int y(int z) { return z / stride - pad + inner; }
U norm(int z) { return square(x(z)) + square(y(z)); }

constexpr int A = site(444, 60'010'405), B = site(442, 60'010'533);
constexpr int P = site(449, 60'010'446), Z = site(450, 60'010'451), Q = site(449, 60'010'454);
constexpr int U1 = site(497, 60'010'428), V1 = site(497, 60'010'432);
constexpr int D = site(455, 60'010'478);

bool jumps(int a, int b) { return a != b && square(x(a) - x(b)) + square(y(a) - y(b)) <= k; }

bool collar(int z, bool outside) {
    U n = norm(z), r2 = square(outside ? outer : inner);
    if (!outside && n <= r2 + k)
        return true;
    U gap = outside ? r2 + k - n : n - r2 - k;
    return Wide(gap) * gap <= 4 * k * r2;
}

U power(U b, U e, U n) {
    U a = 1;
    while (e) {
        if (e & 1)
            a = U(Wide(a) * b % n);
        b = U(Wide(b) * b % n);
        e >>= 1;
    }
    return a;
}

// First give the impala extra places to land. Off the axis we need
// only the easy direction of Fermat's theorem. No prime can fail.
bool candidate(int z) {
    if (!x(z)) {
        int n = y(z);
        if (n % 4 != 3)
            return false;
        for (int d = 3; d * d <= n; d += 2)
            if (n % d == 0)
                return false;
        return true;
    }
    U n = norm(z);
    for (U d : {2,  3,  5,  7,  11, 13, 17, 19, 23, 29, 31, 37, 41,
                43, 47, 53, 59, 61, 67, 71, 73, 79, 83, 89, 97})
        if (n % d == 0)
            return false;
    return power(2, n - 1, n) == 1 && power(3, n - 1, n) == 1;
}

// Then certify every landing on *every* shortest walk. We factor n-1
// by trial division. For each q^a exactly dividing n-1, find a unit
// whose order contains q^a. Thus the group of units has size n-1.
vector<int> trial_primes() {
    vector<bool> marked(outer + 1);
    vector<int> values;
    for (int i = 2; i <= outer; i++)
        if (!marked[i]) {
            values.push_back(i);
            if (i <= outer / i)
                for (int j = i * i; j <= outer; j += i)
                    marked[j] = true;
        }
    return values;
}

void prove(int z) {
    if (!x(z)) {
        need(candidate(z), "bad axis prime");
        return;
    }
    static const auto trial = trial_primes();
    U n = norm(z), left = n - 1;
    need(n <= square(outer), "outside ring");
    auto check = [&](U q) {
        for (U a = 2; a < 1000; a++) {
            need(power(a, n - 1, n) == 1, "composite on a shortest walk");
            if (power(a, (n - 1) / q, n) != 1)
                return;
        }
        throw std::runtime_error("need another witness");
    };
    for (int q : trial) {
        if (square(q) > left)
            break;
        if (left % q)
            continue;
        check(q);
        do {
            left /= q;
        } while (left % q == 0);
    }
    if (left > 1)
        check(left);
}

using Row = vector<int>;
using Drawing = vector<Row>;
using Mask = vector<unsigned char>;
constexpr int missing = 65000;
using Dist = vector<std::uint16_t>;

Dist distances(const Mask &dots, bool outside) {
    Row todo, offsets;
    for (int i = -6; i <= 6; i++)
        for (int j = -6; j <= 6; j++)
            if ((i || j) && i * i + j * j <= k)
                offsets.push_back(i + j * stride);
    need(offsets.size() == 128, "jump count");
    Dist d(size, missing);
    for (int z = 0; z < size; z++)
        if (dots[z] && collar(z, outside)) {
            todo.push_back(z);
            d[z] = 0;
        }
    std::cout << (outside ? "Outer" : "Inner") << " collar candidates " << todo.size() << '\n';
    for (std::size_t i = 0; i < todo.size(); i++) {
        int z = todo[i];
        need(d[z] + 1 < missing, "distance overflow");
        for (int w : offsets) {
            int v = z + w;
            if (dots[v] && d[v] == missing) {
                d[v] = d[z] + 1;
                todo.push_back(v);
            }
        }
    }
    return d;
}

// A shortest walk can visit z exactly when the two prices add to
// the minimum. In this case the first price gives the jump number.
Drawing fastest(const Mask &dots) {
    auto from = distances(dots, false), to = distances(dots, true);
    int n = missing;
    for (int z = 0; z < size; z++)
        n = std::min(n, from[z] + to[z]);
    need(n < missing, "no crossing");
    Drawing picture(n + 1);
    int count = 0, forced = 0;
    for (int z = 0; z < size; z++)
        if (from[z] + to[z] == n) {
            prove(z);
            picture[from[z]].push_back(z);
            count++;
        }
    for (auto &r : picture) {
        need(!r.empty(), "empty level");
        forced += r.size() == 1;
    }
    std::cout << n << " jumps, " << count << " sites on shortest walks, " << forced
              << " compulsory\n";
    for (int j : {0, n}) {
        std::cout << "  Jump " << j;
        for (int z : picture[j])
            std::cout << " (" << x(z) << ", " << y(z) << ")";
        std::cout << '\n';
    }
    return picture;
}

// The answers have hundreds of digits. Add and scale decimal strings.
using Count = std::string;
Count add(const Count &a, const Count &b, int scale = 1) {
    Count result;
    int carry = 0;
    int i = int(a.size()), j = int(b.size());
    while (i || j || carry) {
        if (i)
            carry += a[--i] - '0';
        if (j)
            carry += scale * (b[--j] - '0');
        result.push_back(char('0' + carry % 10));
        carry /= 10;
    }
    std::reverse(result.begin(), result.end());
    return result;
}
Count ways(const Drawing &picture, int start, int stop, int end_site = -1) {
    vector<Count> f(picture[start].size(), "1");
    for (int t = start + 1; t <= stop; t++) {
        vector<Count> g;
        for (int v : picture[t]) {
            Count n = "0";
            for (std::size_t i = 0; i < f.size(); ++i)
                if (jumps(picture[t - 1][i], v))
                    n = add(n, f[i]);
            need(n != "0", "missing predecessor");
            g.push_back(n);
        }
        f.swap(g);
    }
    Count total = "0";
    for (std::size_t i = 0; i < f.size(); ++i)
        if (end_site < 0 || picture[stop][i] == end_site)
            total = add(total, f[i]);
    return total;
}

constexpr int a = 2666, b = a + 34, shift = 8;
using Tally = std::array<int, 35>;

// The middle alone is small enough to enumerate. The first opportunity
// to rejoin this specific old walk need not be the same for the next one.
void compare(const Drawing &old, const Drawing &now, int j, int z, int first, Tally &counts) {
    const auto &layer = now[j + shift];
    if (j > a && !first && std::find(layer.begin(), layer.end(), z) != layer.end())
        first = j - a;
    if (j == b) {
        need(first > 0, "did not meet");
        counts[first]++;
        return;
    }
    for (int v : old[j + 1])
        if (jumps(z, v))
            compare(old, now, j + 1, v, first, counts);
}

void report(const Drawing &old, const Drawing &now, bool numbers) {
    need(old.size() == 8416 && now.size() == 8424, "lengths");
    need(old[a] == Row{A} && old[b] == Row{B}, "old meetings");
    need(std::equal(old.begin(), old.begin() + a + 1, now.begin()), "prefix");
    need(std::equal(old.begin() + b, old.end(), now.begin() + b + shift), "suffix");
    need(old[a + 15] == Row{Z} && old[a + 16] == Row{Q}, "old jumps");
    need(now[a + 16] == Row{U1} && now[a + 17] == Row{V1}, "new jumps");
    for (auto &r : now)
        for (int z : r)
            need(z != P && z != Q && z != Z, "isolated detour still present");
    need(now[a + 30] == Row{D}, "new meeting");
    need(ways(old, a, a + 22, D) == "192" && ways(now, a, a + 30) == "800" &&
             ways(now, a + 30, b + shift) == "4",
         "early reunion");
    need(ways(old, a, a + 14, P) == "16" && ways(old, a, a + 15) == "48", "ways to Z");
    need(ways(now, a, a + 16) == "20" && ways(now, a + 17, b + shift) == "160", "ways via U and V");
    auto left = ways(old, 0, a), right = ways(old, b, 8415);
    auto x1 = ways(old, 0, 8415), x2 = ways(now, 0, 8423);
    auto m1 = ways(old, a, b), m2 = ways(now, a, b + shift);
    need(m1 == "77568" && m2 == "3200", "middle counts");
    need(add("0", x1, 25) == add("0", x2, 606), "ratio");
    std::cout << "Same choices for the first " << a << " and last " << 8415 - b << " jumps.\n"
              << "At jump 2682 everyone is at Q before erasure and at U afterwards.\n"
              << "Middle choices " << m1 << " and " << m2 << ". Overall ratio 606/25.\n";
    auto show = [&](const char *label, const Count &s) {
        std::cout << label << " has " << s.size() << " digits";
        if (numbers)
            std::cout << "\n" << s;
        std::cout << '\n';
    };
    show("Prefix count", left);
    show("Suffix count", right);
    show("Original count", x1);
    show("Revised count", x2);
    Tally dist{};
    compare(old, now, a, A, 0, dist);
    std::cout << "First reunion opportunities among the " << m1 << " middle walks\n";
    Tally expected{};
    expected[22] = 768;
    expected[23] = 3072;
    expected[33] = expected[34] = 36864;
    need(dist == expected, "first meetings");
    for (int j = 1; j <= 34; j++)
        if (dist[j])
            std::cout << j << " to " << j + shift << " jumps: " << dist[j] << " walks, "
                      << dist[j] / 768 << " in 101\n";
}

} // namespace

int main(int argc, char **argv) try {
    bool numbers = argc == 2 && std::string(argv[1]) == "--numbers";
    need(argc == 1 || numbers, "usage: fastest [--numbers]");
    Mask dots(size);
    int sites = 0, total = 0;
    for (int h = inner; h <= outer; h++)
        for (int c = 0; c <= cap; c++) {
            int z = site(c, h);
            if (norm(z) > square(outer))
                continue;
            sites++;
            if (candidate(z)) {
                dots[z] = 1;
                total++;
            }
        }
    std::cout << sites << " positions in the ring, " << total << " candidates\nWith Z\n";
    need(dots[Z], "missing Z");
    auto old = fastest(dots);
    dots[Z] = 0;
    std::cout << "Without Z\n";
    auto now = fastest(dots);
    report(old, now, numbers);
    return 0;
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
