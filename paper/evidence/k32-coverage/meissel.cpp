// Independent exact comparison. Meissel decomposition by residue mod 4.
// For N < breakAt^3 an odd survivor after removing primes <= breakAt is
// 1, prime or a product of two primes. Keep the cheaper K32 default.
#include <algorithm>
#include <cassert>
#include <cstdint>
#include <iostream>
#include <numeric>
#include <string>
#include <vector>
using Num = std::int64_t;
using Bits = std::uint64_t;
#ifdef LARGE_DISK
constexpr Num limit = 7100000000LL, maxNorm = 589977769933764LL;
constexpr int breakAt = 84000, sieveThrough = 24300000;
#else
constexpr Num limit = 400000000, maxNorm = 7999999999999LL;
constexpr int breakAt = 20000, sieveThrough = 2900000;
#endif
static_assert(maxNorm < Num(breakAt) * breakAt * breakAt);
static_assert(maxNorm / breakAt <= limit && maxNorm < Num(sieveThrough) * sieveThrough);
constexpr int base = 5, wheel = 60060, tiny = 30000, levels = 42;
constexpr Bits mask1 = 0x5555555555555555ULL;
struct Counts {
  Num one = 0, three = 0;
  Counts operator+(Counts y) const { return {one + y.one, three + y.three}; }
  Counts operator-(Counts y) const { return {one - y.one, three - y.three}; }
  Counts scale(Num n) const { return {one * n, three * n}; }
  Counts by(int p) const { return p % 4 == 3 ? Counts{three, one} : *this; }
};
struct Small {
  std::uint32_t u = 0, v = 0;
  Counts lift() const { return {u, v}; }
};
std::vector<Bits> bitmap(limit / 128 + 1, ~Bits(0));
std::vector<Small> pre(bitmap.size());
std::vector<Num> primes;
std::vector<Counts> prefix;
Small table[levels + 1][tiny + 1];
Counts residues[wheel + 1];
Small narrow(Counts a) {
  assert(a.one >= 0 && a.three >= 0);
  return {static_cast<std::uint32_t>(a.one),
          static_cast<std::uint32_t>(a.three)};
}
Counts bits(Bits w) {
  return {__builtin_popcountll(w & mask1), __builtin_popcountll(w & ~mask1)};
}
Counts ordinal(Num x) {
  assert(x >= 0 && x <= limit);
  int width = (x % 128 + 1) / 2;
  Bits keep = width == 64 ? ~Bits(0) : (Bits(1) << width) - 1;
  return pre[x / 128].lift() + bits(bitmap[x / 128] & keep);
}
void init() {
  bitmap[0] &= ~Bits(1);
  for (Num p = 3; p * p <= limit; p += 2)
    if ((bitmap[p / 128] >> ((p / 2) % 64)) & 1)
      for (Num j = p * p; j <= limit; j += 2 * p)
        bitmap[j / 128] &= ~(Bits(1) << ((j / 2) % 64));
  for (size_t i = 1; i < pre.size(); i++)
    pre[i] = narrow(pre[i - 1].lift() + bits(bitmap[i - 1]));
  prefix.push_back({});
  for (Num p = 3; p <= sieveThrough; p += 2)
    if ((bitmap[p / 128] >> ((p / 2) % 64)) & 1) {
      primes.push_back(p);
      prefix.push_back(ordinal(p));
    }
  for (int j = 1; j <= wheel; j++) {
    residues[j] = residues[j - 1];
    if (std::gcd(j, wheel) == 1) {
      if (j % 4 == 1)
        residues[j].one++;
      else
        residues[j].three++;
    }
  }
  for (Num x = 0; x <= tiny; x++)
    table[0][x] = narrow({(x + 3) / 4, (x + 1) / 4});
  for (int i = 0; i < levels; i++)
    for (int x = 1; x <= tiny; x++)
      table[i + 1][x] = narrow(table[i][x].lift() -
                               table[i][x / primes[i]].lift().by(primes[i]));
}
// Odd t in [1,x], coprime to the first a odd primes.
Counts phi(Num x, int a) {
  if (x <= tiny && a <= levels) return table[a][x].lift();
  if (x <= primes[a - 1]) return {1, 0};
  if (x < primes[a] * primes[a]) return (ordinal(x) - prefix[a]) + Counts{1, 0};
  Counts r = residues[wheel].scale(x / wheel) + residues[x % wheel];
  for (int j = base; j < a; j++) r = r - phi(x / primes[j], j).by(primes[j]);
  return r;
}
Counts count(Num n) {
  assert(n > limit && n < Num(breakAt) * breakAt * breakAt);
  int a =
      std::upper_bound(primes.begin(), primes.end(), breakAt) - primes.begin();
  Counts survivors = phi(n, a), semiprimes{};
  for (int j = a; primes[j] * primes[j] <= n; j++) {
    auto p = primes[j];
    semiprimes = semiprimes + (ordinal(n / p) - prefix[j]).by(p);
  }
  return survivors - semiprimes + prefix[a] - Counts{1, 0};
}
int main() {
  init();
  Num n, one, three, axis, octant;
  while (std::cin >> n >> one >> three >> axis >> octant) {
    if (n <= limit || n > maxNorm || primes.back() * primes.back() <= n) return 3;
    auto p = count(n);
    Num r = std::upper_bound(primes.begin(), primes.end(), n,
                             [](Num n, Num z) { return n < z * z; }) -
            primes.begin();
    auto ax = prefix[r].three;
    std::cout << n << '\t' << p.one << '\t' << p.three << '\t' << ax << '\t'
              << p.one + ax + 1 << std::endl;
    if (p.one != one || p.three != three || ax != axis ||
        p.one + ax + 1 != octant)
      return 2;
  }
}
