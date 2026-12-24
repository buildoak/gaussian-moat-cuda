cmake_minimum_required(VERSION 3.22)
project(gaussian_moat_verification CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

include(FetchContent)
FetchContent_Declare(
  nlohmann_json
  GIT_REPOSITORY https://github.com/nlohmann/json.git
  GIT_TAG        v3.11.3
)
set(JSON_BuildTests OFF CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(nlohmann_json)
find_package(Python3 COMPONENTS Interpreter)

add_library(verification_common INTERFACE)
target_include_directories(verification_common INTERFACE ${CMAKE_CURRENT_SOURCE_DIR}/include)

foreach(tool
    bz_exact_check
    boundary_semantics_test
    exact_global_uf
    source_dead_cert_check
    source_dead_gap_check
    source_prop_oracle
    tile_sample_check
    span_cert_check)
  add_executable(${tool} src/${tool}.cpp)
  target_link_libraries(${tool} PRIVATE verification_common nlohmann_json::nlohmann_json)
endforeach()

add_executable(source32_check EXCLUDE_FROM_ALL source32/check.cpp)
target_link_libraries(source32_check PRIVATE verification_common nlohmann_json::nlohmann_json)

# These executables use assert as the test oracle, including in Release builds.
# Keep this target-local: production checker optimization/flags are unchanged.
add_executable(boundary_assertion_probe src/boundary_assertion_probe.cpp)
foreach(assertion_test boundary_semantics_test boundary_assertion_probe)
  if(MSVC)
    target_compile_options(${assertion_test} PRIVATE /UNDEBUG)
  else()
    target_compile_options(${assertion_test} PRIVATE -UNDEBUG)
  endif()
endforeach()
add_dependencies(boundary_semantics_test boundary_assertion_probe)

add_executable(postflight_check postflight/src/postflight_check.cpp)
target_link_libraries(postflight_check PRIVATE verification_common nlohmann_json::nlohmann_json)

enable_testing()
add_test(NAME boundary_semantics_test COMMAND boundary_semantics_test)
add_test(NAME boundary_semantics_assertion_contract
  COMMAND ${CMAKE_COMMAND} -DPROBE=$<TARGET_FILE:boundary_assertion_probe>
          -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/assertion_contract.cmake)
add_test(NAME bz_exact_k36_lower_span
  COMMAND bz_exact_check --k-sq 36 --r-inner 73339843 --r-outer 73372611)
add_test(NAME bz_exact_k36_lower_moat
  COMMAND bz_exact_check --k-sq 36 --r-inner 73359375 --r-outer 73392143)
add_test(NAME exact_global_uf_tiny
  COMMAND exact_global_uf --k-sq 36 --r-inner 100 --r-outer 500 --expect SPANNING)
add_test(NAME no_campaign_includes
  COMMAND ${CMAKE_COMMAND} -DROOT=${CMAKE_CURRENT_SOURCE_DIR}
          -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/no_campaign_includes.cmake)

foreach(source_prop_case
    composed-ten-vs-big-equivalence
    composed-twenty-vs-big-equivalence
    composed-vs-big-equivalence
    false-weld
    k32-carry-width-minimum
    non-source-partition-merge
    one-band-identity
    source-only-carry-loss
    terminal-death-inventory)
  add_test(NAME source_prop_fixture_${source_prop_case}
    COMMAND source_prop_oracle
      ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/${source_prop_case}.json)
endforeach()
# Several checkers also return 1 for unreadable files or invalid JSON.
function(expect_rejection name checker reason)
  add_test(NAME ${name}
    COMMAND ${CMAKE_COMMAND} -DCHECKER=$<TARGET_FILE:${checker}>
      "-DARGS=${ARGN}" "-DREASON=${reason}"
      -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/expect_rejection.cmake)
endfunction()

function(expect_prop_rejection fixture reason)
  expect_rejection(source_prop_fixture_${fixture} source_prop_oracle
    "${reason}" ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/${fixture}.json)
endfunction()
expect_prop_rejection(bad-composed-band-count-too-small "composed_band_count_guard requires 5 to 20")
expect_prop_rejection(overflow-reject "overflow counter is nonzero for source claim")
expect_prop_rejection(bad-k32-carry-width-too-small "carry_width must be at least ceil_sqrt(k_sq)")

add_test(NAME source_dead_cert_fixture_valid
  COMMAND source_dead_cert_check
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/dead-cert-valid.json)
add_test(NAME source_dead_cert_fixture_first_quadrant_valid
  COMMAND source_dead_cert_check
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/dead-cert-first-quadrant-valid.json)
add_test(NAME source_dead_cert_fixture_summary_nonclaim_valid
  COMMAND source_dead_cert_check
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/dead-cert-summary-nonclaim-valid.json)
add_test(NAME source_dead_cert_fixture_claim_accumulator_valid
  COMMAND source_dead_cert_check
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/dead-cert-claim-accumulator-valid.json)
add_test(NAME source_dead_gap_fixture_valid
  COMMAND source_dead_gap_check
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/dead-gap-valid.json)
set_tests_properties(source_dead_gap_fixture_valid PROPERTIES
  PASS_REGULAR_EXPRESSION
    "\"status\":\"SOURCE_DEAD_GAP_NON_CLAIM_PASS\".*\"bridge_safety\":\"accepted_non_claim\".*\"coordinate_path_obligation\":\"blocked_coordinate_gaussian_prime_path\".*\"bz_schedule_obligation\":\"blocked_schedule_only_non_claim\".*\"terminal_inventory_obligation\":\"blocked_claim_grade_terminal_inventory\".*\"claim_grade\":false")
add_test(NAME source_dead_gap_fixture_target_not_reached_valid
  COMMAND source_dead_gap_check
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/dead-gap-target-not-reached-valid.json)
set_tests_properties(source_dead_gap_fixture_target_not_reached_valid PROPERTIES
  PASS_REGULAR_EXPRESSION
    "\"status\":\"SOURCE_DEAD_GAP_NON_CLAIM_PASS\".*\"bridge_safety\":\"accepted_non_claim\".*\"coordinate_path_obligation\":\"blocked_target_not_reached\".*\"bz_schedule_obligation\":\"blocked_schedule_only_non_claim\".*\"terminal_inventory_obligation\":\"blocked_claim_grade_terminal_inventory\".*\"claim_grade\":false")
add_test(NAME source_dead_gap_fixture_chunked_valid
  COMMAND source_dead_gap_check
    ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/dead-gap-chunked-valid.json)
set_tests_properties(source_dead_gap_fixture_chunked_valid PROPERTIES
  PASS_REGULAR_EXPRESSION
    "\"status\":\"SOURCE_DEAD_GAP_NON_CLAIM_PASS\".*\"bridge_safety\":\"accepted_non_claim\".*\"coordinate_path_obligation\":\"blocked_coordinate_gaussian_prime_path\".*\"bz_schedule_obligation\":\"blocked_schedule_only_non_claim\".*\"terminal_inventory_obligation\":\"blocked_claim_grade_terminal_inventory\".*\"claim_grade\":false")

function(expect_cert_rejection fixture reason)
  expect_rejection(source_dead_cert_fixture_${fixture}_reject source_dead_cert_check
    "${reason}" ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/${fixture}.json)
endfunction()
expect_cert_rejection(dead-cert-bad-accumulator-claim "terminal inventory accumulator claim-grade flag mismatch")
expect_cert_rejection(dead-cert-bad-artifact-hash "metadata.artifact_hash must be sha256")
expect_cert_rejection(dead-cert-bad-claim-accumulator-completeness "claim-grade accumulator complete_stream_observed is false")
expect_cert_rejection(dead-cert-bad-claim-accumulator-flag "terminal inventory accumulator claim-grade flag mismatch")
expect_cert_rejection(dead-cert-bad-claim-accumulator-mode "unsupported terminal inventory accumulator mode")
expect_cert_rejection(dead-cert-bad-digest "inventory digest mismatch")
expect_cert_rejection(dead-cert-bad-endpoint-atom-id "endpoint_atom_id does not match endpoint")
expect_cert_rejection(dead-cert-bad-endpoint-inventory "terminal_source_inventory omits source_path endpoint atom")
expect_cert_rejection(dead-cert-bad-inventory-extrema "inventory max_norm_sq mismatch")
expect_cert_rejection(dead-cert-bad-inventory-radius "terminal_source_inventory max_norm_sq exceeds terminal radius")
expect_cert_rejection(dead-cert-bad-k26-bz-digest "SOURCE_ORIGIN_K26 cert requires repaired K26 BZ schedule digest")
expect_cert_rejection(dead-cert-bad-k26-bz-status "SOURCE_ORIGIN_K26 cert requires repaired K26 BZ status")
expect_cert_rejection(dead-cert-bad-k26-endpoint "SOURCE_ORIGIN_K26 cert endpoint is not the canonical K26 target")
expect_cert_rejection(dead-cert-bad-k26-origin-path "ORIGIN_SOURCE path does not start at Omega-neighbor")
expect_cert_rejection(dead-cert-bad-k26-source-mode "SOURCE_ORIGIN_K26 cert requires ORIGIN_SOURCE metadata")
expect_cert_rejection(dead-cert-bad-listed-nonclaim-status "listed terminal inventory cert must not carry non-claim markers")
expect_cert_rejection(dead-cert-bad-negative-guard "negative_guard_pass is false")
expect_cert_rejection(dead-cert-bad-path-inventory "terminal_source_inventory omits source_path atom")
expect_cert_rejection(dead-cert-bad-path-provenance "source_path_provenance is not coordinate_gaussian_prime_path")
expect_cert_rejection(dead-cert-bad-pending-metadata "metadata.commit_id is still pending")
expect_cert_rejection(dead-cert-bad-source-path "source_path point is not Gaussian prime")
expect_cert_rejection(dead-cert-bad-source-path-radius "source_path point exceeds terminal radius")
expect_cert_rejection(dead-cert-bad-summary-extrema "max_norm_atom_ids norm mismatch")
expect_cert_rejection(dead-cert-bad-summary-mode-claim "requires SUMMARY_ONLY_NON_CLAIM proof_status")
expect_cert_rejection(dead-cert-bad-summary-path-max "inventory summary max_norm_sq is below source_path")
expect_cert_rejection(dead-cert-bad-summary-path-tie "inventory summary max_norm_atom_ids omits max source_path atom")
expect_cert_rejection(dead-cert-bad-summary-source-step "source_path step exceeds k_sq")
expect_cert_rejection(dead-cert-bad-terminal-guard "endpoint lies inside conservative terminal guard shell")

function(expect_gap_rejection fixture reason)
  expect_rejection(source_dead_gap_fixture_${fixture}_reject source_dead_gap_check
    "${reason}" ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/source_prop/${fixture}.json)
endfunction()
expect_gap_rejection(dead-gap-bad-bridge-candidate-total "bridge safety source candidate total does not add up")
expect_gap_rejection(dead-gap-bad-bridge-counts "bridge safety source candidate counts do not add up")
expect_gap_rejection(dead-gap-bad-bridge-source-artifact "chunked gap artifact must bind bridge_source_artifact")
expect_gap_rejection(dead-gap-bad-bridge-source-without-ledger "bridge_source_artifact requires chunk_ledger_artifact")
expect_gap_rejection(dead-gap-bad-bridge-unsafe "unsafe source unbridged candidates")
expect_gap_rejection(dead-gap-bad-bz-digest "BZ schedule digest does not match K26 repaired schedule")
expect_gap_rejection(dead-gap-bad-bz-evidence "BZ evidence must not be accepted for claim")
expect_gap_rejection(dead-gap-bad-bz-obligation-digest "BZ schedule obligation digest binding mismatch")
expect_gap_rejection(dead-gap-bad-claim-status "gap artifact must remain DIAGNOSTIC_NON_CLAIM")
expect_gap_rejection(dead-gap-bad-endpoint-atom "target atom path does not end at K26 endpoint atom")
expect_gap_rejection(dead-gap-bad-endpoint-port-tile "target atom path does not enter endpoint through the K26 endpoint tile")
expect_gap_rejection(dead-gap-bad-inventory-accumulator-claim "terminal inventory accumulator must be non-claim")
expect_gap_rejection(dead-gap-bad-inventory-obligation-claim "terminal inventory obligation must not accept summary-only inventory")
expect_gap_rejection(dead-gap-bad-inventory-obligation-digest "terminal inventory obligation digest binding mismatch")
expect_gap_rejection(dead-gap-bad-inventory-tie "max_norm_atom_ids omits K26 endpoint atom")
expect_gap_rejection(dead-gap-bad-missing-list-omits-bz "missing gap list omits")
expect_gap_rejection(dead-gap-bad-missing-list-omits-terminal-inventory "missing gap list omits")
expect_gap_rejection(dead-gap-bad-origin-prefix-target "origin-prefix witness target does not match first path atom")
expect_gap_rejection(dead-gap-bad-path-obligation-claim "coordinate path obligation must not accept mixed atom chain as claim-grade")
expect_gap_rejection(dead-gap-bad-path-obligation-count "coordinate path obligation coordinate count mismatch")
expect_gap_rejection(dead-gap-bad-port-atom "target atom path contains invalid TileOp port atom id")
expect_gap_rejection(dead-gap-bad-port-expansion-count "per-port expansion does not cover every coordinate-port edge")
expect_gap_rejection(dead-gap-bad-prefix-witness-hash "artifact hash is not sha256 hex for prefix_witness_artifact")
expect_gap_rejection(dead-gap-bad-prefix-witness-path-seed "origin-prefix witness path has invalid seed")
expect_gap_rejection(dead-gap-bad-target-bridge-count "endpoint bridge port/edge count mismatch")

if(Python3_Interpreter_FOUND)
  add_test(NAME annulus_numbers_py
    COMMAND ${Python3_EXECUTABLE} -B ${CMAKE_CURRENT_SOURCE_DIR}/test_annulus_numbers.py
            $<TARGET_FILE:exact_global_uf> $<TARGET_FILE:bz_exact_check>
            $<TARGET_FILE:span_cert_check> $<TARGET_FILE:postflight_check>)
  add_test(NAME tile_numbers_py
    COMMAND ${Python3_EXECUTABLE} -B ${CMAKE_CURRENT_SOURCE_DIR}/test_tile_numbers.py
            $<TARGET_FILE:tile_sample_check>)
  add_test(NAME tile_sample_overlap
    COMMAND ${Python3_EXECUTABLE} -B ${CMAKE_CURRENT_SOURCE_DIR}/test_coverage.py
      $<TARGET_FILE:tile_sample_check>)
  add_test(NAME source_prop_schema_contract_py
    COMMAND ${Python3_EXECUTABLE}
            ${CMAKE_CURRENT_SOURCE_DIR}/test_source_prop_schema_contract.py)
  add_test(NAME stats_normalize_sweep_rows_py
    COMMAND ${Python3_EXECUTABLE}
            ${CMAKE_CURRENT_SOURCE_DIR}/stats/test_normalize_sweep_rows.py)
  add_test(NAME stats_unittest_py
    COMMAND ${Python3_EXECUTABLE} -m unittest discover
            -s ${CMAKE_CURRENT_SOURCE_DIR}/stats -p test*.py)
  add_test(NAME postflight_check_contract_py
    COMMAND ${Python3_EXECUTABLE}
            ${CMAKE_CURRENT_SOURCE_DIR}/postflight/test_postflight_check_contract.py
            --postflight-check $<TARGET_FILE:postflight_check>
            --fixtures-dir ${CMAKE_CURRENT_SOURCE_DIR}/postflight/fixtures)
endif()

add_test(NAME span_cert_fixture_valid
  COMMAND span_cert_check ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/span_cert/minimal-valid.json)
function(expect_span_rejection fixture reason)
  expect_rejection(span_cert_fixture_${fixture}_reject span_cert_check
    "${reason}" ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/span_cert/${fixture}.json)
endfunction()
expect_span_rejection(bad-claim-id "field claim_id must be nonempty, whitespace-free")
expect_span_rejection(bad-metadata "schema_version must be 1")
expect_span_rejection(bad-order "point outside full-octant ordering at index 1")
expect_span_rejection(bad-point "point is not a Gaussian prime at index 1")
expect_span_rejection(bad-radii "r_outer must be greater than r_inner")
expect_span_rejection(bad-region "region must be full-octant")

add_test(NAME tile_sample_fixture_valid
  COMMAND tile_sample_check
    --manifest ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/tile_samples/valid-manifest.json
    --samples ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/tile_samples/valid.tiles.jsonl)
add_test(NAME tile_sample_fixture_exhausted_quota_valid
  COMMAND tile_sample_check
    --manifest ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/tile_samples/exhausted-quota-manifest.json
    --samples ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/tile_samples/valid.tiles.jsonl)
function(expect_tile_rejection name manifest samples reason)
  expect_rejection(tile_sample_fixture_${name}_reject tile_sample_check "${reason}"
    --manifest ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/tile_samples/${manifest}-manifest.json
    --samples ${CMAKE_CURRENT_SOURCE_DIR}/fixtures/tile_samples/${samples}.tiles.jsonl)
endfunction()
expect_tile_rejection(bad-class valid bad-class "unsupported sample_class")
expect_tile_rejection(bad-tileop valid bad-tileop "overflowed tile report")
expect_tile_rejection(duplicate valid duplicate "duplicate sample tile")
expect_tile_rejection(out-of-grid valid out-of-grid "outside the active full-octant grid")
expect_tile_rejection(under_quota under-quota valid "sample class geo_O below quota")

foreach(postflight_case
    run-contract-pass:RUN_CONTRACT_PASS
    analytical-telemetry-pass:RUN_CONTRACT_PASS
    tile-sample-audit-pass:TILE_SAMPLE_AUDIT_PASS
    span-proof-pass:SPAN_PROOF_PASS
    moat-claim-proof-missing:CLAIM_PROOF_MISSING)
  string(REPLACE ":" ";" postflight_parts "${postflight_case}")
  list(GET postflight_parts 0 postflight_name)
  list(GET postflight_parts 1 postflight_status)
  add_test(NAME postflight_fixture_${postflight_name}
    COMMAND postflight_check
      ${CMAKE_CURRENT_SOURCE_DIR}/postflight/fixtures/${postflight_name}.json)
  set_tests_properties(postflight_fixture_${postflight_name}
    PROPERTIES PASS_REGULAR_EXPRESSION "\"status\":\"${postflight_status}\"|\"status\": \"${postflight_status}\"")
endforeach()
expect_rejection(postflight_fixture_reject_overflow postflight_check
  "nonzero overflow counter: overflow_counters.tileop"
  ${CMAKE_CURRENT_SOURCE_DIR}/postflight/fixtures/reject-overflow.json)
expect_rejection(postflight_fixture_reject_analytical_telemetry postflight_check
  "profile.stats_v2.geo_i_tiles must be a nonnegative integer"
  ${CMAKE_CURRENT_SOURCE_DIR}/postflight/fixtures/reject-analytical-telemetry.json)
