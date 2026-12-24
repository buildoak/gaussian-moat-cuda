// Count distinct Gaussian primes with 0 <= a <= b and a^2 + b^2 <= n.
// Independent of TileOp, MR tables, GPU logs, and any asymptotic density model.
#include <algorithm>
#include <cassert>
#include <cmath>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>
#include <type_traits>
#include <vector>
using U = std::uint64_t;
struct Pair {
  U one, three;
};
U isqrt(U n) {
  U r = static_cast<U>(std::sqrt(static_cast<double>(n)));
  while ((r + 1) * (r + 1) <= n) ++r;
  while (r * r > n) --r;
  return r;
}
Pair start(U x) { return {x ? (x - 1) / 4 : 0, (x + 1) / 4}; }
template <bool swap>
inline void remove_multiples(Pair& target, Pair smaller, Pair base) {
  U a = smaller.one - base.one, b = smaller.three - base.three;
  target.one -= swap ? b : a;
  target.three -= swap ? a : b;
}
struct Result {
  U one, three, axis, octant;
};
Result count(U n) {
  if (n > 7999999999999ULL)
    throw std::out_of_range("squared radius must be less than 8000000000000");
  if (n < 2) return {0, 0, 0, 0};
  const U s = isqrt(n), hi = n / (s + 1);
  // Values needed are x = 1..s plus floor(n/i) for 1 <= i <= hi.
  std::vector<Pair> low(s + 1), high(hi + 1);
  for (U t = 1; t <= s; t++) low[t] = start(t);
  for (U i = 1; i <= hi; i++) high[i] = start(n / i);
  for (U p = 3; p <= s; p += 2) {
    Pair prev = low[p - 1];
    if (low[p].one + low[p].three == prev.one + prev.three) continue;
    const U pp = p * p, last = std::min(hi, n / pp),
            edge = std::min(last, hi / p);
    auto step = [&](auto flipped) {
      constexpr bool flip = decltype(flipped)::value;
      // Descending x ensures floor(x/p) is still from the previous round.
      for (U i = 1; i <= edge; i++)
        remove_multiples<flip>(high[i], high[i * p], prev);
      for (U i = edge + 1; i <= last; i++)
        remove_multiples<flip>(high[i], low[n / (i * p)], prev);
      for (U t = s; t >= pp; t--)
        remove_multiples<flip>(low[t], low[t / p], prev);
    };
    if (p % 4 == 3)
      step(std::true_type{});
    else
      step(std::false_type{});
  }
  const Pair a = hi ? high[1] : low[n];
  return {a.one, a.three, low[s].three, 1 + a.one + low[s].three};
}
void check_small() {
  constexpr U bound = 1000000;
  std::vector<bool> prime(bound + 1, true);
  prime[0] = prime[1] = false;
  for (U p = 2; p * p <= bound; p++)
    if (prime[p])
      for (U i = p * p; i <= bound; i += p) prime[i] = false;
  std::vector<unsigned> gauss(bound + 1, 0);
  for (U b = 1; b * b <= bound; b++)
    for (U a = 0; a <= b && a * a + b * b <= bound; a++) {
      U norm = a * a + b * b;
      if (a == 0 ? (prime[b] && b % 4 == 3) : prime[norm]) ++gauss[norm];
    }
  U one = 0, three = 0, points = 0;
  for (U n = 0; n <= bound; n++) {
    if (prime[n] && n % 4 == 1) ++one;
    if (prime[n] && n % 4 == 3) ++three;
    points += gauss[n];
    if (n <= 5000 || n == 10200 || n % 2467 == 0 || n == bound) {
      auto r = count(n);
      assert(r.one == one && r.three == three && r.octant == points);
    }
  }
  assert(count(10000000000ULL).one + count(10000000000ULL).three + 1 ==
         455052511ULL);
  std::cerr << "PASS direct ordinary sieve and independent octant enumeration "
               "through norm 1,000,000 at 5,405+ cutoffs, pi(10^10)\n";
}
int main(int argc, char** argv) {
  if (argc == 1) {
    check_small();
    return 0;
  }
  for (int i = 1; i < argc; i++) {
    auto n = std::stoull(argv[i]);
    auto a = count(n);
    std::cout << n << '\t' << a.one << '\t' << a.three << '\t' << a.axis << '\t'
              << a.octant << std::endl;
  }
}
