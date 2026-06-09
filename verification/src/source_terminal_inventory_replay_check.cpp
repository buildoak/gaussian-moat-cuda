#include <algorithm>
#include <array>
#include <cctype>
#include <cstdint>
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

bool is_gaussian_prime_norm(std::uint64_t n) {
  if (n == 2) return true;
  if (is_prime_u64(n)) return (n & 3ULL) == 1ULL;
  const std::uint64_t root = floor_sqrt_u64(n);
  if (root * root != n) return false;
  return (root & 3ULL) == 3ULL && is_prime_u64(root);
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

std::uint64_t coordinate_atom_norm_sq(std::int64_t id) {
  if (id < 0) {
    throw std::runtime_error(
        "terminal inventory contains negative TileOp-port atom id");
  }
  const std::uint64_t raw = static_cast<std::uint64_t>(id);
  const std::uint64_t a = raw >> 32;
  const std::uint64_t b = raw & 0xffffffffULL;
  const unsigned __int128 norm =
      static_cast<unsigned __int128>(a) * a +
      static_cast<unsigned __int128>(b) * b;
  if (norm > std::numeric_limits<std::uint64_t>::max()) {
    throw std::runtime_error("terminal inventory atom norm overflows u64");
  }
  const std::uint64_t norm_sq = static_cast<std::uint64_t>(norm);
  if (!is_gaussian_prime_norm(norm_sq)) {
    throw std::runtime_error(
        "terminal inventory atom is not a coordinate Gaussian prime");
  }
  return norm_sq;
}

std::vector<std::int64_t> require_canonical_atom_array(
    const nlohmann::json& parent, const char* field) {
  const nlohmann::json& raw = require_array(parent, field);
  std::vector<std::int64_t> ids;
  ids.reserve(raw.size());
  for (const nlohmann::json& item : raw) {
    if (!item.is_number_integer()) {
      throw std::runtime_error(std::string(field) + " item is not integer");
    }
    const std::int64_t id = item.get<std::int64_t>();
    coordinate_atom_norm_sq(id);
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
    const std::uint64_t norm_sq = coordinate_atom_norm_sq(id);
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
  const nlohmann::json& raw_ties =
      require_array(summary, "max_norm_atom_ids");
  std::vector<std::int64_t> ties;
  ties.reserve(raw_ties.size());
  for (const nlohmann::json& item : raw_ties) {
    if (!item.is_number_integer()) {
      throw std::runtime_error("max_norm_atom_ids item is not integer");
    }
    const std::int64_t id = item.get<std::int64_t>();
    coordinate_atom_norm_sq(id);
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

void require_digest_shape(const nlohmann::json& summary) {
  if (require_string(summary, "digest_algorithm") !=
      "sha256:lb_source_inventory_v1") {
    throw std::runtime_error("unsupported inventory digest algorithm");
  }
  const std::string digest_hex = require_string(summary, "digest_hex");
  if (digest_hex.size() != 64 ||
      !std::all_of(digest_hex.begin(), digest_hex.end(), [](unsigned char ch) {
        return std::isdigit(ch) != 0 || (ch >= 'a' && ch <= 'f');
      })) {
    throw std::runtime_error("inventory digest is not lowercase sha256 hex");
  }
}

void require_summary_matches(const nlohmann::json& summary,
                             const std::vector<std::int64_t>& ids,
                             std::uint64_t max_norm_sq,
                             const std::vector<std::int64_t>& ties) {
  require_digest_shape(summary);
  if (require_u64(summary, "count") != ids.size()) {
    throw std::runtime_error("expected summary count mismatch");
  }
  if (require_string(summary, "digest_hex") != inventory_digest(ids)) {
    throw std::runtime_error("expected summary digest mismatch");
  }
  if (require_u64(summary, "max_norm_sq") != max_norm_sq) {
    throw std::runtime_error("expected summary max_norm_sq mismatch");
  }
  if (require_summary_ties(summary) != ties) {
    throw std::runtime_error("expected summary max_norm_atom_ids mismatch");
  }
}

nlohmann::json verify_replay(const nlohmann::json& evidence) {
  if (!evidence.is_object()) {
    throw std::runtime_error("replay evidence must be object");
  }
  if (require_string(evidence, "schema") !=
      "lb_source_terminal_inventory_replay_v1") {
    throw std::runtime_error(
        "schema is not lb_source_terminal_inventory_replay_v1");
  }
  if (require_string(evidence, "domain") != "coordinate_gaussian_prime_atoms") {
    throw std::runtime_error("terminal inventory replay domain mismatch");
  }
  if (!require_bool(evidence, "complete_stream_observed")) {
    throw std::runtime_error("complete_stream_observed is false");
  }
  if (!require_bool(evidence, "overflow_checked")) {
    throw std::runtime_error("overflow_checked is false");
  }
  if (!require_bool(evidence, "retired_component_finalized")) {
    throw std::runtime_error("retired_component_finalized is false");
  }
  const std::string terminal_death_root =
      require_string(evidence, "terminal_death_root");
  if (has_field(evidence, "expected_terminal_death_root") &&
      require_string(evidence, "expected_terminal_death_root") !=
          terminal_death_root) {
    throw std::runtime_error("terminal death root mismatch");
  }

  const std::vector<std::int64_t> ids =
      require_canonical_atom_array(evidence, "inventory_atom_ids");
  if (ids.empty()) {
    throw std::runtime_error("inventory_atom_ids must be nonempty");
  }
  if (has_field(evidence, "expected_atom_ids")) {
    const std::vector<std::int64_t> expected =
        require_canonical_atom_array(evidence, "expected_atom_ids");
    if (ids != expected) {
      throw std::runtime_error("inventory_atom_ids do not match expected set");
    }
  }

  std::uint64_t max_norm_sq = 0;
  const std::vector<std::int64_t> ties = max_norm_atom_ids(ids, max_norm_sq);
  if (has_field(evidence, "expected_summary")) {
    require_summary_matches(require_object(evidence, "expected_summary"), ids,
                            max_norm_sq, ties);
  }

  return {
      {"status", "SOURCE_TERMINAL_INVENTORY_REPLAY_PASS"},
      {"schema", "lb_source_terminal_inventory_replay_result_v1"},
      {"verifier", "source_terminal_inventory_replay_check"},
      {"evidence_id", require_string(evidence, "evidence_id")},
      {"domain", "coordinate_gaussian_prime_atoms"},
      {"terminal_death_root", terminal_death_root},
      {"complete_stream_observed", true},
      {"canonical_order", true},
      {"duplicate_free", true},
      {"overflow_checked", true},
      {"retired_component_finalized", true},
      {"count", ids.size()},
      {"digest_algorithm", "sha256:lb_source_inventory_v1"},
      {"digest_hex", inventory_digest(ids)},
      {"max_norm_sq", max_norm_sq},
      {"max_norm_atom_ids", ties},
  };
}

}  // namespace

int main(int argc, char** argv) {
  if (argc != 2) {
    std::cerr
        << "usage: source_terminal_inventory_replay_check <replay.json>\n";
    return 2;
  }

  try {
    std::ifstream in(argv[1]);
    if (!in) {
      throw std::runtime_error("cannot open replay evidence file");
    }
    const nlohmann::json evidence = nlohmann::json::parse(in);
    std::cout << verify_replay(evidence).dump() << "\n";
    return 0;
  } catch (const std::exception& e) {
    std::cerr << "SOURCE_TERMINAL_INVENTORY_REPLAY_REJECT: " << e.what()
              << "\n";
    return 1;
  }
}
