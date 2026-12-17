// Direct segmented checks of short intervals. In each build the first
// interval runs from the reported maximum to one jump beyond it.
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <vector>
using U = std::uint64_t;
struct Count {
  U n, one, three, axis, oct;
};
int main() {
  std::vector<Count> rows;
  Count r{};
  while (std::cin >> r.n >> r.one >> r.three >> r.axis >> r.oct)
    rows.push_back(r);
#ifdef LARGE_DISK
  if (rows.size() != 3 || rows[2].n != 24289458ULL * 24289458) return 2;
  constexpr U bound = 24300000, K = 34, peak = 3587889ULL * 3587889 + 24023000ULL * 24023000;
  const std::vector<std::pair<int, int>> jobs = {{0,1},{1,2}};
#else
  if (rows.size() != 11) return 2;
  constexpr U bound = 2900000, K = 32, peak = 2106442ULL * 2106442 + 1879505ULL * 1879505;
  const std::vector<std::pair<int, int>> jobs = {{1,2},{3,7},{4,8},{5,9},{6,10}};
#endif
  constexpr U block = 1024 * 1024;
  std::vector<bool> prime(bound + 1, true);
  prime[0] = prime[1] = false;
  std::vector<U> primes;
  for (U p = 2; p <= bound; p++)
    if (prime[p]) {
      primes.push_back(p);
      for (U n = p * p; n <= bound; n += p) prime[n] = false;
    }
  const auto N = rows[jobs.front().first].n, lim = rows[jobs.front().second].n;
  if (N != peak || lim <= N + K || lim > N + K + 12 * bound) return 3;
  U t = lim - N - K;
  if (t * t > 4 * K * N || (t + 1) * (t + 1) <= 4 * K * N) return 4;
  for (const auto& [i,j] : jobs) {
    auto x = rows[i], y = rows[j];
    if (x.n >= y.n || y.n > bound * bound - 10000) return 7;
    U upper = x.n == N ? y.n + 10000 : y.n;
    U one = 0, three = 0, axis = 0, after = upper;
    for (auto p : primes)
      if (p % 4 == 3) {
        if (p * p > x.n && p * p <= y.n) axis++;
        if (p * p > y.n) after = std::min(after, p * p);
      }
    for (U lo = x.n + 1; lo <= upper; lo += block) {
      U hi = std::min(upper + 1, lo + block);
      std::vector<unsigned char> flags(hi - lo, 1);
      for (auto p : primes) {
        if (p * p >= hi) break;
        for (U i = (lo + p - 1) / p * p; i < hi; i += p) flags[i - lo] = 0;
      }
      for (U j = lo; j < hi; j++)
        if (flags[j - lo]) {
          if (j <= y.n) {
            one += j % 4 == 1;
            three += j % 4 == 3;
          } else if (j % 4 == 1)
            after = std::min(after, j);
        }
    }
    if (one != y.one - x.one || three != y.three - x.three ||
        axis != y.axis - x.axis || one + axis != y.oct - x.oct)
      throw std::runtime_error("direct segmented count disagrees");
    std::cout << '(' << x.n << ", " << y.n << "] direct one " << one
              << " three " << three << " axis " << axis << " octant "
              << one + axis << '\n';
    if (x.n == N) {
      if (after >= upper || after % 4 != 1) return 5;
      U a = 1, b = bound;
      while (a <= b && a * a + b * b != after)
        if (a * a + b * b > after)
          --b;
        else
          ++a;
      if (a > b || a * a + b * b != after) return 6;
      std::cout << "first after " << y.n << " is " << after << " = " << a
                << "^2 + " << b << "^2, point number " << y.oct + 1 << '\n';
    }
  }
}
