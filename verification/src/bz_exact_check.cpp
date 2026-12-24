#include "independent_moat.hpp"

#include <cstdlib>
#include <iostream>
#include <string>
#include <vector>

using moat_verify::gaussian_prime_norm;
using moat_verify::u128;

namespace {

struct Args {
  std::uint64_t r_inner = 0;
  std::uint64_t r_outer = 0;
  std::uint32_t k_sq = 0;
  bool json = false;
};

Args parse_args(int argc, char** argv) {
  Args args;
  for (int i = 1; i < argc; ++i) {
    const std::string a = argv[i];
    auto take = [&](const char* flag, std::uint64_t& dst) -> bool {
      const std::string f(flag);
      std::string v;
      if (a == f) {
        if (i + 1 >= argc) throw std::runtime_error(f + " needs a value");
        v = argv[++i];
      } else if (a.rfind(f + "=", 0) == 0) {
        v = a.substr(f.size() + 1);
      } else {
        return false;
      }
      if (!moat_verify::parse_decimal_u64(v, dst)) throw std::runtime_error("invalid integer for " + f);
      return true;
    };

    std::uint64_t value = 0;
    if (take("--r-inner", value)) {
      args.r_inner = value;
    } else if (take("--r-outer", value)) {
      args.r_outer = value;
    } else if (take("--k-sq", value)) {
      args.k_sq = moat_verify::checked_k(value);
    } else if (a == "--json") {
      args.json = true;
    } else if (a == "--help" || a == "-h") {
      std::cout << "Usage: bz_exact_check --k-sq N --r-inner R --r-outer R [--json]\n";
      std::exit(0);
    } else {
      throw std::runtime_error("unknown argument: " + a);
    }
  }
  if (args.k_sq == 0 || args.r_inner == 0 || args.r_outer <= args.r_inner) {
    throw std::runtime_error("--k-sq, --r-inner, and --r-outer are required");
  }
  return args;
}

// q(x) = floor(sqrt(4 K x)), including irrational step lengths.
// With K < 2^32 and x < 2^64 the radicand is less than 2^98.
std::uint64_t q(std::uint64_t x, std::uint32_t k) {
  const auto radicand = 4 * u128(k) * x;
  std::uint64_t lo = 0, hi = std::uint64_t{1} << 49;
  while (hi - lo > 1) {
    const auto mid = lo + (hi - lo) / 2;
    if (u128(mid) * mid <= radicand) lo = mid;
    else hi = mid;
  }
  return lo;
}

std::vector<std::uint64_t> interval(unsigned __int128 lo, unsigned __int128 hi) {
  if (hi > std::numeric_limits<std::uint64_t>::max()) {
    throw std::overflow_error("BZ candidate norm exceeds uint64");
  }
  std::vector<std::uint64_t> out;
  for (auto n = lo; n <= hi; ++n) out.push_back(static_cast<std::uint64_t>(n));
  return out;
}

}  // namespace

int main(int argc, char** argv) {
  try {
    const Args args = parse_args(argc, argv);
    const auto k = args.k_sq;
    const auto a = moat_verify::radius_sq(args.r_inner);
    const auto b = moat_verify::radius_sq(args.r_outer);
    if (a < k) throw std::invalid_argument("BZ check requires r_inner >= sqrt(K)");
    const auto root = moat_verify::isqrt_u64(k);
    const bool square = root * root == k;
    // Appendix E. The inner real interval is open on the left, the
    // outer one on the right. These integer endpoints are inclusive.
    const auto cand_i = interval(u128(a) + k + q(a - 1, k), u128(a) + k + q(a, k));
    const auto cand_o = interval(u128(b) + k - q(b, k), u128(b) + k - q(b + 1, k));
    std::vector<std::pair<std::string, std::uint64_t>> bad;
    for (const std::uint64_t n : cand_i) {
      if (gaussian_prime_norm(n)) bad.push_back({"BZ_I", n});
    }
    for (const std::uint64_t n : cand_o) {
      if (gaussian_prime_norm(n)) bad.push_back({"BZ_O", n});
    }

    if (args.json) {
      std::cout << "{"
                << "\"k_sq\":" << args.k_sq
                << ",\"r_inner\":" << args.r_inner
                << ",\"r_outer\":" << args.r_outer
                << ",\"sqrt_k\":" << (square ? std::to_string(root) : "null")
                << ",\"bz_clean\":" << (bad.empty() ? "true" : "false")
                << ",\"bz_i_candidate_count\":" << cand_i.size()
                << ",\"bz_o_candidate_count\":" << cand_o.size()
                << ",\"bad_norm_count\":" << bad.size()
                << "}\n";
    } else {
      std::cout << "BZ exact check: R_inner=" << args.r_inner
                << " R_outer=" << args.r_outer
                << " K=" << args.k_sq
                << " sqrt_K=" << (square ? std::to_string(root) : "irrational") << "\n";
      std::cout << "BZ_I: candidate_count=" << cand_i.size() << " candidates=[";
      for (std::size_t i = 0; i < cand_i.size(); ++i) {
        if (i != 0) std::cout << ",";
        std::cout << cand_i[i];
      }
      std::cout << "]\n";
      std::cout << "BZ_O: candidate_count=" << cand_o.size() << " candidates=[";
      for (std::size_t i = 0; i < cand_o.size(); ++i) {
        if (i != 0) std::cout << ",";
        std::cout << cand_o[i];
      }
      std::cout << "]\n";
      if (bad.empty()) {
        std::cout << "PASS: no Gaussian-prime norms found in BZ_I union BZ_O\n";
      } else {
        std::cout << "FAIL: Gaussian-prime norm(s) found in bad zone:\n";
        for (const auto& [zone, n] : bad) {
          std::cout << "  " << zone << ": " << n << "\n";
        }
      }
    }
    return bad.empty() ? 0 : 1;
  } catch (const std::exception& e) {
    std::cerr << "ERROR: " << e.what() << "\n";
    return 2;
  }
}
