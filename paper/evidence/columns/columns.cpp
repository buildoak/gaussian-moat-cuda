// The 259 letters in Appendix C.5. A separate CPU computation.
// c++ -std=c++20 -O2 columns.cpp -o columns && ./columns
#include <algorithm>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

namespace {
using std::vector;
using I = std::int64_t;
constexpr int low = 60000000, high = 60032768, K = 40;
constexpr int first = 256 + 6, both = 512 + 6, H = high - low + 1;
constexpr int size = (both + 1) * H;
constexpr I sq(I x) { return x * x; }
static_assert(sq(low - 1) + sq(both) < sq(low));
static_assert(sq(14 * high) < INT64_MAX && sq(high) + sq(both) < INT64_MAX);
void need(bool yes, const char *message) {
    if (!yes)
        throw std::runtime_error(message);
}

// Store the rectangle by verticals. A site outside the ring stays blank.
constexpr int at(int x, int y) { return x * H + (y - low); }
int x(int i) { return i / H; }
int y(int i) { return low + i % H; }
I norm(int i) { return sq(x(i)) + sq(y(i)); }
bool close(I gap, I r) {
    // For a gap above 14r the inequality fails. Squaring that large
    // gap directly could overflow even though the right side fits.
    return gap <= 0 || (gap <= 14 * r && sq(gap) <= 4 * K * sq(r));
}
bool inner(int i) { return close(norm(i) - sq(low) - K, low); }
bool outer(int i) { return close(sq(high) + K - norm(i), high); }

int sqrt_minus_one(int p) {
    for (I a = 2; a < p; a++) {
        I b = a, r = 1;
        for (int d = (p - 1) / 4; d; d >>= 1) {
            if (d & 1)
                r = r * b % p;
            b = b * b % p;
        }
        if (r * r % p == p - 1)
            return int(r);
    }
    throw std::runtime_error("no root");
}

// No probable-prime tests. Sieve by every ordinary prime up to
// the outer radius. Every off-axis norm here is larger than that.
vector<unsigned char> sieve(vector<int> *divisors = nullptr) {
    vector<unsigned char> rational(high + 1, 1), prime(size, 1);
    // For the three lower bounds in F.3 keep the first prime that
    // crosses out each off-axis site. The axis is handled separately.
    if (divisors)
        divisors->assign(size, 0);
    const auto cancel = [&](int i, int p) {
        if (divisors && prime[i])
            (*divisors)[i] = p;
        prime[i] = 0;
    };
    rational[0] = rational[1] = 0;
    for (int p = 2; sq(p) <= high; p++)
        if (rational[p])
            for (int n = p * p; n <= high; n += p)
                rational[n] = 0;
    for (int b = low; b <= high; b++)
        prime[at(0, b)] = rational[b] && b % 4 == 3;
    for (int a = 1; a <= both; a++) {
        prime[at(a, high)] = 0;
        // The only point on the top row in this annulus is on the axis.
        for (int b = low + (a & 1); b < high; b += 2)
            cancel(at(a, b), 2);
    }
    for (int p = 3; p <= high; p += 2)
        if (rational[p]) {
            const int m = low % p;
            if (p % 4 == 3) {
                for (int a = p; a <= both; a += p)
                    for (int b = m ? p - m : 0; b < H; b += p)
                        cancel(a * H + b, p);
            } else {
                const int r = sqrt_minus_one(p);
                // b is the offset from the bottom row. Its two possible
                // residues are -low ± a*r mod p. Update both by addition.
                int u = m ? p - m : 0, v = u;
                for (int a = 1; a <= both; a++) {
                    u += r;
                    if (u >= p)
                        u -= p;
                    v -= r;
                    if (v < 0)
                        v += p;
                    for (int b = u; b < H; b += p)
                        cancel(a * H + b, p);
                    if (v != u)
                        for (int b = v; b < H; b += p)
                            cancel(a * H + b, p);
                }
            }
        }
    return prime;
}

std::string name(int i) { return "(" + std::to_string(x(i)) + "," + std::to_string(y(i)) + ")"; }

// Columns of the small separating region. We can always examine the
// whole drawing between these horizontal lines. Each column of A
// or B includes every lattice site at or below its top height.
constexpr int lower = 60010407, upper = 60010470;
constexpr int tip = 450, heightZ = 60010451;
using Roof = vector<int>;

Roof offset(const Roof &roof, bool up) {
    Roof ans = roof;
    for (int i = 0; i <= tip; i++) {
        for (int j = std::max(i - 6, 0); j <= std::min(i + 6, tip); j++) {
            int rise = 0;
            while (sq(i - j) + sq(rise + 1) <= K)
                ++rise;
            ans[i] = up ? std::max(ans[i], roof[j] + rise) : std::min(ans[i], roof[j] - rise);
        }
    }
    return ans;
}

int factor(I n) {
    if (n % 2 == 0)
        return 2;
    for (int d = 3; sq(d) <= n; d += 2)
        if (n % d == 0)
            return d;
    throw std::runtime_error("missing proper divisor");
}

void boundary(const vector<unsigned char> &prime, bool write) {
    Roof a(tip + 1, lower), b;
    bool changed;
    do {
        b = offset(a, true);
        changed = false;
        for (int i = 0; i <= tip; i++) {
            need(b[i] <= upper, "no cut");
            for (int j = a[i] + 1; j <= b[i]; j++) {
                if (i == tip && j == heightZ)
                    continue;
                if (prime[at(i, j)]) {
                    a[i] = j;
                    changed = true;
                }
            }
        }
    } while (changed);
    // Raise A as high as the current B permits. This saves divisors.
    a = offset(b, false);
    need(offset(a, true) == b, "roof mismatch");
    const int strips =
        std::accumulate(b.begin(), b.end(), 0LL) - std::accumulate(a.begin(), a.end(), 0LL);
    std::cout << "Sites between the two lines " << strips << '\n';
    need(strips == 4112 && a[tip] < heightZ && heightZ <= b[tip], "cut changed");
    if (!write)
        return;
    std::ofstream shape("boundary.json"), divs("divisors.txt"), fan("neighborhood.txt");
    auto put = [&](const Roof &roof) {
        for (int i = 0; i <= tip; i++)
            shape << (i ? "," : "") << roof[i];
    };
    shape << "{\"A\":[";
    put(a);
    shape << "],\"B\":[";
    put(b);
    shape << "]}\n";
    for (int i = 0; i <= tip; i++) {
        divs << i;
        for (int j = a[i] + 1; j <= b[i]; ++j) {
            if (i == tip && j == heightZ)
                continue;
            int d = i ? factor(sq(i) + sq(j)) : (j % 4 == 3 ? factor(j) : 0);
            divs << " " << d;
        }
        divs << '\n';
    }
    // For the last jump we also need to know which primes can
    // reach Z. Omit the three known primes and off-disk positions.
    for (int i = tip - 6; i <= tip; i++) {
        fan << i;
        for (int j = heightZ - 6; j <= heightZ + 6; j++) {
            I d = sq(i - tip) + sq(j - heightZ);
            bool skip = d > K || d == 0 || (i == 449 && (j == 60010446 || j == 60010454));
            fan << " " << (skip ? 0 : factor(sq(i) + sq(j)));
        }
        fan << '\n';
    }
    shape.close();
    divs.close();
    fan.close();
    need(shape.good() && divs.good() && fan.good(), "writing the cut failed");
}

struct Graph {
    // IDs increase with x and then y. We keep the lattice address of
    // each prime and conversely store -1 at all other addresses.
    vector<int> site, id = vector<int>(size, -1);
    vector<std::pair<int, int>> steps;
    explicit Graph(const vector<unsigned char> &prime) {
        for (int i = 0; i < size; i++)
            if (prime[i]) {
                need(sq(low) <= norm(i) && norm(i) <= sq(high), "point outside");
                id[i] = int(site.size());
                site.push_back(i);
            }
        for (int a = -6; a <= 6; a++)
            for (int b = -6; b <= 6; b++)
                if (0 < sq(a) + sq(b) && sq(a) + sq(b) <= K)
                    steps.emplace_back(a, b);
        need(steps.size() == 128, "jump count");
    }
    template <class F> void neighbours(int v, int xmax, F f) const {
        int a = x(site[v]), b = y(site[v]);
        for (auto [da, db] : steps) {
            int c = a + da, d = b + db;
            if (c < 0 || d < low || c > xmax || d > high)
                continue;
            int w = id[at(c, d)];
            if (w >= 0)
                f(w);
        }
    }

    // Add one vertical at a time. The first moment a group touches
    // both collars gives us a candidate for the narrowest strip.
    int minimum() const {
        vector<int> parent(site.size(), -1), mark(site.size());
        auto find = [&](int v) {
            while (parent[v] >= 0)
                v = parent[v];
            return v;
        };
        for (int v = 0; v < int(site.size()); v++) {
            int h = v;
            mark[h] = inner(site[v]) + 2 * outer(site[v]);
            neighbours(v, x(site[v]), [&](int w) {
                if (w >= v)
                    return;
                int t = find(w);
                if (t == h)
                    return;
                if (parent[t] < parent[h])
                    std::swap(t, h);
                parent[h] += parent[t];
                parent[t] = h;
                mark[h] |= mark[t];
            });
            if (mark[h] == 3) {
                std::cout << "First connecting site in coordinate order " << name(site[v]) << '\n';
                return x(site[v]);
            }
        }
        throw std::runtime_error("no crossing");
    }

    vector<int> bfs(int xmax, const char *file = nullptr) const {
        need(xmax >= 0 && xmax <= both, "width");
        const int N =
            int(std::upper_bound(site.begin(), site.end(), at(xmax, high)) - site.begin());
        // Put all legal starts in the queue. The first goal reached
        // has the smallest distance from this entire set of starts.
        vector<int> queue, dist(N, -1), parent(N, -1);
        int starts = 0, goals = 0, ends = 0, tip = -1;
        for (int v = 0; v < N; v++) {
            starts += inner(site[v]);
            goals += outer(site[v]);
            if (inner(site[v])) {
                queue.push_back(v);
                dist[v] = 0;
            }
        }
        for (int j = 0; j < int(queue.size()); j++) {
            int v = queue[j];
            if (outer(site[v])) {
                if (tip < 0)
                    tip = v;
                ends += dist[v] == dist[tip];
            }
            neighbours(v, xmax, [&](int w) {
                if (dist[w] < 0) {
                    dist[w] = dist[v] + 1;
                    parent[w] = v;
                    queue.push_back(w);
                }
            });
        }
        int peak = -1, edges = 0;
        // Verify the distances. Every marked vertex has a descending
        // chain to a start. Every edge has endpoints with labels at most
        // one apart. No edge goes from the marked set to its complement.
        for (int v = 0; v < N; v++) {
            int z = site[v];
            bool desc = false;
            need(inner(z) == (dist[v] == 0), "wrong sources");
            neighbours(v, xmax, [&](int w) {
                edges += (v < w);
                desc |= (dist[w] + 1 == dist[v]);
                need((dist[v] < 0) == (dist[w] < 0) && dist[v] <= dist[w] + 1, "bad edge");
            });
            if (dist[v] < 0)
                continue;
            need(dist[v] == 0 || desc, "missing predecessor");
            need(!outer(z) || (tip != -1 && dist[v] >= dist[tip]), "closer goal");
            if (peak < 0 || norm(z) > norm(peak))
                peak = z;
        }
        std::cout << "x <= " << xmax << "   primes " << N << "   edges " << edges << "   starts "
                  << starts << "   finishes " << goals << "   reached " << queue.size()
                  << "   peak " << name(peak) << '\n';
        vector<int> path;
        if (tip < 0) {
            need(!file, "expected a path");
            return path;
        }
        for (int v = tip; v >= 0; v = parent[v])
            path.push_back(site[v]);
        std::reverse(path.begin(), path.end());
        int maxx = 0, inward = 0, axis = 0;
        for (int i = 0; i < int(path.size()); i++) {
            int z = path[i];
            maxx = std::max(x(z), maxx);
            inward += (i > 0 && norm(z) < norm(path[i - 1]));
            axis += x(z) == 0;
        }
        std::cout << "  " << dist[tip] << " jumps   " << name(path.front()) << " to "
                  << name(path.back()) << "   earliest finishes " << ends << "   max x " << maxx
                  << "   inward " << inward << "   axis " << axis << '\n';
        if (file) {
            std::ofstream out(file);
            out << "{\n  \"schema_version\":1, \"k_sq\":40, \"region\":\"full-octant\",\n";
            out << "  \"r_inner\":" << low << ", \"r_outer\":" << high << ",\n";
            out << "  \"source\":\"first two columns, x <= " << xmax << "\",\n  \"path\":[\n";
            for (unsigned i = 0; i < path.size(); i++) {
                out << "    {\"a\":" << x(path[i]) << ",\"b\":" << y(path[i]) << "}";
                out << (i + 1 == path.size() ? "\n" : ",\n");
            }
            out << "  ]\n}\n";
            out.close();
            need(out.good(), "could not write path");
        }
        return path;
    }
};
} // namespace
int main(int argc, char **argv) try {
    if (argc == 2 && std::string(argv[1]) == "--divisors") {
        std::ios_base::sync_with_stdio(false);
        vector<int> witnesses;
        sieve(&witnesses);
        for (int a = 1; a <= both; ++a)
            for (int b = low; b < high; ++b)
                std::cout << witnesses[at(a, b)] << ((b - low + 1) % 4096 ? ' ' : '\n');
        std::cout.flush();
        need(std::cout.good(), "writing the divisors failed");
        return 0;
    }
    const bool save = (argc == 2 && std::string(argv[1]) == "--write");
    need(argc == 1 || save, "usage: columns [--write | --divisors]");
    if (save)
        for (const char *name :
             {"boundary.json", "divisors.txt", "neighborhood.txt", "narrow.json", "two.json"})
            need(!std::filesystem::exists(name), "use --write in a fresh directory");
    auto prime = sieve();
    Graph g(prime);
    std::cout << "Axis primes " << std::count(prime.begin(), prime.begin() + H, 1) << '\n';
    int m = g.minimum();
    need(m == tip, "unexpected narrowest strip");
    need(g.bfs(first).empty(), "one column already enough");
    need(g.bfs(m - 1).empty(), "cutoff overestimated");
    auto thin = g.bfs(m, save ? "narrow.json" : nullptr);
    need(thin.size() == 8427 && thin[2687] == at(tip, heightZ), "check the narrow walk");
    need(g.bfs(509).size() == 8418, "check the penultimate limit");
    need(g.bfs(510).size() == 8416, "check where the shortest count is attained");
    auto wide = g.bfs(both, save ? "two.json" : nullptr);
    need(wide.size() == 8416 && thin.front() == wide.front() && thin.back() == wide.back(),
         "check the two-column walk");
    boundary(prime, save);
    return 0;
} catch (const std::exception &e) {
    std::cerr << e.what() << '\n';
    return 1;
}
