// Two adjacent Gaussian primes on opposite sides of 2^48.
// Build with c++ -O2 -std=c++17 pair.cpp -o pair
// Run ./pair or ./pair --csv. No campaign code or primality tables are used.
#include <algorithm>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string_view>

namespace {
using U = std::uint64_t;
struct Point { int x, y; };
constexpr Point p{262199, 16775166}, q{262200, 16775167};
constexpr U limit = U{1} << 48;
constexpr int side = 256;
constexpr int x0 = 1024 * side, y0 = 65527 * side;
constexpr int seam = y0 + side;

void check(bool yes, const char* why) {
  if (!yes) throw std::runtime_error(why);
}

U square(int x) { return U(std::int64_t{x} * x); }

U norm(Point a) { return square(a.x) + square(a.y); }

U distance(Point a, Point b) {
  return square(a.x - b.x) + square(a.y - b.y);
}

// Return zero only after testing every possible divisor up to the square root.
U divisor(U n) {
  check(n >= 2, "tiny norm");
  if (n % 2 == 0) return 2;
  for (U d = 3; d * d <= n; d += 2)
    if (n % d == 0) return d;
  return 0;
}

U key(Point a, bool compressed) {
  check(x0 <= a.x && a.x < x0 + side && y0 <= a.y && a.y < y0 + side, "owner");
  check(seam - 5 <= a.y && a.y <= seam + 5, "outside the shared strip");
  const U n = norm(a);
  check(n % 4 == 1 && n < (U{1} << 50), "norm encoding");
  // For the old layout the unsigned left shift discards all bits above 63.
  return ((compressed ? n >> 2 : n) << 16) | (U(a.x - x0) << 8) | U(a.y - y0);
}

int run(bool csv) {
  check(distance(p, q) == 2 && norm(p) < limit && limit < norm(q), "pair geometry");
  unsigned sites = 0, primes = 0;
  if (csv) std::cout << "x,y,norm,least_divisor_or_zero_if_prime\n";
  for (int x = p.x - 5; x <= q.x + 5; ++x) {
    for (int y = p.y - 5; y <= q.y + 5; ++y) {
      const Point a{x, y};
      if (std::min(distance(a, p), distance(a, q)) > 34) continue;
      const U n = norm(a), d = divisor(n);
      check(0 < x && x < y && square(101) <= n && n <= square(24289458), "domain");
      check((d == 0) == (!distance(a, p) || !distance(a, q)), "unexpected prime");
      ++sites;
      if (!d) ++primes;
      if (csv) std::cout << x << ',' << y << ',' << n << ',' << d << '\n';
    }
  }
  check(sites == 126 && primes == 2, "two-disk census");
  check(key(p, false) > key(q, false) && key(p, true) < key(q, true), "wrong winner");
  for (Point a : {p, q}) {
    const U old = key(a, false), fixed = key(a, true);
    check(4 * (fixed >> 16) + 1 == norm(a), "round trip");
    if (!csv)
      std::cout << "(" << a.x << "," << a.y << ")  norm=" << norm(a)
                << "  local=(" << a.x-x0 << "," << a.y-y0 << ")\n"
                << "  old=" << old << "  old norm=" << (old >> 16)
                << "  compressed=" << fixed << "  restored=" << 4*(fixed >> 16)+1 << '\n';
  }
  if (!csv) std::cout << "PASS 126 sites, 124 composite, two adjacent primes in one shared port.\n";
  return 0;
}
}  // namespace

int main(int argc, char** argv) {
  try {
    check(argc == 1 || (argc == 2 && std::string_view(argv[1]) == "--csv"), "usage: pair [--csv]");
    return run(argc == 2);
  } catch (const std::exception& error) {
    std::cerr << "FAIL " << error.what() << '\n';
    return 1;
  }
}
