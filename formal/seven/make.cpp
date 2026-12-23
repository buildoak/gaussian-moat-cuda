// Generate suggestions for the two Lean proofs. Neither proof imports this code.
// Run make.py, which confines the three intermediate files to a fresh directory.
#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdlib>
#include <deque>
#include <fstream>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <utility>
#include <vector>

namespace {
using U = std::uint64_t;
using Board = std::vector<std::uint8_t>;
constexpr int x0 = 53926200, y0 = 59091900;
constexpr int width = 3000, height = 5400, size = width * height;
constexpr int cut = 53927534 - x0;
constexpr U inner = 80000000, outer = 80015790;
constexpr int target = (59097070 - y0) * width + 53927703 - x0;
constexpr std::uint8_t unseen = 255, excluded = 254;

void require(bool ok, const char *what) {
    if (!ok) throw std::runtime_error(what);
}
bool east(int p) { return p % width >= cut; }
bool margin(int p) {
    return p % width < 7 || p % width >= width - 7 ||
           p / width < 7 || p / width >= height - 7;
}
U norm(int p) {
    const U x = x0 + p % width, y = y0 + p / width;
    return x*x + y*y;
}
bool start(int p) { return norm(p) <= (inner+6)*(inner+6); }

std::vector<int> offsets(bool even_only) {
    std::vector<int> v;
    for (int a = -6; a <= 6; ++a)
        for (int b = -6; b <= 6; ++b)
            if (a*a+b*b <= 36 && (!even_only || (a+b)%2 == 0)) v.push_back(a+b*width);
    return v;
}

// Rebuild just the group of the target in the enlarged graph of D.4.
bool possible(int p, const std::vector<int>& small) {
    U n = norm(p);
    if (!(n%2) || n < inner*inner || n > outer*outer) return false;
    for (int q : small) if (n%q == 0) return false;
    U r = 1, a = 2;
    for (U k = n-1; k; k >>= 1) {
        if (k & 1) r = (__uint128_t(r)*a) % n;
        a = (__uint128_t(a)*a) % n;
    }
    return r == 1;
}

Board flood() {
    std::vector<int> small;
    for (int q = 3; q < 4096; q += 2)
        if (std::none_of(small.begin(), small.end(), [q](int d) { return q%d == 0; }))
            small.push_back(q);
    require(possible(target, small), "target failed the test");
    // All candidate norms are odd here. A step between them has even coordinate sum.
    const auto jump = offsets(true);
    Board dist(size, unseen);
    dist[target] = 0;
    std::deque<int> pending{target};
    while (!pending.empty()) {
        const int p = pending.front();
        pending.pop_front();
        require(!margin(p), "increase the box");
        for (int h : jump) {
            int q = p+h;
            if (dist[q] == unseen && !possible(q, small)) dist[q] = excluded;
            if (dist[q] == excluded) continue;
            bool change = east(p) != east(q);
            if (dist[q] > dist[p]+change) {
                require(dist[p]+change < excluded, "change count");
                dist[q] = dist[p]+change;
                if (change) pending.push_back(q);
                else pending.push_front(q);
            }
        }
    }
    std::ofstream dots("group.txt");
    int count = 0, starts = 0;
    for (int p = 0; p < size; ++p) if (dist[p] < excluded) {
        require(norm(p) <= norm(target), "point beyond target");
        dots << x0+p%width << ' ' << y0+p/width << ' ' << int(dist[p]) << '\n';
        ++count;
        if (start(p)) {
            ++starts;
            require(dist[p] == 7, "unexpected start");
        }
    }
    require(count == 132829 && starts == 41, "group counts");
    std::cout << count << " sites in the enlarged graph component, " << starts << " possible starts.\n";
    return dist;
}

// How much of the white space may we colour in? Put a disk of radius
// six round each point. Outside that union try to reach the frame of
// the box, the dividing line or the starting disk. Keep a margin around
// this exterior. Fill the rest. The final local tests decide whether
// the suggestion works, even if it has included extra points.
void fill_layer(Board& masks, const Board& dist, int d, const std::vector<int>& disk) {
    const bool side = d%2 == 0;
    Board covered(size, 0), outside(size, 0);
    for (int p = 0; p < size; ++p)
        if (dist[p] == d) for (int h : disk) covered[p+h] = 1;
    std::vector<int> queue;
    for (int p = 0; p < size; ++p) {
        if (east(p) != side || covered[p]) continue;
        if (margin(p) || std::abs(p%width-cut) <= 8 || start(p)) {
            outside[p] = 1;
            queue.push_back(p);
        }
    }
    for (std::size_t k = 0; k < queue.size(); ++k) {
        int p = queue[k];
        for (int h : disk) {
            int q = p+h;
            if (q < 0 || q >= size || east(q) != side || covered[q] || outside[q]) continue;
            outside[q] = 1;
            queue.push_back(q);
        }
    }
    for (int p = 0; p < size; ++p) {
        if (east(p) != side || margin(p) || start(p)) continue;
        bool add = dist[p] == d;
        if (!add && std::abs(p%width-cut) > 8 && !outside[p])
            add = std::none_of(disk.begin(), disk.end(), [&](int h){ return outside[p+h] != 0; });
        if (add) masks[p] |= 1u << d;
    }
}

std::vector<int> divisors() {
    // A common divisor of the coordinates is tried first. For a primitive
    // sum of two squares only 2 and primes equal to 1 modulo 4 are needed.
    constexpr int limit = 80020000;
    std::vector<bool> sieve(limit, true);
    std::vector<int> primes{2};
    for (int i = 3; i < limit; i += 2) if (sieve[i]) {
        if (i%4 == 1) primes.push_back(i);
        if (i < 9000)
            for (int k = i*i; k < limit; k += i+i) sieve[k] = false;
    }
    return primes;
}

void witnesses(Board& masks, const std::vector<int>& disk) {
    for (int d = 0; d < 7; ++d) for (int p = 0; p < size; ++p) {
        if (!(masks[p] & (1u << d))) continue;
        require(!margin(p) && !start(p), "bad colour");
        for (int h : disk) {
            int q = p+h;
            const unsigned same = 1u << d;
            if (east(q) == east(p)) {
                if (!(masks[q] & same)) masks[q] |= 128;
            } else if (d < 6 && !(masks[q] & ((same << 1) | (same >> 1)))) {
                masks[q] |= 128;
            }
        }
    }
    std::ofstream hints("divisors.txt");
    const auto primes = divisors();
    int count = 0;
    for (int p = 0; p < size; ++p) if (masks[p] & 128) {
        int d = std::gcd(x0+p%width, y0+p/width);
        U n = norm(p);
        if (d == 1) for (int q : primes) if (n%q == 0) {
            d = q;
            break;
        }
        require(1 < d && d < (1<<27) && U(d) < n && n%d == 0, "no proper divisor");
        hints << p/width << ' ' << p%width << ' ' << d << '\n';
        ++count;
    }
    require(count == 426644, "hole count");
    std::ofstream data("sets.bin", std::ios::binary);
    data.write(reinterpret_cast<const char*>(masks.data()), size);
    std::cout << count << " proper divisors.\n";
}
} // namespace

int main() {
    const auto dist = flood();
    const auto disk = offsets(false);
    Board masks(size, 0);
    for (int d = 0; d < 7; ++d) fill_layer(masks, dist, d, disk);
    witnesses(masks, disk);
}
