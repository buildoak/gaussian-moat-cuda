// Additional audit for the weighted K32 and K34 experiments. Run alongside
// the normal sample/manifest and profile checkers. The full-size rows have
// no complete coordinate inventory. Samples cannot certify global reach.
#include "oracle.hpp"

#include <charconv>
#include <cmath>
#include <fstream>
#include <iostream>
#include <map>
#include <set>
#include <sstream>
#include <string_view>

#include <nlohmann/json.hpp>

namespace {
using namespace source32_check;
using Json = nlohmann::json;

u64 full_radius(std::uint32_t k_sq) {
  require(k_sq == 32 || k_sq == 34, "expected K=32 or K=34");
  return k_sq == 32 ? 2823061 : 24289458;
}

u64 seed_count(std::uint32_t k_sq) {
  return k_sq == 32 ? 59 : 60;
}

std::string read_file(const std::string& path) {
  std::ifstream in(path, std::ios::binary | std::ios::ate);
  const auto size = in.tellg();
  require(size > 0 && size <= 8 * 1024 * 1024, "missing, empty or oversized file " + path);
  std::string text(static_cast<std::size_t>(size), '\0');
  in.seekg(0);
  in.read(text.data(), size);
  require(in.good() && in.peek() == EOF && text.find('\0') == std::string::npos,
          "invalid input file " + path);
  return text;
}

Json parse(const std::string& text) {
  // The default JSON parser accepts duplicate keys, keeping the last value.
  std::vector<std::set<std::string>> objects;
  using Event = Json::parse_event_t;
  return Json::parse(text, [&](int depth, Event event, Json& item) {
    require(depth <= 12, "JSON too deeply nested");
    if (event == Event::object_start) objects.emplace_back();
    if (event == Event::key) {
      require(objects.back().insert(item.get<std::string>()).second, "duplicate key");
    }
    if (event == Event::object_end) objects.pop_back();
    return true;
  });
}

void keys(const Json& j, std::initializer_list<const char*> names) {
  require(j.is_object() && j.size() == names.size(), "wrong object shape");
  for (const auto* name : names) require(j.contains(name), std::string("missing ") + name);
}

u64 number(const Json& j, const char* name) {
  const Json& value = j.at(name);
  require(value.is_number_unsigned(), std::string("expected unsigned integer ") + name);
  return value.get<u64>();
}

void exact(const Json& j, const char* name, u64 expected) {
  require(number(j, name) == expected,
          std::string(name) + " differs from " + std::to_string(expected));
}

template <class T, std::size_t N>
void compare_array(const Json& j, const char* name, const std::array<T, N>& truth) {
  const Json& array = j.at(name);
  require(array.is_array() && array.size() == N, std::string("wrong length ") + name);
  for (std::size_t k = 0; k < N; ++k) {
    const Json& item = array[k];
    if (!item.is_number_unsigned() || item.get<u64>() != truth[k]) {
      throw std::runtime_error(std::string(name) + "[" + std::to_string(k) +
                               "] differs from " + std::to_string(truth[k]));
    }
  }
}

void geometry(const Json& j, const RowConfig& row) {
  exact(j, "k_sq", row.k_sq);
  exact(j, "r_inner", row.r_inner);
  exact(j, "r_outer", row.r_outer);
}

void check_header(const Json& j, const RowConfig& row) {
  keys(j, {"schema", "status", "k_sq", "r_inner", "r_outer",
           "summary", "prefix", "timings_seconds", "samples"});
  require(j.at("schema") == "source" + std::to_string(row.k_sq) + "-v1", "unknown census schema");
  require(j.at("status") == "DIAGNOSTIC_NON_CLAIM", "invalid claim status");
  geometry(j, row);
  const auto& timing = j.at("timings_seconds");
  keys(timing, {"device", "reducer", "prefix"});
  for (const auto& value : timing) {
    require(value.is_number() && std::isfinite(value.get<double>()) &&
            value.get<double>() >= 0, "invalid time");
  }

  const auto& prefix = j.at("prefix");
  keys(prefix, {"strict_inner", "collar", "reached"});
  const Direct disk = flood(row.k_sq, 107, true);
  require(disk.population == 634 + disk.collar && disk.collar == seed_count(row.k_sq) &&
          disk.reached == disk.population,
          "unexpected origin prefix");
  exact(prefix, "strict_inner", disk.population - disk.collar);
  exact(prefix, "collar", disk.collar);
  exact(prefix, "reached", disk.reached);
}

// A farthest point must have a predecessor and cannot have a farther
// neighbour in the shell. Necessary even for a diagnostic, insufficient
// for claiming a path all the way back to a seed.
void check_endpoint(const Json& summary, const RowConfig& row) {
  const u64 a = number(summary, "a"), b = number(summary, "b");
  require(a <= b && b <= row.r_outer, "point outside octant or radius");
  const Point p{static_cast<std::int64_t>(a), static_cast<std::int64_t>(b)};
  const u64 n = moat_verify::norm_sq(p);
  exact(summary, "max_norm_sq", n);
  require(moat_verify::in_annulus(p, row) && moat_verify::gaussian_prime_point(p),
          "reported maximum is not an annular Gaussian prime");
  const Json& meets = summary.at("meets_outer");
  require(meets.is_boolean() && meets.get<bool>() == moat_verify::geo_outer(n, row),
          "outer contact differs from maximum");
  bool predecessor = false;
  for (auto jump : moat_verify::offset_palette(row.k_sq)) {
    const Point q{p.a + jump.a, p.b + jump.b};
    if (!moat_verify::gaussian_prime_point(q) || !moat_verify::in_annulus(q, row)) continue;
    const u64 m = moat_verify::norm_sq(q);
    require(m <= n, "a farther prime is one jump from the reported maximum");
    if (m < n) predecessor = true;
  }
  require(predecessor, "isolated maximum");
}

void check_summary(const Json& summary, const RowConfig& row, const Grid& grid) {
  keys(summary, {"tiles", "shell_primes", "inner_primes", "source_primes",
                 "source_components", "max_norm_sq", "a", "b", "meets_outer"});
  exact(summary, "tiles", grid.count);
  exact(summary, "inner_primes", seed_count(row.k_sq));
  const auto population = number(summary, "shell_primes");
  const auto reached = number(summary, "source_primes");
  // At most 256^2 owned sites per tile. Check bounds before using inputs
  // arithmetically, even though the largest grid has fewer than 2^32 tiles.
  require(population <= grid.count * side * side &&
          reached >= seed_count(row.k_sq) && reached <= population,
          "inconsistent source/shell population");
  check_endpoint(summary, row);
  if (row.r_outer == full_radius(row.k_sq)) {
    if (row.k_sq == 32) {
      exact(summary, "tiles", 47772405);
      // Independent residue-class counts in paper/evidence/k32-coverage.
      exact(summary, "shell_primes", 138994660106ULL);
    } else {
      exact(summary, "tiles", 3535361206ULL);
      // 1+i, the split primes through R² and the axial primes through R.
      exact(summary, "shell_primes", 1 + 8944826158404ULL + 762326 - 634);
    }
    return;
  }
  const auto direct = flood(row.k_sq, row.r_outer);
  exact(summary, "shell_primes", direct.population);
  exact(summary, "inner_primes", direct.collar);
  exact(summary, "source_primes", direct.reached);
  exact(summary, "source_components", direct.components);
  exact(summary, "max_norm_sq", direct.maximum);
  exact(summary, "a", direct.a);
  exact(summary, "b", direct.b);
}

void check_wire(const Json& wire, const moat_verify::TileOpLite& op) {
  keys(wire, {"n", "face_groups", "inner_flags", "outer_flags", "tile_flags"});
  compare_array(wire, "n", op.n);
  compare_array(wire, "face_groups", op.face_groups);
  compare_array(wire, "inner_flags", op.inner_flags);
  compare_array(wire, "outer_flags", op.outer_flags);
  exact(wire, "tile_flags", op.tile_flags);
}

Census check_sample(const Json& census, const Json& sample,
                    const RowConfig& row, const Grid& grid,
                    std::set<std::pair<u64, u64>>& seen) {
  keys(census, {"i", "j", "owned", "inner", "bad", "reserved", "count", "max_key"});
  exact(census, "bad", 0);
  exact(census, "reserved", 0);
  const auto i = number(census, "i"), j = number(census, "j");
  require(grid.active(i, j), "inactive tile");
  require(seen.emplace(i, j).second, "duplicate tile");

  geometry(sample, row);
  exact(sample, "schema_version", 2);
  exact(sample, "width", row.r_outer - inner);
  const auto claim = "k" + std::to_string(row.k_sq) + "-r101-w" + std::to_string(row.r_outer - inner);
  require(sample.at("claim_id") == claim &&
          sample.at("region") == "full-octant" && sample.at("telemetry_level") == "audit",
          "wrong ordinary sample context");
  const auto& coordinates = sample.at("tile");
  exact(coordinates, "i", i);
  exact(coordinates, "j", j);
  exact(coordinates, "a_lo", side * i);
  exact(coordinates, "b_lo", side * j);
  const TileCoord tile{static_cast<std::int32_t>(i), static_cast<std::int32_t>(j),
                       static_cast<std::int64_t>(side * i), static_cast<std::int64_t>(side * j)};
  const auto truth = reconstruct(tile, row);
  check_wire(sample.at("tileop"), truth.wire);
  exact(census, "owned", truth.owned);
  exact(census, "inner", truth.inner_marks);
  compare_array(census, "count", truth.count);
  compare_array(census, "max_key", truth.max_key);
  return truth;
}

void check_samples(const Json& j, const RowConfig& row, const Grid& grid,
                   const std::string& path) {
  const auto& samples = j.at("samples");
  require(samples.is_array() && samples.size() == std::min<u64>(512, grid.count),
          "incomplete sample count");
  std::istringstream stream(read_file(path));
  std::set<std::pair<u64, u64>> seen;
  std::string line;
  const auto& summary = j.at("summary");
  u64 owned = 0, hidden = 0, marks = 0;
  for (std::size_t k = 0; k < samples.size(); ++k) {
    require(std::getline(stream, line) && line.size() <= 65536, "missing or oversized sample");
    try {
      const auto c = check_sample(samples[k], parse(line), row, grid, seen);
      owned += c.owned;
      hidden += c.hidden;
      marks += c.inner_marks;
      if (c.inner_marks) {
        // All possible seeds occur in (0,0), and our local computation
        // checks they are already connected within its clipped halo.
        require(c.inner_marks == seed_count(row.k_sq) && c.marked_groups == 1, "seed tile mismatch");
        exact(summary, "source_components", 1);
        require(c.marked_size <= number(summary, "source_primes") &&
                c.marked_max <= number(summary, "max_norm_sq"), "seed component exceeds summary");
      }
    } catch (const std::exception& e) {
      throw std::runtime_error("sample " + std::to_string(k) + " " + e.what());
    }
  }
  require(!std::getline(stream, line), "extra ordinary sample");
  require(marks == seed_count(row.k_sq), "missing seed tile");
  const auto total = number(summary, "shell_primes");
  // Hidden local components have no strip or mark. By the first-exit lemma
  // these sites cannot later attach to a source. Ownership prevents overlap.
  require(owned <= total && hidden <= total - number(summary, "source_primes"),
          "sample populations contradict census");
  if (grid.count == samples.size()) require(owned == total, "owned sum mismatch");
}

int run(int argc, char** argv) {
  std::map<std::string, std::string> options;
  require(argc == 7 || argc == 9,
          "usage: source32_check [--k-sq 32|34] --outer R --census FILE --samples FILE");
  for (int k = 1; k < argc; k += 2) {
    require(options.emplace(argv[k], argv[k + 1]).second, "duplicate option");
  }
  const auto k_arg = argc == 9 ? options.at("--k-sq") : "32";
  require(k_arg == "32" || k_arg == "34", "expected K=32 or K=34");
  const std::uint32_t k_sq = k_arg == "32" ? 32 : 34;
  const auto full = full_radius(k_sq);
  const auto& arg = options.at("--outer");
  u64 outer = 0;
  const auto parsed = std::from_chars(arg.data(), arg.data() + arg.size(), outer);
  require(parsed.ec == std::errc{} && parsed.ptr == arg.data() + arg.size() &&
          outer >= 478 && (outer <= control_limit || outer == full),
          "expected control radius 478..16384 or full radius " + std::to_string(full));
  const RowConfig row{k_sq, inner, outer};
  const Grid grid(outer);
  const auto census = parse(read_file(options.at("--census")));
  check_header(census, row);
  const auto& summary = census.at("summary");
  check_summary(summary, row, grid);
  check_samples(census, row, grid, options.at("--samples"));
  const Json report{
      {"status", "DIAGNOSTIC_NON_CLAIM"}, {"r_outer", outer},
      {"checked_samples", census.at("samples").size()}, {"reported_summary", summary},
      {"direct_shell_check", outer != full}, {"prefix_checked", true},
      {"scope", outer == full ? "samples and consistency" : "direct control and samples"}};
  std::cout << report.dump() << '\n';
  return 0;
}
}  // namespace

int main(int argc, char** argv) {
  try {
    return run(argc, argv);
  } catch (const std::exception& error) {
    std::cerr << "source32_check REJECT: " << error.what() << '\n';
    return 1;
  }
}
