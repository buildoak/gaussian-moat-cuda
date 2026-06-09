#pragma once

#include <cstdint>
#include <iosfwd>
#include <optional>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace lb_source {

using AtomId = std::int64_t;

struct CarryAtom {
  AtomId id = 0;
  std::uint64_t norm_sq = 0;

  friend bool operator==(const CarryAtom&, const CarryAtom&) = default;
};

struct SeparatorState {
  std::vector<CarryAtom> carry_atoms;
  std::vector<std::vector<AtomId>> component_partition;
  std::vector<bool> source_bit_per_component;
  std::vector<std::vector<AtomId>> component_inventory;

  friend bool operator==(const SeparatorState&,
                         const SeparatorState&) = default;
};

struct LiveSeparator {
  std::vector<CarryAtom> carry_atoms;
  std::vector<std::vector<AtomId>> component_partition;
  std::vector<bool> source_bit_per_component;

  friend bool operator==(const LiveSeparator&, const LiveSeparator&) = default;
};

struct BandAtom {
  AtomId id = 0;
  std::uint64_t norm_sq = 0;
  bool certified_source = false;
  bool allow_outer_overshoot_carry = false;
};

struct BandInput {
  std::uint64_t k_sq = 0;
  std::uint64_t outer_radius = 0;
  std::vector<BandAtom> atoms;
  std::vector<std::pair<AtomId, AtomId>> edges;
  bool force_overflow = false;
};

struct SourceSeed {
  std::string source_mode;
  std::string source_id;
  AtomId atom_id = 0;
};

struct SourceSeedApplyResult {
  std::size_t applied = 0;
  std::string diagnostic;

  bool accepted() const noexcept { return diagnostic.empty(); }
};

struct ProcessOptions {
  std::size_t max_atoms = 65535;
  std::size_t max_carry_atoms = 65535;
  std::size_t max_components = 65535;
  std::size_t max_inventory_atoms = 65535;
};

enum class RejectReason {
  kNone,
  kOverflow,
  kMalformed,
};

struct ProcessResult {
  RejectReason reject = RejectReason::kNone;
  std::string diagnostic;
  std::uint64_t carry_width = 0;
  SeparatorState outgoing;
  bool terminal_source_dead = false;
  std::vector<AtomId> terminal_source_inventory;

  bool accepted() const noexcept { return reject == RejectReason::kNone; }
};

struct LiveProcessResult {
  RejectReason reject = RejectReason::kNone;
  std::string diagnostic;
  std::uint64_t carry_width = 0;
  LiveSeparator outgoing;
  bool terminal_source_dead = false;

  bool accepted() const noexcept { return reject == RejectReason::kNone; }
};

struct LiveHandoffV1 {
  std::uint64_t k_sq = 0;
  std::uint64_t cut_radius = 0;
  std::uint64_t carry_width = 0;
  std::uint64_t band_index = 0;
  std::string source_mode;
  std::string source_id;
  std::string geometry_id;
  std::string oracle_id;
  std::string build_id;
  std::string support_envelope_id;
  std::string boundary_ownership_policy;
  std::string port_overhang_policy;
  std::string schedule_digest_algorithm;
  std::string schedule_digest_hex;
  std::string overflow_summary;
  LiveSeparator separator;

  friend bool operator==(const LiveHandoffV1&,
                         const LiveHandoffV1&) = default;
};

struct LiveHandoffExpectedContext {
  std::optional<std::uint64_t> k_sq;
  std::optional<std::uint64_t> cut_radius;
  std::optional<std::uint64_t> carry_width;
  std::optional<std::uint64_t> band_index;
  std::optional<std::string> source_mode;
  std::optional<std::string> source_id;
  std::optional<std::string> geometry_id;
  std::optional<std::string> oracle_id;
  std::optional<std::string> build_id;
  std::optional<std::string> support_envelope_id;
  std::optional<std::string> boundary_ownership_policy;
  std::optional<std::string> port_overhang_policy;
  std::optional<std::string> schedule_digest_algorithm;
  std::optional<std::string> schedule_digest_hex;
  std::optional<std::string> overflow_summary;
};

struct LiveHandoffReadResult {
  LiveHandoffV1 handoff;
  std::string diagnostic;

  bool accepted() const noexcept { return diagnostic.empty(); }
};

struct BridgeSafetyCounters {
  std::uint64_t coordinate_carry_atoms_checked = 0;
  std::uint64_t coordinate_carry_atoms_bridged = 0;
  std::uint64_t coordinate_carry_atoms_unbridged = 0;
  std::uint64_t coordinate_carry_atoms_without_next_band_candidates = 0;
  std::uint64_t coordinate_carry_atoms_dead_end_candidates = 0;
  std::uint64_t coordinate_carry_atoms_unsafe_candidates = 0;
  std::uint64_t bridge_rejected_candidate_atoms = 0;

  friend bool operator==(const BridgeSafetyCounters&,
                         const BridgeSafetyCounters&) = default;
};

struct LastBandComponentSummaryV1 {
  std::vector<AtomId> boundary_atoms;
  bool touches_outer_coordinate_carry = false;
  bool touches_port_overhang = false;
  std::uint64_t max_coordinate_norm_sq = 0;
  std::vector<AtomId> max_coordinate_atom_ids;
  std::uint64_t max_support_norm_sq = 0;
  std::vector<AtomId> max_support_atom_ids;
  BridgeSafetyCounters bridge_safety;

  friend bool operator==(const LastBandComponentSummaryV1&,
                         const LastBandComponentSummaryV1&) = default;
};

struct LastBandReachabilitySummaryV1 {
  std::uint64_t k_sq = 0;
  std::uint64_t r_start = 0;
  std::uint64_t r_outer = 0;
  std::uint64_t carry_width = 0;
  std::string source_mode;
  std::string source_id;
  std::string geometry_id;
  std::string build_id;
  std::string schedule_digest_algorithm;
  std::string schedule_digest_hex;
  std::string overflow_summary;
  std::string bridge_policy;
  bool transfer_summary_present = false;
  std::vector<LastBandComponentSummaryV1> components;

  friend bool operator==(const LastBandReachabilitySummaryV1&,
                         const LastBandReachabilitySummaryV1&) = default;
};

struct LastBandSummaryApplyResult {
  RejectReason reject = RejectReason::kNone;
  std::string diagnostic;
  bool has_incoming_source = false;
  bool has_source_continuation = false;
  bool terminal_source_dead = false;
  std::uint64_t max_source_coordinate_norm_sq = 0;
  std::vector<AtomId> max_source_coordinate_atom_ids;
  std::uint64_t max_source_support_norm_sq = 0;
  std::vector<AtomId> max_source_support_atom_ids;
  BridgeSafetyCounters source_bridge_safety;

  bool accepted() const noexcept { return reject == RejectReason::kNone; }
};

struct CarryManifest {
  std::uint64_t k_sq = 0;
  std::uint64_t outer_radius = 0;
  std::uint64_t carry_width = 0;
  SeparatorState separator;

  friend bool operator==(const CarryManifest&, const CarryManifest&) = default;
};

struct CarryManifestReadResult {
  CarryManifest manifest;
  std::string diagnostic;

  bool accepted() const noexcept { return diagnostic.empty(); }
};

struct SourceDraftMetadata {
  std::string source_mode;
  std::string source_id;
  std::string geometry_id;
  std::string commit_id;
  std::string build_id;
  std::string bz_status;
  std::string artifact_hash;

  friend bool operator==(const SourceDraftMetadata&,
                         const SourceDraftMetadata&) = default;
};

struct InventorySummary {
  std::uint64_t count = 0;
  std::string digest_algorithm;
  std::string digest_hex;
  std::uint64_t max_norm_sq = 0;
  std::vector<AtomId> max_norm_atom_ids;

  friend bool operator==(const InventorySummary&,
                         const InventorySummary&) = default;
};

struct SourcePathPoint {
  std::int64_t a = 0;
  std::int64_t b = 0;
  std::uint64_t norm_sq = 0;

  friend bool operator==(const SourcePathPoint&,
                         const SourcePathPoint&) = default;
};

struct CoordinateAtom {
  std::int64_t a = 0;
  std::int64_t b = 0;
  std::uint64_t norm_sq = 0;

  friend bool operator==(const CoordinateAtom&,
                         const CoordinateAtom&) = default;
};

struct PortAtom {
  std::int32_t tile_i = 0;
  std::int32_t tile_j = 0;
  std::uint8_t face = 0;
  std::uint8_t ordinal = 0;

  friend bool operator==(const PortAtom&, const PortAtom&) = default;
};

struct SourceProfileDraft {
  std::string profile_id;
  SourceDraftMetadata metadata;
  CarryManifest carry_manifest;
  RejectReason reject = RejectReason::kNone;
  std::string diagnostic;
  bool terminal_source_dead = false;
  std::vector<AtomId> terminal_source_inventory;
};

struct SourceCertificateDraft {
  std::string certificate_id;
  std::string profile_id;
  SourceDraftMetadata metadata;
  std::uint64_t k_sq = 0;
  std::uint64_t terminal_radius = 0;
  bool negative_guard_pass = false;
  SourcePathPoint endpoint;
  AtomId endpoint_atom_id = 0;
  std::vector<SourcePathPoint> source_path;
  std::vector<AtomId> terminal_source_inventory;
};

std::uint64_t ceil_sqrt(std::uint64_t n);

std::optional<AtomId> coordinate_atom_id(std::int64_t a, std::int64_t b);

std::optional<CoordinateAtom> decode_coordinate_atom_id(AtomId id);

std::optional<AtomId> port_atom_id(std::int64_t tile_i,
                                   std::int64_t tile_j,
                                   std::uint64_t face,
                                   std::uint64_t ordinal);

std::optional<PortAtom> decode_port_atom_id(AtomId id);

SeparatorState canonicalize_separator(const SeparatorState& state);

LiveSeparator live_separator_from_separator(const SeparatorState& state);

SeparatorState separator_from_live_separator(const LiveSeparator& state);

LiveSeparator canonicalize_live_separator(const LiveSeparator& state);

std::string validate_live_separator(const LiveSeparator& state);

LiveHandoffV1 canonicalize_live_handoff(const LiveHandoffV1& handoff);

std::string validate_live_handoff(
    const LiveHandoffV1& handoff,
    const LiveHandoffExpectedContext& expected = {});

SourceSeedApplyResult apply_source_seeds(BandInput& band,
                                         const std::vector<SourceSeed>& seeds);

CarryManifest make_carry_manifest(std::uint64_t k_sq,
                                  std::uint64_t outer_radius,
                                  const ProcessResult& result);

std::ostream& write_carry_manifest(std::ostream& out,
                                   const CarryManifest& manifest);

CarryManifestReadResult read_carry_manifest(std::istream& in);

std::string carry_manifest_to_string(const CarryManifest& manifest);

CarryManifestReadResult carry_manifest_from_string(std::string_view text);

std::ostream& write_live_handoff(std::ostream& out,
                                 const LiveHandoffV1& handoff);

LiveHandoffReadResult read_live_handoff(std::istream& in);

LiveHandoffReadResult read_live_handoff(
    std::istream& in, const LiveHandoffExpectedContext& expected);

std::string live_handoff_to_string(const LiveHandoffV1& handoff);

LiveHandoffReadResult live_handoff_from_string(std::string_view text);

LiveHandoffReadResult live_handoff_from_string(
    std::string_view text, const LiveHandoffExpectedContext& expected);

LastBandSummaryApplyResult apply_last_band_summary(
    const LiveHandoffV1& incoming,
    const LastBandReachabilitySummaryV1& summary);

std::string source_profile_draft_json(const SourceProfileDraft& profile);

std::string source_certificate_draft_json(
    const SourceCertificateDraft& certificate);

InventorySummary summarize_inventory(const std::vector<AtomId>& atom_ids);

ProcessResult process_band(const BandInput& band,
                           const std::optional<SeparatorState>& incoming,
                           const ProcessOptions& options = {});

LiveProcessResult process_band_live(
    const BandInput& band,
    const std::optional<LiveSeparator>& incoming,
    const ProcessOptions& options = {});

ProcessResult process_bands(const std::vector<BandInput>& bands,
                            const std::optional<SeparatorState>& incoming = {},
                            const ProcessOptions& options = {});

std::string reject_reason_name(RejectReason reason);

}  // namespace lb_source
