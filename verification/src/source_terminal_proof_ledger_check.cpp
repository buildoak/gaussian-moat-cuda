#include <algorithm>
#include <array>
#include <cctype>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <limits>
#include <sstream>
#include <stdexcept>
#include <string>
#include <string_view>
#include <vector>

#include <nlohmann/json.hpp>

namespace {

constexpr std::uint64_t kK26Sq = 26;
constexpr std::uint64_t kK26TerminalRadius = 1015645;
constexpr std::int64_t kK26EndpointA = 376039;
constexpr std::int64_t kK26EndpointB = 943460;
constexpr std::uint64_t kK26EndpointNormSq = 1031522101121ULL;
constexpr std::uint64_t kK26ExpectedComponentSize = 14542615005ULL;
constexpr std::int64_t kK26EndpointAtomId = 1615075207964004LL;
constexpr std::string_view kK26BzStatus =
    "BZ_REPAIRED_SCHEDULE_PASS_NON_SOURCE";
constexpr std::string_view kK26BzDigestAlgorithm =
    "sha256:lb_source_k26_repaired_bz_schedule_v1";
constexpr std::string_view kK26BzDigestHex =
    "7c820f641cc218631ddc2bc22c5767a70e8608ec4fdb293fadde6cc1fde57b95";

std::string type_name(const nlohmann::json& value) {
  return std::string(value.type_name());
}

const nlohmann::json& require_field(const nlohmann::json& object,
                                    const char* field) {
  const auto it = object.find(field);
  if (it == object.end()) {
    throw std::runtime_error(std::string("missing required field: ") + field);
  }
  return *it;
}

bool has_field(const nlohmann::json& object, const char* field) {
  return object.find(field) != object.end();
}

std::string require_string(const nlohmann::json& object, const char* field) {
  const nlohmann::json& value = require_field(object, field);
  if (!value.is_string()) {
    throw std::runtime_error(std::string("field ") + field +
                             " must be string, got " + type_name(value));
  }
  return value.get<std::string>();
}

std::uint64_t require_u64(const nlohmann::json& object, const char* field) {
  const nlohmann::json& value = require_field(object, field);
  if (!value.is_number_unsigned()) {
    throw std::runtime_error(std::string("field ") + field +
                             " must be unsigned integer, got " +
                             type_name(value));
  }
  return value.get<std::uint64_t>();
}

std::int64_t require_i64(const nlohmann::json& object, const char* field) {
  const nlohmann::json& value = require_field(object, field);
  if (!value.is_number_integer()) {
    throw std::runtime_error(std::string("field ") + field +
                             " must be integer, got " + type_name(value));
  }
  return value.get<std::int64_t>();
}

std::int64_t require_i64_value(const nlohmann::json& value,
                               const char* context) {
  if (value.is_number_integer()) {
    return value.get<std::int64_t>();
  }
  if (value.is_number_unsigned() &&
      value.get<std::uint64_t>() <=
          static_cast<std::uint64_t>(std::numeric_limits<std::int64_t>::max())) {
    return static_cast<std::int64_t>(value.get<std::uint64_t>());
  }
  throw std::runtime_error(std::string(context) + " must be integer");
}

bool require_bool(const nlohmann::json& object, const char* field) {
  const nlohmann::json& value = require_field(object, field);
  if (!value.is_boolean()) {
    throw std::runtime_error(std::string("field ") + field +
                             " must be boolean, got " + type_name(value));
  }
  return value.get<bool>();
}

const nlohmann::json& require_object(const nlohmann::json& object,
                                     const char* field) {
  const nlohmann::json& value = require_field(object, field);
  if (!value.is_object()) {
    throw std::runtime_error(std::string("field ") + field +
                             " must be object, got " + type_name(value));
  }
  return value;
}

const nlohmann::json& require_array(const nlohmann::json& object,
                                    const char* field) {
  const nlohmann::json& value = require_field(object, field);
  if (!value.is_array()) {
    throw std::runtime_error(std::string("field ") + field +
                             " must be array, got " + type_name(value));
  }
  return value;
}

bool sane_token(std::string_view value) {
  if (value.empty() || value.size() > 256) return false;
  for (const unsigned char ch : value) {
    if (std::iscntrl(ch) != 0) return false;
  }
  return true;
}

bool sha256_hex_shape(std::string_view value) {
  if (value.size() != 64) return false;
  return std::all_of(value.begin(), value.end(), [](unsigned char ch) {
    return std::isdigit(ch) != 0 || (ch >= 'a' && ch <= 'f');
  });
}

struct Point {
  std::int64_t a = 0;
  std::int64_t b = 0;
  std::uint64_t norm_sq = 0;

  friend bool operator==(const Point&, const Point&) = default;
};

std::uint64_t norm_sq_checked(std::int64_t a, std::int64_t b) {
  if (a < 0 || b < 0) {
    throw std::runtime_error("path point has negative coordinate");
  }
  const unsigned __int128 norm =
      static_cast<unsigned __int128>(a) * static_cast<unsigned __int128>(a) +
      static_cast<unsigned __int128>(b) * static_cast<unsigned __int128>(b);
  if (norm > std::numeric_limits<std::uint64_t>::max()) {
    throw std::runtime_error("path point norm overflows u64");
  }
  return static_cast<std::uint64_t>(norm);
}

Point require_point(const nlohmann::json& object, const char* field) {
  const nlohmann::json& raw = require_object(object, field);
  Point point;
  point.a = require_i64(raw, "a");
  point.b = require_i64(raw, "b");
  point.norm_sq = require_u64(raw, "norm_sq");
  if (point.a < 0 || point.b < 0) {
    throw std::runtime_error(std::string(field) +
                             " must be in first quadrant");
  }
  if (norm_sq_checked(point.a, point.b) != point.norm_sq) {
    throw std::runtime_error(std::string(field) + " norm_sq mismatch");
  }
  return point;
}

std::int64_t coordinate_atom_id_checked(const Point& point) {
  if (point.a < 0 || point.b < 0 ||
      point.a > std::numeric_limits<std::uint32_t>::max() ||
      point.b > std::numeric_limits<std::uint32_t>::max()) {
    throw std::runtime_error("source path atom id is out of range");
  }
  const std::uint64_t raw =
      (static_cast<std::uint64_t>(point.a) << 32U) |
      static_cast<std::uint64_t>(point.b);
  if (raw >
      static_cast<std::uint64_t>(std::numeric_limits<std::int64_t>::max())) {
    throw std::runtime_error("source path atom id overflows i64");
  }
  return static_cast<std::int64_t>(raw);
}

std::uint64_t mul_mod(std::uint64_t a,
                      std::uint64_t b,
                      std::uint64_t mod) {
  return static_cast<std::uint64_t>(
      (static_cast<unsigned __int128>(a) * b) % mod);
}

std::uint64_t pow_mod(std::uint64_t base,
                      std::uint64_t exp,
                      std::uint64_t mod) {
  std::uint64_t result = 1;
  base %= mod;
  while (exp != 0) {
    if ((exp & 1U) != 0) result = mul_mod(result, base, mod);
    exp >>= 1U;
    if (exp != 0) base = mul_mod(base, base, mod);
  }
  return result;
}

bool is_prime_u64(std::uint64_t n) {
  if (n < 2) return false;
  for (const std::uint64_t p : {2ULL, 3ULL, 5ULL, 7ULL, 11ULL, 13ULL,
                                17ULL, 19ULL, 23ULL, 29ULL, 31ULL, 37ULL}) {
    if (n == p) return true;
    if (n % p == 0) return false;
  }
  std::uint64_t d = n - 1;
  std::uint32_t s = 0;
  while ((d & 1U) == 0) {
    d >>= 1U;
    ++s;
  }
  const auto witness_passes = [&](std::uint64_t a) {
    if (a % n == 0) return true;
    std::uint64_t x = pow_mod(a, d, n);
    if (x == 1 || x == n - 1) return true;
    for (std::uint32_t r = 1; r < s; ++r) {
      x = mul_mod(x, x, n);
      if (x == n - 1) return true;
    }
    return false;
  };
  for (const std::uint64_t a : {2ULL, 325ULL, 9375ULL, 28178ULL, 450775ULL,
                                9780504ULL, 1795265022ULL}) {
    if (!witness_passes(a)) return false;
  }
  return true;
}

std::uint64_t floor_sqrt_u64(std::uint64_t n) {
  std::uint64_t lo = 0;
  std::uint64_t hi = 1ULL << 32;
  while (lo + 1 < hi) {
    const std::uint64_t mid = lo + (hi - lo) / 2;
    if (static_cast<unsigned __int128>(mid) * mid <= n) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return lo;
}

std::uint64_t ceil_sqrt_u64(std::uint64_t n) {
  const std::uint64_t root = floor_sqrt_u64(n);
  return root * root == n ? root : root + 1;
}

bool is_gaussian_prime_norm(std::uint64_t n) {
  if (n == 2) return true;
  if (is_prime_u64(n)) return (n & 3ULL) == 1ULL;
  const std::uint64_t root = floor_sqrt_u64(n);
  if (root * root != n) return false;
  return (root & 3ULL) == 3ULL && is_prime_u64(root);
}

std::uint64_t dist_sq_checked(const Point& lhs, const Point& rhs) {
  const __int128 da = static_cast<__int128>(lhs.a) - rhs.a;
  const __int128 db = static_cast<__int128>(lhs.b) - rhs.b;
  const __int128 dist = da * da + db * db;
  if (dist < 0 ||
      static_cast<unsigned __int128>(dist) >
          std::numeric_limits<std::uint64_t>::max()) {
    throw std::runtime_error("source path step distance overflows u64");
  }
  return static_cast<std::uint64_t>(dist);
}

std::vector<Point> require_source_path(const nlohmann::json& cert) {
  const nlohmann::json& raw = require_array(cert, "source_path");
  if (raw.empty()) {
    throw std::runtime_error("source_path must be nonempty");
  }
  std::vector<Point> path;
  path.reserve(raw.size());
  for (const nlohmann::json& item : raw) {
    if (!item.is_object()) {
      throw std::runtime_error("source_path item must be object");
    }
    Point point;
    point.a = require_i64(item, "a");
    point.b = require_i64(item, "b");
    point.norm_sq = require_u64(item, "norm_sq");
    if (point.a < 0 || point.b < 0) {
      throw std::runtime_error("source_path point outside first quadrant");
    }
    if (norm_sq_checked(point.a, point.b) != point.norm_sq) {
      throw std::runtime_error("source_path norm_sq mismatch");
    }
    if (!is_gaussian_prime_norm(point.norm_sq)) {
      throw std::runtime_error("source_path point is not Gaussian prime");
    }
    path.push_back(point);
  }
  return path;
}

void require_valid_source_path(const nlohmann::json& cert,
                               const nlohmann::json& metadata,
                               const nlohmann::json& geometry) {
  const std::vector<Point> source_path = require_source_path(cert);
  const Point endpoint = require_point(geometry, "endpoint");
  if (!(source_path.back() == endpoint)) {
    throw std::runtime_error("source_path does not terminate at endpoint");
  }
  const std::uint64_t k_sq = require_u64(geometry, "k_sq");
  if (require_string(metadata, "source_mode") == "ORIGIN_SOURCE" &&
      source_path.front().norm_sq > k_sq) {
    throw std::runtime_error("ORIGIN_SOURCE path does not start at Omega-neighbor");
  }
  const std::uint64_t terminal_radius =
      require_u64(geometry, "terminal_radius");
  const unsigned __int128 terminal_radius_sq =
      static_cast<unsigned __int128>(terminal_radius) * terminal_radius;
  for (const Point& path_point : source_path) {
    if (static_cast<unsigned __int128>(path_point.norm_sq) >
        terminal_radius_sq) {
      throw std::runtime_error("source_path point exceeds terminal radius");
    }
  }
  for (std::size_t i = 1; i < source_path.size(); ++i) {
    if (dist_sq_checked(source_path[i - 1], source_path[i]) > k_sq) {
      throw std::runtime_error("source_path step exceeds k_sq");
    }
  }
}

std::vector<std::int64_t> require_source_path_atom_ids(
    const nlohmann::json& cert) {
  const std::vector<Point> source_path = require_source_path(cert);
  std::vector<std::int64_t> atom_ids;
  atom_ids.reserve(source_path.size());
  for (const Point& point : source_path) {
    atom_ids.push_back(coordinate_atom_id_checked(point));
  }
  std::sort(atom_ids.begin(), atom_ids.end());
  atom_ids.erase(std::unique(atom_ids.begin(), atom_ids.end()),
                 atom_ids.end());
  return atom_ids;
}

class Sha256 {
 public:
  void update(const std::uint8_t* data, std::size_t size) {
    for (std::size_t i = 0; i < size; ++i) {
      buffer_[buffer_size_++] = data[i];
      bit_count_ += 8;
      if (buffer_size_ == 64) {
        transform(buffer_.data());
        buffer_size_ = 0;
      }
    }
  }

  std::array<std::uint8_t, 32> final() {
    buffer_[buffer_size_++] = 0x80;
    if (buffer_size_ > 56) {
      while (buffer_size_ < 64) buffer_[buffer_size_++] = 0;
      transform(buffer_.data());
      buffer_size_ = 0;
    }
    while (buffer_size_ < 56) buffer_[buffer_size_++] = 0;
    for (int i = 7; i >= 0; --i) {
      buffer_[buffer_size_++] =
          static_cast<std::uint8_t>((bit_count_ >> (i * 8)) & 0xffU);
    }
    transform(buffer_.data());

    std::array<std::uint8_t, 32> digest{};
    for (int i = 0; i < 8; ++i) {
      digest[i * 4 + 0] = static_cast<std::uint8_t>((state_[i] >> 24) & 0xffU);
      digest[i * 4 + 1] = static_cast<std::uint8_t>((state_[i] >> 16) & 0xffU);
      digest[i * 4 + 2] = static_cast<std::uint8_t>((state_[i] >> 8) & 0xffU);
      digest[i * 4 + 3] = static_cast<std::uint8_t>(state_[i] & 0xffU);
    }
    return digest;
  }

 private:
  static std::uint32_t rotr(std::uint32_t value, int bits) {
    return (value >> bits) | (value << (32 - bits));
  }

  void transform(const std::uint8_t block[64]) {
    static constexpr std::uint32_t k[64] = {
        0x428a2f98U, 0x71374491U, 0xb5c0fbcfU, 0xe9b5dba5U,
        0x3956c25bU, 0x59f111f1U, 0x923f82a4U, 0xab1c5ed5U,
        0xd807aa98U, 0x12835b01U, 0x243185beU, 0x550c7dc3U,
        0x72be5d74U, 0x80deb1feU, 0x9bdc06a7U, 0xc19bf174U,
        0xe49b69c1U, 0xefbe4786U, 0x0fc19dc6U, 0x240ca1ccU,
        0x2de92c6fU, 0x4a7484aaU, 0x5cb0a9dcU, 0x76f988daU,
        0x983e5152U, 0xa831c66dU, 0xb00327c8U, 0xbf597fc7U,
        0xc6e00bf3U, 0xd5a79147U, 0x06ca6351U, 0x14292967U,
        0x27b70a85U, 0x2e1b2138U, 0x4d2c6dfcU, 0x53380d13U,
        0x650a7354U, 0x766a0abbU, 0x81c2c92eU, 0x92722c85U,
        0xa2bfe8a1U, 0xa81a664bU, 0xc24b8b70U, 0xc76c51a3U,
        0xd192e819U, 0xd6990624U, 0xf40e3585U, 0x106aa070U,
        0x19a4c116U, 0x1e376c08U, 0x2748774cU, 0x34b0bcb5U,
        0x391c0cb3U, 0x4ed8aa4aU, 0x5b9cca4fU, 0x682e6ff3U,
        0x748f82eeU, 0x78a5636fU, 0x84c87814U, 0x8cc70208U,
        0x90befffaU, 0xa4506cebU, 0xbef9a3f7U, 0xc67178f2U,
    };

    std::uint32_t w[64] = {};
    for (int i = 0; i < 16; ++i) {
      w[i] = (static_cast<std::uint32_t>(block[i * 4 + 0]) << 24) |
             (static_cast<std::uint32_t>(block[i * 4 + 1]) << 16) |
             (static_cast<std::uint32_t>(block[i * 4 + 2]) << 8) |
             static_cast<std::uint32_t>(block[i * 4 + 3]);
    }
    for (int i = 16; i < 64; ++i) {
      const std::uint32_t s0 =
          rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
      const std::uint32_t s1 =
          rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }

    std::uint32_t a = state_[0];
    std::uint32_t b = state_[1];
    std::uint32_t c = state_[2];
    std::uint32_t d = state_[3];
    std::uint32_t e = state_[4];
    std::uint32_t f = state_[5];
    std::uint32_t g = state_[6];
    std::uint32_t h = state_[7];
    for (int i = 0; i < 64; ++i) {
      const std::uint32_t s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      const std::uint32_t ch = (e & f) ^ ((~e) & g);
      const std::uint32_t temp1 = h + s1 + ch + k[i] + w[i];
      const std::uint32_t s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      const std::uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
      const std::uint32_t temp2 = s0 + maj;
      h = g;
      g = f;
      f = e;
      e = d + temp1;
      d = c;
      c = b;
      b = a;
      a = temp1 + temp2;
    }
    state_[0] += a;
    state_[1] += b;
    state_[2] += c;
    state_[3] += d;
    state_[4] += e;
    state_[5] += f;
    state_[6] += g;
    state_[7] += h;
  }

  std::array<std::uint8_t, 64> buffer_{};
  std::size_t buffer_size_ = 0;
  std::uint64_t bit_count_ = 0;
  std::array<std::uint32_t, 8> state_{
      0x6a09e667U, 0xbb67ae85U, 0x3c6ef372U, 0xa54ff53aU,
      0x510e527fU, 0x9b05688cU, 0x1f83d9abU, 0x5be0cd19U};
};

std::string sha256_hex(const std::string& text) {
  Sha256 sha;
  sha.update(reinterpret_cast<const std::uint8_t*>(text.data()), text.size());
  const auto digest = sha.final();
  std::ostringstream out;
  out << std::hex << std::setfill('0');
  for (const std::uint8_t byte : digest) {
    out << std::setw(2) << static_cast<unsigned>(byte);
  }
  return out.str();
}

std::uint64_t coordinate_gaussian_prime_atom_norm_sq(std::int64_t id) {
  if (id < 0) {
    throw std::runtime_error(
        "terminal inventory replay contains negative TileOp-port atom id");
  }
  const std::uint64_t raw = static_cast<std::uint64_t>(id);
  const std::uint64_t a = raw >> 32;
  const std::uint64_t b = raw & 0xffffffffULL;
  const unsigned __int128 norm =
      static_cast<unsigned __int128>(a) * a +
      static_cast<unsigned __int128>(b) * b;
  if (norm > std::numeric_limits<std::uint64_t>::max()) {
    throw std::runtime_error("terminal inventory replay atom norm overflows u64");
  }
  const std::uint64_t norm_sq = static_cast<std::uint64_t>(norm);
  if (!is_gaussian_prime_norm(norm_sq)) {
    throw std::runtime_error(
        "terminal inventory replay atom is not a coordinate Gaussian prime");
  }
  return norm_sq;
}

bool is_canonical_tileop_port_atom_id(std::int64_t id) {
  if (id >= 0 || id == std::numeric_limits<std::int64_t>::min()) {
    return false;
  }
  const std::uint64_t raw = static_cast<std::uint64_t>(-1 - id);
  if ((raw >> 58U) != 0) {
    return false;
  }
  const std::uint64_t face = (raw >> 8U) & 0x3ULL;
  return face <= 3;
}

std::vector<std::int64_t> require_canonical_replay_atom_array(
    const nlohmann::json& parent, const char* field) {
  const nlohmann::json& raw = require_array(parent, field);
  std::vector<std::int64_t> ids;
  ids.reserve(raw.size());
  for (const nlohmann::json& item : raw) {
    if (!item.is_number_integer()) {
      throw std::runtime_error(std::string(field) + " item is not integer");
    }
    const std::int64_t id = item.get<std::int64_t>();
    (void)coordinate_gaussian_prime_atom_norm_sq(id);
    ids.push_back(id);
  }
  for (std::size_t i = 1; i < ids.size(); ++i) {
    if (ids[i - 1] == ids[i]) {
      throw std::runtime_error(std::string(field) + " contains duplicates");
    }
    if (ids[i - 1] > ids[i]) {
      throw std::runtime_error(std::string(field) +
                               " is not in canonical raw order");
    }
  }
  return ids;
}

std::string inventory_digest(const std::vector<std::int64_t>& ids) {
  std::ostringstream payload;
  payload << "LB_SOURCE_INVENTORY_V1\n";
  for (const std::int64_t id : ids) {
    payload << id << "\n";
  }
  return sha256_hex(payload.str());
}

std::vector<std::int64_t> max_norm_atom_ids(
    const std::vector<std::int64_t>& ids,
    std::uint64_t& max_norm_sq) {
  std::vector<std::int64_t> ties;
  max_norm_sq = 0;
  for (const std::int64_t id : ids) {
    const std::uint64_t norm_sq = coordinate_gaussian_prime_atom_norm_sq(id);
    if (ties.empty() || norm_sq > max_norm_sq) {
      max_norm_sq = norm_sq;
      ties = {id};
    } else if (norm_sq == max_norm_sq) {
      ties.push_back(id);
    }
  }
  return ties;
}

std::vector<std::int64_t> require_summary_ties(const nlohmann::json& summary) {
  const nlohmann::json& raw = require_array(summary, "max_norm_atom_ids");
  std::vector<std::int64_t> ties;
  ties.reserve(raw.size());
  for (const nlohmann::json& item : raw) {
    if (!item.is_number_integer()) {
      throw std::runtime_error("max_norm_atom_ids item is not integer");
    }
    const std::int64_t id = item.get<std::int64_t>();
    (void)coordinate_gaussian_prime_atom_norm_sq(id);
    ties.push_back(id);
  }
  if (!std::is_sorted(ties.begin(), ties.end())) {
    throw std::runtime_error("max_norm_atom_ids is not canonical");
  }
  if (std::adjacent_find(ties.begin(), ties.end()) != ties.end()) {
    throw std::runtime_error("max_norm_atom_ids contains duplicates");
  }
  return ties;
}

std::string read_file_bytes(const std::filesystem::path& path) {
  std::ifstream in(path, std::ios::binary);
  if (!in) throw std::runtime_error("cannot open referenced artifact");
  std::ostringstream buffer;
  buffer << in.rdbuf();
  if (!in.good() && !in.eof()) {
    throw std::runtime_error("cannot read referenced artifact");
  }
  return buffer.str();
}

void require_terminal_inventory_replay_binding(
    const nlohmann::json& replay_input, const nlohmann::json& replay_result,
    const nlohmann::json& accumulator, const nlohmann::json& summary,
    const std::vector<std::int64_t>& required_source_path_atom_ids) {
  if (require_string(replay_input, "schema") !=
      "lb_source_terminal_inventory_replay_v1") {
    throw std::runtime_error("inventory replay input schema mismatch");
  }
  if (require_string(replay_input, "domain") !=
      "coordinate_gaussian_prime_atoms") {
    throw std::runtime_error("inventory replay input domain mismatch");
  }
  const std::string terminal_death_root =
      require_string(accumulator, "terminal_death_root");
  if (require_string(replay_input, "terminal_death_root") !=
          terminal_death_root ||
      require_string(replay_input, "expected_terminal_death_root") !=
          terminal_death_root) {
    throw std::runtime_error("inventory replay input terminal root mismatch");
  }
  for (const char* field : {"complete_stream_observed", "overflow_checked",
                            "retired_component_finalized"}) {
    if (!require_bool(replay_input, field)) {
      throw std::runtime_error(std::string("inventory replay input ") + field +
                               " is false");
    }
  }
  const std::vector<std::int64_t> replay_ids =
      require_canonical_replay_atom_array(replay_input, "inventory_atom_ids");
  if (replay_ids.empty()) {
    throw std::runtime_error("inventory replay input is empty");
  }
  for (const std::int64_t atom_id : required_source_path_atom_ids) {
    if (!std::binary_search(replay_ids.begin(), replay_ids.end(), atom_id)) {
      throw std::runtime_error("inventory replay omits source path atom");
    }
  }
  const std::vector<std::int64_t> expected_ids =
      require_canonical_replay_atom_array(replay_input, "expected_atom_ids");
  if (replay_ids != expected_ids) {
    throw std::runtime_error("inventory replay input expected set mismatch");
  }
  const nlohmann::json& expected_summary =
      require_object(replay_input, "expected_summary");
  const std::string digest = inventory_digest(replay_ids);
  std::uint64_t max_norm_sq = 0;
  const std::vector<std::int64_t> ties =
      max_norm_atom_ids(replay_ids, max_norm_sq);
  if (require_u64(expected_summary, "count") != replay_ids.size() ||
      require_string(expected_summary, "digest_algorithm") !=
          "sha256:lb_source_inventory_v1" ||
      require_string(expected_summary, "digest_hex") != digest ||
      require_u64(expected_summary, "max_norm_sq") != max_norm_sq ||
      require_summary_ties(expected_summary) != ties) {
    throw std::runtime_error("inventory replay expected summary mismatch");
  }
  if (require_string(replay_result, "evidence_id") !=
      require_string(replay_input, "evidence_id")) {
    throw std::runtime_error("inventory replay evidence id mismatch");
  }
  if (require_string(replay_result, "terminal_death_root") !=
      terminal_death_root) {
    throw std::runtime_error("inventory replay result terminal root mismatch");
  }
  if (require_u64(replay_result, "count") != replay_ids.size() ||
      require_string(replay_result, "digest_hex") != digest ||
      require_u64(replay_result, "max_norm_sq") != max_norm_sq ||
      require_summary_ties(replay_result) != ties) {
    throw std::runtime_error("inventory replay result does not match input");
  }
  if (require_u64(summary, "count") != replay_ids.size() ||
      require_string(summary, "digest_hex") != digest ||
      require_u64(summary, "max_norm_sq") != max_norm_sq ||
      require_summary_ties(summary) != ties) {
    throw std::runtime_error("inventory replay result does not match cert summary");
  }
}

std::filesystem::path require_relative_artifact_path(
    const nlohmann::json& artifact, const char* field) {
  const std::string raw = require_string(artifact, field);
  if (raw.empty()) {
    throw std::runtime_error(std::string(field) + " must be nonempty");
  }
  const std::filesystem::path path(raw);
  if (path.is_absolute()) {
    throw std::runtime_error(std::string(field) + " must be relative");
  }
  const std::filesystem::path normalized = path.lexically_normal();
  if (normalized.empty() || normalized == ".") {
    throw std::runtime_error(std::string(field) + " must name a file");
  }
  for (const auto& part : normalized) {
    if (part == "..") {
      throw std::runtime_error(std::string(field) +
                               " must not escape ledger directory");
    }
  }
  return normalized;
}

struct BoundArtifact {
  std::filesystem::path path;
  std::string name;
  std::uint64_t byte_count = 0;
  std::string sha256;
  std::string bytes;
};

BoundArtifact load_bound_artifact(const nlohmann::json& artifact,
                                  const std::filesystem::path& ledger_dir) {
  BoundArtifact bound;
  bound.path = require_relative_artifact_path(artifact, "relative_path");
  bound.name = require_string(artifact, "name");
  if (!sane_token(bound.name) || bound.name != bound.path.filename().string()) {
    throw std::runtime_error("artifact name mismatch");
  }
  bound.byte_count = require_u64(artifact, "byte_count");
  bound.sha256 = require_string(artifact, "sha256");
  if (!sha256_hex_shape(bound.sha256)) {
    throw std::runtime_error("artifact sha256 must be lowercase hex");
  }
  bound.bytes = read_file_bytes(ledger_dir / bound.path);
  if (bound.bytes.size() != bound.byte_count) {
    throw std::runtime_error("artifact byte count mismatch");
  }
  if (sha256_hex(bound.bytes) != bound.sha256) {
    throw std::runtime_error("artifact sha256 mismatch");
  }
  return bound;
}

nlohmann::json load_bound_json_artifact(
    const nlohmann::json& artifact, const std::filesystem::path& ledger_dir,
    BoundArtifact* bound_out = nullptr) {
  BoundArtifact bound = load_bound_artifact(artifact, ledger_dir);
  nlohmann::json parsed = nlohmann::json::parse(bound.bytes);
  if (bound_out != nullptr) *bound_out = std::move(bound);
  return parsed;
}

void require_same_string(const nlohmann::json& lhs, const char* lhs_field,
                         const nlohmann::json& rhs, const char* rhs_field) {
  if (require_string(lhs, lhs_field) != require_string(rhs, rhs_field)) {
    throw std::runtime_error(std::string(lhs_field) + " binding mismatch");
  }
}

void require_same_u64(const nlohmann::json& lhs, const char* lhs_field,
                      const nlohmann::json& rhs, const char* rhs_field) {
  if (require_u64(lhs, lhs_field) != require_u64(rhs, rhs_field)) {
    throw std::runtime_error(std::string(lhs_field) + " binding mismatch");
  }
}

void require_live_handoff_separator_payload(const nlohmann::json& handoff) {
  const nlohmann::json& separator = require_object(handoff, "separator");
  const nlohmann::json& carry_atoms = require_array(separator, "carry_atoms");
  if (carry_atoms.empty()) {
    throw std::runtime_error("live handoff carries no separator atoms");
  }
  std::vector<std::int64_t> carry_ids;
  carry_ids.reserve(carry_atoms.size());
  for (const nlohmann::json& raw_atom : carry_atoms) {
    if (!raw_atom.is_object()) {
      throw std::runtime_error("live handoff carry atom must be object");
    }
    const std::int64_t atom_id = require_i64(raw_atom, "id");
    const std::uint64_t norm_sq = require_u64(raw_atom, "norm_sq");
    if ((atom_id < 0 && !is_canonical_tileop_port_atom_id(atom_id)) ||
        norm_sq == 0) {
      throw std::runtime_error("live handoff carry atom is invalid");
    }
    carry_ids.push_back(atom_id);
  }
  std::sort(carry_ids.begin(), carry_ids.end());
  if (std::adjacent_find(carry_ids.begin(), carry_ids.end()) !=
      carry_ids.end()) {
    throw std::runtime_error("live handoff carry atoms contain duplicates");
  }

  const nlohmann::json& partition =
      require_array(separator, "component_partition");
  const nlohmann::json& source_bits =
      require_array(separator, "source_bit_per_component");
  if (partition.empty()) {
    throw std::runtime_error("live handoff has no separator components");
  }
  if (partition.size() != source_bits.size()) {
    throw std::runtime_error("live handoff component/source-bit mismatch");
  }
  bool saw_source_component = false;
  bool saw_neutral_component = false;
  std::vector<std::int64_t> component_ids;
  for (std::size_t c = 0; c < partition.size(); ++c) {
    if (!source_bits[c].is_boolean()) {
      throw std::runtime_error("live handoff source bit must be boolean");
    }
    const bool source_bit = source_bits[c].get<bool>();
    saw_source_component = saw_source_component || source_bit;
    saw_neutral_component = saw_neutral_component || !source_bit;
    const nlohmann::json& component = partition[c];
    if (!component.is_array() || component.empty()) {
      throw std::runtime_error("live handoff component must be nonempty array");
    }
    for (const nlohmann::json& raw_atom_id : component) {
      const std::int64_t atom_id =
          require_i64_value(raw_atom_id, "live handoff component atom");
      if (!std::binary_search(carry_ids.begin(), carry_ids.end(), atom_id)) {
        throw std::runtime_error(
            "live handoff component references missing carry atom");
      }
      component_ids.push_back(atom_id);
    }
  }
  std::sort(component_ids.begin(), component_ids.end());
  if (component_ids != carry_ids) {
    throw std::runtime_error(
        "live handoff components do not partition carry atoms");
  }
  if (!saw_source_component || !saw_neutral_component) {
    throw std::runtime_error(
        "live handoff must carry both source and neutral components");
  }
}

void require_summary_ties_match(const nlohmann::json& lhs,
                                const nlohmann::json& rhs) {
  if (require_array(lhs, "max_norm_atom_ids") !=
      require_array(rhs, "max_norm_atom_ids")) {
    throw std::runtime_error("max_norm_atom_ids binding mismatch");
  }
}

bool array_has_i64(const nlohmann::json& array, std::int64_t needle) {
  for (const nlohmann::json& item : array) {
    if (item.is_number_integer() && item.get<std::int64_t>() == needle) {
      return true;
    }
    if (item.is_number_unsigned() &&
        item.get<std::uint64_t>() <=
            static_cast<std::uint64_t>(std::numeric_limits<std::int64_t>::max()) &&
        static_cast<std::int64_t>(item.get<std::uint64_t>()) == needle) {
      return true;
    }
  }
  return false;
}

bool is_k26_terminal_claim(const std::string& claim_label,
                           const nlohmann::json& geometry) {
  return claim_label == "SOURCE_ORIGIN_K26" ||
         require_string(geometry, "geometry_id") == "SOURCE_ORIGIN_K26";
}

void require_k26_terminal_geometry(const std::string& claim_label,
                                   const nlohmann::json& geometry,
                                   const nlohmann::json& run_identity,
                                   const nlohmann::json& bz_schedule) {
  if (claim_label != "SOURCE_ORIGIN_K26" ||
      require_string(geometry, "geometry_id") != "SOURCE_ORIGIN_K26" ||
      require_string(run_identity, "geometry_id") != "SOURCE_ORIGIN_K26") {
    throw std::runtime_error("SOURCE_ORIGIN_K26 ledger label binding mismatch");
  }
  if (require_string(run_identity, "source_mode") != "ORIGIN_SOURCE") {
    throw std::runtime_error(
        "SOURCE_ORIGIN_K26 terminal ledger requires ORIGIN_SOURCE");
  }
  if (require_u64(geometry, "k_sq") != kK26Sq ||
      require_u64(geometry, "terminal_radius") != kK26TerminalRadius) {
    throw std::runtime_error(
        "SOURCE_ORIGIN_K26 terminal ledger has wrong K26 constants");
  }
  const Point endpoint = require_point(geometry, "endpoint");
  if (endpoint.a != kK26EndpointA || endpoint.b != kK26EndpointB ||
      endpoint.norm_sq != kK26EndpointNormSq) {
    throw std::runtime_error(
        "SOURCE_ORIGIN_K26 terminal ledger endpoint is not canonical");
  }
  if (require_string(run_identity, "bz_status") != kK26BzStatus ||
      require_string(bz_schedule, "status") != kK26BzStatus ||
      require_string(bz_schedule, "digest_algorithm") != kK26BzDigestAlgorithm ||
      require_string(bz_schedule, "digest_hex") != kK26BzDigestHex ||
      require_string(run_identity, "bz_schedule_digest_hex") != kK26BzDigestHex) {
    throw std::runtime_error(
        "SOURCE_ORIGIN_K26 terminal ledger requires repaired K26 BZ schedule");
  }
}

void require_k26_terminal_cert_metadata(const nlohmann::json& metadata) {
  if (require_string(metadata, "bz_status") != kK26BzStatus ||
      require_string(metadata, "bz_schedule_digest_algorithm") !=
          kK26BzDigestAlgorithm ||
      require_string(metadata, "bz_schedule_digest_hex") != kK26BzDigestHex) {
    throw std::runtime_error(
        "SOURCE_ORIGIN_K26 cert metadata requires repaired K26 BZ schedule");
  }
}

void require_k26_terminal_summary(const nlohmann::json& summary) {
  if (require_u64(summary, "count") != kK26ExpectedComponentSize ||
      require_u64(summary, "max_norm_sq") != kK26EndpointNormSq ||
      !array_has_i64(require_array(summary, "max_norm_atom_ids"),
                     kK26EndpointAtomId)) {
    throw std::runtime_error(
        "SOURCE_ORIGIN_K26 terminal summary does not match Tsuchimura component");
  }
}

void verify_terminal_ledger(const nlohmann::json& ledger,
                            const std::filesystem::path& ledger_dir) {
  if (!ledger.is_object()) throw std::runtime_error("ledger must be object");
  if (require_string(ledger, "schema") !=
      "lb_source_terminal_proof_ledger_v1") {
    throw std::runtime_error(
        "schema is not lb_source_terminal_proof_ledger_v1");
  }
  if (require_string(ledger, "claim_status") !=
      "SOURCE_TERMINAL_PROOF_LEDGER_DRAFT") {
    throw std::runtime_error("terminal proof ledger claim_status is not draft");
  }
  if (!sane_token(require_string(ledger, "ledger_id"))) {
    throw std::runtime_error("ledger_id is malformed");
  }
  const std::string claim_label = require_string(ledger, "claim_label");
  if (!sane_token(claim_label)) {
    throw std::runtime_error("claim_label is malformed");
  }
  if (has_field(ledger, "embedded_replay_evidence")) {
    throw std::runtime_error("embedded replay evidence is not accepted");
  }

  const nlohmann::json& geometry = require_object(ledger, "geometry");
  if (claim_label != require_string(geometry, "geometry_id")) {
    throw std::runtime_error("claim_label geometry binding mismatch");
  }
  const nlohmann::json& run_identity =
      require_object(ledger, "run_identity");
  const nlohmann::json& bz_schedule =
      require_object(ledger, "bz_schedule");
  require_same_string(run_identity, "bz_schedule_digest_hex", bz_schedule,
                      "digest_hex");
  require_same_string(run_identity, "bz_status", bz_schedule, "status");
  if (require_string(bz_schedule, "status") != "BZ_CLEAN_DIAGNOSTIC" &&
      require_string(bz_schedule, "status") !=
          "BZ_REPAIRED_SCHEDULE_PASS_NON_SOURCE") {
    throw std::runtime_error("BZ schedule status is not accepted");
  }
  if (!sha256_hex_shape(require_string(bz_schedule, "digest_hex"))) {
    throw std::runtime_error("BZ schedule digest is malformed");
  }
  const bool is_k26 = is_k26_terminal_claim(claim_label, geometry);
  if (is_k26) {
    require_k26_terminal_geometry(claim_label, geometry, run_identity,
                                  bz_schedule);
  }

  const nlohmann::json& incoming =
      require_object(ledger, "incoming_handoff");
  BoundArtifact incoming_bound;
  const nlohmann::json incoming_artifact = load_bound_json_artifact(
      require_object(incoming, "artifact"), ledger_dir, &incoming_bound);
  if (require_string(incoming_artifact, "schema") != "LiveHandoffV1") {
    throw std::runtime_error("incoming handoff schema mismatch");
  }
  for (const char* field : {"band_index", "cut_radius", "k_sq"}) {
    require_same_u64(incoming, field, incoming_artifact, field);
  }
  require_same_u64(incoming, "carry_width", incoming_artifact, "carry_width");
  if (require_u64(incoming_artifact, "carry_width") !=
      ceil_sqrt_u64(require_u64(incoming_artifact, "k_sq"))) {
    throw std::runtime_error("incoming handoff carry width mismatch");
  }
  for (const char* field : {"source_id", "source_mode",
                            "schedule_digest_hex", "oracle_id", "build_id",
                            "geometry_id"}) {
    require_same_string(incoming, field, incoming_artifact, field);
  }
  require_same_string(incoming, "overflow_summary", incoming_artifact,
                      "overflow_summary");
  if (require_string(incoming_artifact, "overflow_summary") != "none") {
    throw std::runtime_error("incoming handoff overflow summary is not clean");
  }
  require_same_string(incoming_artifact, "schedule_digest_algorithm",
                      bz_schedule, "digest_algorithm");
  for (const char* field : {"commit_id", "support_envelope_id",
                            "boundary_ownership", "port_overhang_policy"}) {
    require_same_string(incoming_artifact, field, run_identity, field);
  }
  require_same_string(incoming, "source_id", run_identity, "source_id");
  require_same_string(incoming, "source_mode", run_identity, "source_mode");
  require_same_string(incoming, "schedule_digest_hex", run_identity,
                      "schedule_digest_hex");
  require_same_string(incoming, "oracle_id", run_identity, "oracle_id");
  require_same_string(incoming, "build_id", run_identity, "build_id");
  require_same_string(incoming, "geometry_id", geometry, "geometry_id");
  require_same_u64(incoming, "k_sq", geometry, "k_sq");
  require_live_handoff_separator_payload(incoming_artifact);

  const BoundArtifact chunk_ledger_bound = load_bound_artifact(
      require_object(ledger, "chunk_ledger_artifact"), ledger_dir);

  const nlohmann::json& terminal_death =
      require_object(ledger, "terminal_death");
  BoundArtifact death_bound;
  const nlohmann::json death_artifact = load_bound_json_artifact(
      require_object(terminal_death, "artifact"), ledger_dir, &death_bound);
  if (require_string(terminal_death, "previous_handoff_sha256") !=
      incoming_bound.sha256) {
    throw std::runtime_error("terminal death previous handoff hash mismatch");
  }
  require_same_string(terminal_death, "previous_handoff_sha256",
                      death_artifact, "previous_handoff_sha256");
  require_same_string(terminal_death, "terminal_death_root", death_artifact,
                      "terminal_death_root");
  require_same_string(terminal_death, "chunk_ledger_sha256", death_artifact,
                      "chunk_ledger_sha256");
  if (require_string(terminal_death, "chunk_ledger_sha256") !=
      chunk_ledger_bound.sha256) {
    throw std::runtime_error("terminal death chunk ledger hash mismatch");
  }

  const nlohmann::json& bridge =
      require_object(ledger, "bridge_obligations");
  if (require_string(bridge, "scope") != "diagnostic_source_only") {
    throw std::runtime_error(
        "bridge obligations must mark source-only scope as diagnostic");
  }
  const nlohmann::json bridge_artifact = load_bound_json_artifact(
      require_object(bridge, "artifact"), ledger_dir);
  if (require_string(bridge_artifact, "schema") !=
      "lb_source_bridge_obligations_v1") {
    throw std::runtime_error("bridge evidence schema mismatch");
  }
  require_same_string(bridge_artifact, "source_id", run_identity, "source_id");
  require_same_string(bridge_artifact, "source_mode", run_identity,
                      "source_mode");
  require_same_string(bridge_artifact, "geometry_id", geometry,
                      "geometry_id");
  require_same_u64(bridge_artifact, "k_sq", geometry, "k_sq");
  if (require_string(bridge_artifact, "incoming_handoff_sha256") !=
      incoming_bound.sha256) {
    throw std::runtime_error("bridge evidence incoming handoff hash mismatch");
  }
  if (require_string(bridge_artifact, "chunk_ledger_sha256") !=
      chunk_ledger_bound.sha256) {
    throw std::runtime_error("bridge evidence chunk ledger hash mismatch");
  }
  if (require_string(bridge_artifact, "claim_bridge_safety_gate") !=
      "all_incoming_coordinate_carry_unsafe_candidates") {
    throw std::runtime_error("bridge evidence claim gate mismatch");
  }
  if (require_string(bridge_artifact, "claim_bridge_safety_proof_status") !=
      "NON_CLAIM_GATE_EVIDENCE") {
    throw std::runtime_error("bridge evidence proof status mismatch");
  }
  if (require_string(bridge_artifact, "carry_scope") !=
      "all_incoming_coordinate_carry_atoms") {
    throw std::runtime_error("bridge evidence carry scope mismatch");
  }
  if (require_string(bridge_artifact, "closure_semantics") !=
      "neutral_carry_retained_until_after_first_band_closure") {
    throw std::runtime_error("bridge evidence closure semantics mismatch");
  }
  if (require_string(bridge_artifact, "source_bridge_safety_scope") !=
      "diagnostic_preclosure_telemetry") {
    throw std::runtime_error("bridge evidence diagnostic scope mismatch");
  }
  if (require_string(bridge_artifact, "hostile_fixture_id") !=
      "neutral_unsafe_bridge_later_welds_into_source") {
    throw std::runtime_error("bridge evidence hostile fixture mismatch");
  }
  if (!require_bool(bridge_artifact,
                    "hostile_fixture_rejects_under_claim_gate")) {
    throw std::runtime_error("bridge hostile fixture rejection is missing");
  }
  if (!require_bool(bridge, "all_incoming_checked")) {
    throw std::runtime_error("bridge all-incoming check is missing");
  }
  if (require_bool(bridge_artifact, "all_incoming_checked") !=
      require_bool(bridge, "all_incoming_checked")) {
    throw std::runtime_error("bridge all-incoming evidence mismatch");
  }
  if (require_u64(bridge, "all_incoming_unsafe_candidate_atoms") != 0) {
    throw std::runtime_error("all-incoming unsafe bridge count is nonzero");
  }
  if (require_u64(bridge_artifact, "all_incoming_unsafe_candidate_atoms") !=
      require_u64(bridge, "all_incoming_unsafe_candidate_atoms")) {
    throw std::runtime_error("bridge all-incoming unsafe evidence mismatch");
  }
  if (require_u64(bridge, "diagnostic_source_only_unsafe_candidate_atoms") !=
      0) {
    throw std::runtime_error("diagnostic source-only bridge count is nonzero");
  }
  if (require_u64(bridge_artifact,
                  "diagnostic_source_only_unsafe_candidate_atoms") !=
      require_u64(bridge, "diagnostic_source_only_unsafe_candidate_atoms")) {
    throw std::runtime_error("bridge diagnostic unsafe evidence mismatch");
  }

  const nlohmann::json& cert_binding =
      require_object(ledger, "source_dead_cert");
  if (require_string(cert_binding, "expected_status") !=
      "SOURCE_DEAD_CERT_DRAFT_PASS") {
    throw std::runtime_error("source-dead cert expected status mismatch");
  }
  BoundArtifact cert_bound;
  const nlohmann::json cert = load_bound_json_artifact(
      require_object(cert_binding, "artifact"), ledger_dir, &cert_bound);
  if (require_string(cert, "schema") != "lb_source_dead_cert_draft_v1") {
    throw std::runtime_error("source-dead cert schema mismatch");
  }
  if (has_field(cert, "proof_status") &&
      require_string(cert, "proof_status") == "SUMMARY_ONLY_NON_CLAIM") {
    throw std::runtime_error("summary-only non-claim cert is not accepted");
  }
  if (has_field(cert, "non_claim")) {
    throw std::runtime_error("non-claim source-dead cert is not accepted");
  }
  if (has_field(cert, "terminal_source_inventory_replay_evidence")) {
    throw std::runtime_error("embedded replay evidence is not accepted");
  }
  if (require_string(cert, "terminal_source_inventory_mode") !=
      "claim_grade_accumulator") {
    throw std::runtime_error(
        "terminal ledger requires claim-grade accumulator cert");
  }
  if (!require_bool(cert, "negative_guard_pass")) {
    throw std::runtime_error("negative guard is false");
  }
  if (require_string(cert, "source_path_provenance") !=
      "coordinate_gaussian_prime_path") {
    throw std::runtime_error("mixed coordinate/port path provenance rejected");
  }
  require_same_u64(cert, "k_sq", geometry, "k_sq");
  require_same_u64(cert, "terminal_radius", geometry, "terminal_radius");
  if (require_object(cert, "endpoint") != require_object(geometry, "endpoint")) {
    throw std::runtime_error("endpoint binding mismatch");
  }
  const Point endpoint = require_point(geometry, "endpoint");
  const nlohmann::json& guard_binding =
      require_object(ledger, "terminal_negative_guard");
  const nlohmann::json guard_artifact = load_bound_json_artifact(
      require_object(guard_binding, "artifact"), ledger_dir);
  if (require_string(guard_artifact, "schema") !=
      "lb_source_terminal_negative_guard_v1") {
    throw std::runtime_error("terminal guard evidence schema mismatch");
  }
  require_same_string(guard_artifact, "source_id", run_identity, "source_id");
  require_same_string(guard_artifact, "source_mode", run_identity,
                      "source_mode");
  require_same_string(guard_artifact, "geometry_id", geometry, "geometry_id");
  require_same_u64(guard_artifact, "k_sq", geometry, "k_sq");
  require_same_u64(guard_artifact, "terminal_radius", geometry,
                   "terminal_radius");
  if (require_object(guard_artifact, "endpoint") !=
      require_object(geometry, "endpoint")) {
    throw std::runtime_error("terminal guard endpoint binding mismatch");
  }
  if (require_i64(guard_artifact, "endpoint_atom_id") !=
      coordinate_atom_id_checked(endpoint)) {
    throw std::runtime_error("terminal guard endpoint atom mismatch");
  }
  require_same_string(guard_artifact, "terminal_death_root", terminal_death,
                      "terminal_death_root");
  if (require_string(guard_artifact, "guard_rule") !=
      "ceil_sqrt_k_terminal_shell") {
    throw std::runtime_error("terminal guard rule mismatch");
  }
  const std::uint64_t guard_width = ceil_sqrt_u64(require_u64(geometry, "k_sq"));
  if (require_u64(guard_artifact, "guard_width") != guard_width) {
    throw std::runtime_error("terminal guard width mismatch");
  }
  const std::uint64_t terminal_radius =
      require_u64(geometry, "terminal_radius");
  if (terminal_radius <= guard_width) {
    throw std::runtime_error("terminal guard radius is too small");
  }
  const std::uint64_t guard_inner_radius = terminal_radius - guard_width;
  if (require_u64(guard_artifact, "guard_inner_radius") !=
      guard_inner_radius) {
    throw std::runtime_error("terminal guard inner radius mismatch");
  }
  if (require_u64(guard_artifact, "endpoint_norm_sq") != endpoint.norm_sq) {
    throw std::runtime_error("terminal guard endpoint norm mismatch");
  }
  const unsigned __int128 terminal_radius_sq =
      static_cast<unsigned __int128>(terminal_radius) * terminal_radius;
  const unsigned __int128 guard_inner_radius_sq =
      static_cast<unsigned __int128>(guard_inner_radius) * guard_inner_radius;
  const bool inside_terminal = endpoint.norm_sq < terminal_radius_sq;
  const bool inside_guard_inner = endpoint.norm_sq < guard_inner_radius_sq;
  if (require_bool(guard_artifact, "endpoint_inside_terminal_radius") !=
      inside_terminal) {
    throw std::runtime_error("terminal guard radius evidence mismatch");
  }
  if (require_bool(guard_artifact, "endpoint_inside_guard_inner_radius") !=
      inside_guard_inner) {
    throw std::runtime_error("terminal guard shell evidence mismatch");
  }
  if (!inside_terminal || !inside_guard_inner ||
      !require_bool(guard_artifact, "negative_guard_pass")) {
    throw std::runtime_error("terminal negative guard evidence failed");
  }
  if (require_bool(guard_artifact, "negative_guard_pass") !=
      require_bool(cert, "negative_guard_pass")) {
    throw std::runtime_error("terminal guard cert binding mismatch");
  }
  const nlohmann::json& metadata = require_object(cert, "metadata");
  for (const char* field : {"source_id", "source_mode", "geometry_id",
                            "build_id", "commit_id", "support_envelope_id",
                            "boundary_ownership", "port_overhang_policy",
                            "bz_status",
                            "bz_schedule_digest_hex"}) {
    require_same_string(metadata, field, run_identity, field);
  }
  if (is_k26) {
    require_k26_terminal_cert_metadata(metadata);
  }
  require_valid_source_path(cert, metadata, geometry);

  const nlohmann::json& accumulator =
      require_object(cert, "terminal_source_inventory_accumulator");
  if (require_string(accumulator, "mode") !=
      "claim_grade_digest_accumulator") {
    throw std::runtime_error("producer-only accumulator proof is not accepted");
  }
  if (has_field(accumulator, "independent_replay")) {
    throw std::runtime_error("nested producer replay is not accepted");
  }
  for (const char* field : {"complete_stream_observed", "canonical_order",
                            "duplicate_free", "retired_component_finalized",
                            "overflow_checked",
                            "claim_grade_inventory_accepted"}) {
    if (!require_bool(accumulator, field)) {
      throw std::runtime_error(std::string("accumulator ") + field +
                               " is false");
    }
  }
  if (require_bool(accumulator, "listed_inventory_present")) {
    throw std::runtime_error("accumulator reports listed inventory");
  }
  require_same_string(accumulator, "terminal_death_root", terminal_death,
                      "terminal_death_root");
  require_same_string(accumulator, "terminal_death_root", death_artifact,
                      "terminal_death_root");

  const nlohmann::json& replay_binding =
      require_object(ledger, "inventory_replay_result");
  if (require_string(replay_binding, "expected_status") !=
      "SOURCE_TERMINAL_INVENTORY_REPLAY_PASS") {
    throw std::runtime_error("inventory replay expected status mismatch");
  }
  const nlohmann::json& replay_input_binding =
      require_object(ledger, "inventory_replay_input");
  BoundArtifact replay_input_bound;
  const nlohmann::json replay_input = load_bound_json_artifact(
      require_object(replay_input_binding, "artifact"), ledger_dir,
      &replay_input_bound);
  BoundArtifact replay_bound;
  const nlohmann::json replay = load_bound_json_artifact(
      require_object(replay_binding, "artifact"), ledger_dir, &replay_bound);
  const nlohmann::json& cert_replay_input_artifact = require_object(
      cert, "terminal_source_inventory_replay_input_artifact");
  if (require_string(cert_replay_input_artifact, "name") !=
          replay_input_bound.name ||
      require_u64(cert_replay_input_artifact, "byte_count") !=
          replay_input_bound.byte_count ||
      require_string(cert_replay_input_artifact, "sha256") !=
          replay_input_bound.sha256) {
    throw std::runtime_error("cert replay input artifact binding mismatch");
  }
  const nlohmann::json& cert_replay_artifact = require_object(
      cert, "terminal_source_inventory_replay_result_artifact");
  if (require_string(cert_replay_artifact, "name") != replay_bound.name ||
      require_u64(cert_replay_artifact, "byte_count") !=
          replay_bound.byte_count ||
      require_string(cert_replay_artifact, "sha256") != replay_bound.sha256) {
    throw std::runtime_error(
        "cert replay result artifact binding mismatch");
  }
  if (require_string(replay, "schema") !=
          "lb_source_terminal_inventory_replay_result_v1" ||
      require_string(replay, "status") !=
          "SOURCE_TERMINAL_INVENTORY_REPLAY_PASS") {
    throw std::runtime_error("inventory replay result did not pass");
  }
  if (require_string(replay, "verifier") !=
      "source_terminal_inventory_replay_check") {
    throw std::runtime_error("inventory replay verifier mismatch");
  }
  if (require_string(replay, "domain") !=
      "coordinate_gaussian_prime_atoms") {
    throw std::runtime_error("inventory replay domain mismatch");
  }
  for (const char* field : {"complete_stream_observed", "canonical_order",
                            "duplicate_free", "overflow_checked",
                            "retired_component_finalized"}) {
    if (!require_bool(replay, field)) {
      throw std::runtime_error(std::string("inventory replay ") + field +
                               " is false");
    }
  }

  const nlohmann::json& summary =
      require_object(cert, "terminal_source_inventory_summary");
  const std::vector<std::int64_t> source_path_atom_ids =
      require_source_path_atom_ids(cert);
  require_terminal_inventory_replay_binding(replay_input, replay, accumulator,
                                            summary, source_path_atom_ids);
  if (is_k26) {
    require_k26_terminal_summary(summary);
  }
  require_same_u64(replay, "count", summary, "count");
  require_same_string(replay, "digest_algorithm", summary, "digest_algorithm");
  require_same_string(replay, "digest_hex", summary, "digest_hex");
  require_same_u64(replay, "max_norm_sq", summary, "max_norm_sq");
  require_summary_ties_match(replay, summary);
  require_same_u64(accumulator, "count", summary, "count");
  require_same_string(accumulator, "digest_algorithm", summary,
                      "digest_algorithm");
  require_same_string(accumulator, "digest_hex", summary, "digest_hex");
  require_same_u64(accumulator, "max_norm_sq", summary, "max_norm_sq");
  require_summary_ties_match(accumulator, summary);
  require_same_string(replay, "terminal_death_root", terminal_death,
                      "terminal_death_root");
}

}  // namespace

int main(int argc, char** argv) {
  if (argc != 2) {
    std::cerr << "usage: source_terminal_proof_ledger_check <ledger.json>\n";
    return 2;
  }

  try {
    const std::filesystem::path ledger_path(argv[1]);
    std::ifstream in(ledger_path);
    if (!in) throw std::runtime_error("cannot open ledger file");
    const nlohmann::json ledger = nlohmann::json::parse(in);
    verify_terminal_ledger(ledger, ledger_path.parent_path());
    std::cout << "{\"status\":\"SOURCE_TERMINAL_PROOF_LEDGER_PASS\"}\n";
    return 0;
  } catch (const std::exception& e) {
    std::cerr << "SOURCE_TERMINAL_PROOF_LEDGER_REJECT: " << e.what() << "\n";
    return 1;
  }
}
