#pragma once

#include <algorithm>
#include <chrono>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <initializer_list>
#include <optional>
#include <span>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

#include <nlohmann/json.hpp>

#include "campaign/source32_reduce.h"

// Single-shell computational diagnostic. No state is passed across bands.
// At radius 101 we can reach every inner mark in a small disk. The two
// builds check the corresponding R=101 prefix independently on every run.
namespace source32 {

inline constexpr int k = campaign::k_sq_value;
static_assert((k == 32 || k == 34) && campaign::S == 256);
inline constexpr int seeds = k == 32 ? 59 : 60;
inline constexpr std::uint64_t largest = k == 32 ? 2823061 : 24289458;
inline constexpr auto option = k == 32 ? "--source32" : "--source34";
inline constexpr auto output = k == 32 ? "--source32-out" : "--source34-out";
static_assert(campaign::OFFSET_X == 0 && campaign::OFFSET_Y == 0);

inline void check_output(
    const std::filesystem::path& target,
    std::initializer_list<std::optional<std::string>> others) {
  namespace fs = std::filesystem;
  if (target.filename().empty() || fs::exists(fs::symlink_status(target)) ||
      (target.has_parent_path() && !fs::is_directory(target.parent_path()))) {
    throw std::runtime_error("source census needs a fresh output file");
  }
  const auto canonical = fs::weakly_canonical(fs::absolute(target));
  for (const auto& file : others) {
    if (file && fs::weakly_canonical(fs::absolute(*file)) == canonical)
      throw std::runtime_error("source census output conflicts with another artifact");
  }
}

struct Prefix {
  int strict_inner = 0;
  int collar = 0;
  int reached = 0;
};

inline Prefix check_prefix() {
  constexpr int radius = 101;
  constexpr int r2 = radius * radius;
  constexpr int limit = r2 + k + campaign::floor_isqrt(4 * k * r2);
  constexpr int last = campaign::floor_isqrt(limit);
  auto prime = [](int n) {
    if (n < 2) return false;
    for (int i = 2; i * i <= n; ++i)
      if (n % i == 0) return false;
    return true;
  };

  struct Point { int a, b; };
  std::vector<Point> queue{{0, 0}};
  bool available[last + 1][last + 1]{};
  Prefix out;
  for (int b = 1; b <= last; ++b) {
    for (int a = 0; a <= b; ++a) {
      const int n = a * a + b * b;
      if (n > limit) break;
      if (a == 0 ? !(b % 4 == 3 && prime(b)) : !prime(n)) continue;
      available[a][b] = true;
      if (n < r2) ++out.strict_inner;
      else ++out.collar;
    }
  }
  for (std::size_t i = 0; i < queue.size(); ++i) {
    const auto [x, y] = queue[i];
    for (int dx = -5; dx <= 5; ++dx) {
      for (int dy = -5; dy <= 5; ++dy) {
        if (dx * dx + dy * dy > k) continue;
        const int a = x + dx, b = y + dy;
        if (a < 0 || a > b || b > last || !available[a][b]) continue;
        available[a][b] = false;
        queue.push_back({a, b});
        ++out.reached;
      }
    }
  }
  if (out.strict_inner != 634 || out.collar != seeds ||
      out.reached != out.strict_inner + out.collar)
    throw std::runtime_error("the radius-101 source prefix failed");
  return out;
}

class Run {
  using Clock = std::chrono::steady_clock;
  using Seconds = std::chrono::duration<double>;

 public:
  explicit Run(const campaign::Grid& grid) : reduction_(grid) {
    const auto start = Clock::now();
    prefix_ = check_prefix();
    prefix_time_ = Clock::now() - start;
  }

  campaign::Source32Tile* begin_batch(std::size_t n) {
    records_.resize(n);
    return records_.data();
  }

  // In the overlapped run each asynchronous dispatch owns its output.
  // Hand it a buffer only after its last reader (including the sampler)
  // has finished. The other buffer is either in flight or ready to read.
  std::vector<campaign::Source32Tile> take_buffer(std::size_t n) {
    records_.resize(n);
    return std::move(records_);
  }

  void accept_buffer(std::vector<campaign::Source32Tile>&& data, std::size_t n) {
    if (n == 0 || data.size() != n)
      throw std::runtime_error("census dispatch length mismatch");
    records_ = std::move(data);
  }

  const campaign::Source32Tile& record(std::size_t index) const {
    return records_.at(index);
  }

  void ingest(std::int32_t i, std::span<const campaign::TileOp> ops,
              std::size_t offset) {
    const auto start = Clock::now();
    if (offset > records_.size() || ops.size() > records_.size() - offset)
      throw std::runtime_error("bad census batch span");
    reduction_.ingest_column(i, ops, std::span{records_}.subspan(offset, ops.size()));
    reduction_time_ += Clock::now() - start;
  }

  template <class Samples>
  void write(const std::filesystem::path& path, std::uint64_t outer,
             std::uint64_t tiles, bool spanning, double device_seconds,
             const Samples& selected) {
    namespace fs = std::filesystem;
    const auto start = Clock::now();
    const auto r = reduction_.finish();
    reduction_time_ += Clock::now() - start;
    if (r.tiles != tiles || r.inner_primes != std::uint64_t(prefix_.collar) ||
        r.meets_outer != spanning || selected.size() != std::min<std::uint64_t>(tiles, 512))
      throw std::runtime_error("census and ordinary run disagree");

    using json = nlohmann::json;
    json samples = json::array();
    for (const auto& item : selected) {
      if (!item.census) throw std::runtime_error("missing sampled census");
      const auto& t = *item.census;
      samples.push_back({{"i", item.coord.i}, {"j", item.coord.j},
                         {"owned", t.owned}, {"inner", t.inner},
                         {"bad", t.bad}, {"reserved", t.reserved},
                         {"count", t.count}, {"max_key", t.max_key}});
    }
    const json record = {
        {"schema", k == 32 ? "source32-v1" : "source34-v1"}, {"status", "DIAGNOSTIC_NON_CLAIM"},
        {"k_sq", k}, {"r_inner", 101}, {"r_outer", outer},
        {"summary", {{"tiles", r.tiles}, {"shell_primes", r.shell_primes},
                     {"inner_primes", r.inner_primes}, {"source_primes", r.source_primes},
                     {"source_components", r.source_components},
                     {"max_norm_sq", r.max_norm_sq}, {"a", r.a}, {"b", r.b},
                     {"meets_outer", r.meets_outer}}},
        {"prefix", {{"strict_inner", prefix_.strict_inner},
                    {"collar", prefix_.collar}, {"reached", prefix_.reached}}},
        {"timings_seconds", {{"device", device_seconds},
                             {"reducer", reduction_time_.count()},
                             {"prefix", prefix_time_.count()}}},
        {"samples", std::move(samples)}};
    if (fs::exists(fs::symlink_status(path)))
      throw std::runtime_error("source census output already exists");
    std::ofstream out(path);
    out.exceptions(std::ios::failbit | std::ios::badbit);
    out << record.dump() << '\n';
    out.close();
  }

 private:
  campaign::Source32Reduce reduction_;
  std::vector<campaign::Source32Tile> records_;
  Prefix prefix_{};
  Seconds prefix_time_{}, reduction_time_{};
};

}  // namespace source32
