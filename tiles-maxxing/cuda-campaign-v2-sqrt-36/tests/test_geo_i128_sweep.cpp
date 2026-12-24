#include <cstdint>
#include <iostream>
#include <vector>

#ifdef CUDA_CAMPAIGN_ENABLE_GEO_GPU_TEST_API
#include "cuda_campaign/kernels.cuh"
#endif
#include "support/k3k4_parity_support.h"

int main() {
  const auto fixture = cuda_campaign::test_support::make_geo_i128_sweep_case(1000);

  if (fixture.rows.empty()) {
    std::cerr << "empty geometry fixture\n";
    return 1;
  }

#ifdef CUDA_CAMPAIGN_ENABLE_GEO_GPU_TEST_API
  std::vector<std::uint64_t> norm_sq_values;
  norm_sq_values.reserve(fixture.rows.size());
  for (const auto& row : fixture.rows) {
    norm_sq_values.push_back(row.norm_sq);
  }

  const auto gpu = cuda_campaign::debug_run_k4_geo_i128_sweep(
      fixture.constants, norm_sq_values);
  if (gpu.size() != fixture.rows.size()) {
    std::cerr << "GPU geo sweep returned " << gpu.size()
              << " rows, expected " << fixture.rows.size() << "\n";
    return 1;
  }
  for (std::size_t i = 0; i < fixture.rows.size(); ++i) {
    const std::uint8_t expected =
        (fixture.rows[i].inner ? 0x1U : 0U) |
        (fixture.rows[i].outer ? 0x2U : 0U);
    if (gpu[i] != expected) {
      std::cerr << "GPU geo flags differ at norm_sq=" << fixture.rows[i].norm_sq
                << ": got " << static_cast<int>(gpu[i])
                << " expected " << static_cast<int>(expected)
                << "\n";
      return 1;
    }
  }
  std::cout << "CPU/GPU geometry smoke test compared " << fixture.rows.size()
            << " norms near radii 1000 and 2000.\n";
#else
  cuda_campaign::test_support::print_pending_gpu_api("test_geo_i128_sweep");
#endif

  return 0;
}
