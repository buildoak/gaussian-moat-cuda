#include <cstdint>
#include <cstdlib>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>
#include "campaign/primality.h"
#include "tileop_internal.h"

// Independent C++ production reference: exhaustive sites (no JS candidate list),
// FJ64 primality, and the input-order encoder fed in CUDA row-major order.
int main(int argc, char** argv) {
  if (argc != 5) return 2;
  const std::int64_t x = std::stoll(argv[1]), y = std::stoll(argv[2]);
  const std::uint64_t ri = std::stoull(argv[3]), ro = std::stoull(argv[4]);
  campaign::TileCoord t{}; t.a_lo=x; t.b_lo=y;
  campaign::CampaignConstants constants{};
  std::vector<campaign::Prime> ps;
  std::vector<campaign::internal::PrimeGeoFlags> flags;
  for (std::int64_t b=y-6; b<=y+262; ++b) for (std::int64_t a=x-6; a<=x+262; ++a) {
    const std::uint64_t n=a*a+b*b;
    if (a<0 || b<a || n<ri*ri || n>ro*ro) continue;
    const bool prime=a==0 ? (b%4==3 && campaign::is_prime(b)) : campaign::is_prime(n);
    if (!prime) continue;
    const bool in=n<=(ri+6)*(ri+6), out=n>=(ro-6)*(ro-6);
    ps.push_back({a,b,n,static_cast<std::uint32_t>((b-y+6)*269+(a-x+6))});
    flags.push_back({in,out});
    std::cout << a << ' ' << b << ' ' << in << ' ' << out << '\n';
  }
  const auto op=campaign::internal::build_tileop_for_primes_in_input_order(ps,flags,t,constants);
  static_assert(sizeof(op) == 256, "TileOp report size changed");
  const auto* bytes=reinterpret_cast<const unsigned char*>(&op);
  std::cout << "HEX ";
  for (int i=0;i<256;++i) std::cout << std::hex << std::setw(2) << std::setfill('0') << unsigned(bytes[i]);
  std::cout << '\n';
}
