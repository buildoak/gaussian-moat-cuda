// Rebuild the first column of nine K36 annuli without any tile reports.
// For a direct check, store a label per lattice site and use BFS.
#include <algorithm>
#include <array>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <utility>
#include <vector>

namespace {
using U = std::uint64_t;
constexpr int r = 80000000, smallest = 15782, largest = 15790;
constexpr int side = 256, c = 6, left_edge = side - c, width = side + c + 1;
constexpr int size = width * (largest + 1);

constexpr U square(int x) { return U(x) * U(x); }
constexpr U norm(int p) { return square(r + p / width) + square(p % width); }

U product(U x, U y, U m) { return U(__uint128_t(x) * y % m); }

U power(U a, U k, U m) {
    U p = 1;
    for (; k; k >>= 1, a = product(a, a, m))
        if (k & 1) p = product(p, a, m);
    return p;
}

bool gaussian(int p) {
    int x = p % width, y = p / width + r;
    if (x == 0) {
        if (y % 4 != 3) return false;
        for (int a = 3; a * a <= y; a += 2)
            if (y % a == 0) return false;
        return true;
    }
    // The first twelve prime bases suffice in this range.
    // See Sorenson and Webster, Theorem 1.1.
    U m = norm(p);
    if (m <= 99 || m >= (U(1) << 54))
        throw std::runtime_error("Primality test outside its domain");
    if (!(m & 1)) return false;
    for (int a = 3; a <= 99; a += 2)
        if (m % a == 0) return false;
    U k = m - 1;
    while (!(k & 1)) k >>= 1;
    for (int a : {2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37}) {
        U b = power(a, k, m);
        if (b == 1 || b == m - 1) continue;
        for (U d = k; d < (m - 1) / 2 && b != m - 1; d *= 2)
            b = product(b, b, m);
        if (b != m - 1) return false;
    }
    return true;
}

// A tag of -1 means unavailable, zero means present but unvisited.
std::vector<int> primes, strip;
std::vector<int> group(size), contact(size), queue;
std::vector<int> flags;
std::vector<std::pair<int, int>> steps;
int W;

// All rows are indexed relative to r. The left edge of the requested
// rectangle is either x=0 (the whole column) or x=250 (just the strip).
int flood(int p, int key, int left, int low, int high, std::vector<int>& tags) {
    queue.clear();
    queue.push_back(p);
    tags[p] = key;
    int mask = 0;
    for (std::size_t i = 0; i < queue.size(); ++i) {
        const int u = queue[i], y = u / width, x = u % width;
        if (norm(u) <= square(r + c)) mask |= 1;
        if (norm(u) >= square(r + W - c)) mask |= 2;
        for (auto [a, b] : steps) {
            if (x + a < left || x + a >= width || y + b < low || y + b > high)
                continue;
            int v = u + a + b * width;
            if (tags[v] == 0) {
                queue.push_back(v);
                tags[v] = key;
            }
        }
    }
    return mask;
}

void replay() {
    std::fill(group.begin(), group.end(), -1);
    std::fill(contact.begin(), contact.end(), -1);
    int count = 0, shared = 0, band_components = 0;
    for (int z : primes) {
        if (norm(z) > square(r + W)) continue;
        ++count;
        group[z] = 0;
        if (z % width >= left_edge) {
            ++shared;
            contact[z] = 0;
        }
    }
    // Search the whole first column. Include groups with no ports.
    flags.assign(1, 0);
    for (int z : primes)
        if (group[z] == 0)
            flags.push_back(flood(z, int(flags.size()), 0, 0, W, group));

    // Now search the right strip as one piece from bottom to top.
    for (int z : strip)
        if (contact[z] == 0)
            flood(z, ++band_components, left_edge, 0, W, contact);

    // Finally search each face separately. A first visit in y,x order
    // gives the representative of one right port. Look up its full class.
    int active = 0, slots = 0, last_size = 0;
    std::array<int, 4> hist{};
    std::vector<int> compact(flags.size());
    for (int j = r / side - 1; j <= (r + W) / side; ++j) {
        int low = std::max(0, j * side - c - r);
        int high = std::min(W, (j + 1) * side + c - r);
        std::fill(contact.begin() + low * width,
                  contact.begin() + (high + 1) * width, -1);
        auto begin = std::lower_bound(strip.begin(), strip.end(), low * width);
        auto end = std::lower_bound(strip.begin(), strip.end(), (high + 1) * width);
        for (auto i = begin; i != end; ++i)
            if (group[*i] > 0) contact[*i] = 0;
        int ordinal = 0;
        for (auto i = begin; i != end; ++i) {
            if (contact[*i] != 0) continue;
            int label = group[*i], flag = flags[label];
            if (!compact[label]) {
                compact[label] = ++active;
                ++hist[flag];
            }
            flood(*i, ++ordinal, left_edge, low, high, contact);
            for (int z : queue)
                if (group[z] != label) throw std::runtime_error("Split contact");
            ++slots;
            std::cout << W << ',' << j << ',' << ordinal << ','
                      << compact[label] << ',' << flag << '\n';
            if (j == 312561 && ordinal == 11) {
                last_size = int(queue.size());
                if (*i % width != 255 || *i / width + r != 80015738)
                    throw std::runtime_error("Unexpected last representative");
                const int start = 15781 * width + 254;
                const auto in_port = [](int z) {
                    return std::find(queue.begin(), queue.end(), z) != queue.end();
                };
                if (!in_port(start) || (W == smallest && norm(start) < square(r + W - c))
                    || (W == largest && norm(start) >= square(r + W - c)))
                    throw std::runtime_error("Wrong old collar witness");
                if (W == largest) {
                    auto edge = [&](int u, int v, int expected) {
                        int a = u % width - v % width, b = u / width - v / width;
                        if (!in_port(v) || norm(v) < square(r + W - c)
                            || norm(v) <= square(r + smallest)
                            || a * a + b * b != expected || expected > c * c)
                            throw std::runtime_error("Wrong new excursion");
                    };
                    edge(start, 15784 * width + 251, 18);
                    edge(15784 * width + 251, 15789 * width + 250, 26);
                    edge(start, 15785 * width + 258, 32);
                    edge(15785 * width + 258, 15789 * width + 256, 20);
                }
                for (int z : queue) {
                    if (norm(z) <= square(r + smallest)) continue;
                    std::cerr << "New point in last port, W=" << W << "  ("
                              << z % width << ',' << r + z / width << ")\n";
                }
            }
        }
    }
    if (slots != 1175 || active != 714 || band_components != 1068)
        throw std::runtime_error("Frontier counts differ");
    if (W == smallest && (count != 144964 || flags.size() != 5614 ||
                          shared != 7333 || last_size != 28))
        throw std::runtime_error("Narrow example differs");
    if (W == largest && (count != 145048 || flags.size() != 5612 ||
                         shared != 7337 || last_size != 32))
        throw std::runtime_error("Wide example differs");
    std::cerr << "Width " << W << ", primes " << count
              << ", components " << flags.size() - 1
              << ", strip primes " << shared << ", strip components " << band_components
              << ", right entries " << slots << ", live " << active << ", marks";
    for (int n : hist) std::cerr << ' ' << n;
    std::cerr << ", last port " << last_size << '\n';
}
}  // namespace

int main() {
    // For x <= 262, all y < r in the octant lie inside the inner disk.
    static_assert(square(width - 1) + square(r - 1) < square(r));
    static_assert(r % side == 0);  // Include the tile ending at y=r.
    for (int a = -c; a <= c; ++a)
        for (int b = -c; b <= c; ++b)
            if (a * a + b * b <= c * c && (a || b)) steps.emplace_back(a, b);
    // Generate just once. Each smaller shell clips this same set.
    for (int z = 0; z < size; ++z) {
        if (norm(z) > square(r + largest) || !gaussian(z)) continue;
        primes.push_back(z);
        if (z % width >= left_edge) strip.push_back(z);
    }
    for (const int w : {smallest, largest}) { W = w; replay(); }
    if (!std::cout.flush()) throw std::runtime_error("Cannot write frontier");
}
