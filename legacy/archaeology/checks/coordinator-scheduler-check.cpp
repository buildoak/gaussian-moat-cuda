// CPU-only checks of real application helpers, with synthetic GPU reports.
// This does not execute CUDA or establish prime/geometry correctness.
#define main unused_cuda_application_main
#include "../../../tiles-maxxing/cuda-campaign-v2-sqrt-36/apps/campaign_main_cuda.cpp"
#undef main

#include <atomic>

namespace fixture {
std::vector<campaign::TileOp> reports;
std::atomic<std::size_t> produced{0};
void require(bool condition, const char* message) {
  if (!condition) throw std::runtime_error(message);
}
campaign::Grid grid(int columns) {
  campaign::Grid g;
  g.i_min = 0; g.i_max = columns - 1;
  g.j_low.assign(columns, 0); g.j_high.assign(columns, 0);
  for (int i = 0; i <= columns; ++i) g.tower_offset.push_back(i);
  g.total_tiles = columns;
  return g;
}
campaign::TileOp report(bool inner, bool outer, bool overflow = false) {
  campaign::TileOp op{};
  // Exposed bottom-face contact creates one host group; no horizontal edges.
  op.n[0] = 1; op.face_groups[0] = 1;
  if (inner) campaign::bit_set(op.inner_flags, 1);
  if (outer) campaign::bit_set(op.outer_flags, 1);
  if (overflow) op.tile_flags |= campaign::OVERFLOW_BIT;
  return op;
}
}

namespace cuda_campaign {
class TileBatchDispatcher::Impl {};
TileBatchDispatcher::TileBatchDispatcher(const campaign::CampaignConstants&,
                                       const DispatchConfig&)
    : impl_(std::make_unique<Impl>()) {}
TileBatchDispatcher::~TileBatchDispatcher() = default;
void TileBatchDispatcher::dispatch(const campaign::TileCoord* coords,
                                  std::size_t count,
                                  campaign::TileOp* output,
                                  DispatchStats* stats) {
  if (stats) { *stats = {}; stats->tiles = count; }
  for (std::size_t i = 0; i < count; ++i) {
    output[i] = fixture::reports.at(static_cast<std::size_t>(coords[i].i));
    ++fixture::produced;
  }
}
}

int main() {
  using fixture::require;
  try {
    campaign::CampaignConstants constants{};
    cuda_campaign::TileBatchDispatcher dispatcher(constants);
    auto run_serial = [&](bool early, bool overflow) {
      auto g = fixture::grid(3);
      fixture::reports = {fixture::report(true, true), fixture::report(false, false),
                          fixture::report(false, false, overflow)};
      fixture::produced = 0;
      ColumnBatch batch;
      for (int i = 0; i < 3; ++i) append_column_to_batch(batch, g, i, 1);
      campaign::StreamingCompositor compositor; compositor.init(g);
      Timings timings; RunStats stats;
      bool stopped = flush_batch(batch, dispatcher, compositor, nullptr, timings,
                                 stats, campaign::k_sq_value, 100, 1000, nullptr, early);
      require(stopped == early, "early-exit control differs");
      require(stats.produced_tiles == 3 && fixture::produced == 3,
              "whole batch must be produced before composition");
      require(stats.ingested_tiles == (early ? 1U : 3U), "wrong consumed prefix");
      require(stats.emitted_overflow_tileops == (overflow ? 1U : 0U),
              "unconsumed suffix overflow must still be counted");
      require(compositor.has_spanning(), "positive latch missing");
      require(batch.tiles.empty(), "flushed batch not cleared");
    };
    run_serial(true, false);
    run_serial(false, false);
    run_serial(true, true);

    // A pending next batch is waited for and discarded after an earlier positive.
    {
      auto g = fixture::grid(2);
      fixture::reports = {fixture::report(true, true), fixture::report(false, false)};
      fixture::produced = 0;
      ColumnBatch first, second;
      append_column_to_batch(first, g, 0, 1);
      append_column_to_batch(second, g, 1, 1);
      std::optional<std::future<BatchDispatchResult>> pending;
      campaign::StreamingCompositor compositor; compositor.init(g);
      Timings timings; RunStats stats;
      require(!submit_batch_and_ingest_ready(first, pending, dispatcher, compositor,
              timings, stats, 100, 1000, nullptr, true), "initial launch ingested");
      require(submit_batch_and_ingest_ready(second, pending, dispatcher, compositor,
              timings, stats, 100, 1000, nullptr, true), "early positive not observed");
      require(!pending.has_value() && fixture::produced == 2,
              "speculative dispatch was not awaited");
      require(stats.produced_tiles == 1 && stats.ingested_tiles == 1,
              "discarded speculative result unexpectedly counted");
    }
    // Empty columns are ingested without a GPU dispatch and break continuity.
    {
      auto g = fixture::grid(1); g.j_high[0] = -1; g.tower_offset[1] = 0;
      g.total_tiles = 0;
      campaign::StreamingCompositor compositor; compositor.init(g);
      Timings timings; RunStats stats;
      require(!ingest_empty_column(0, compositor, nullptr, timings, stats, true),
              "empty column invented a crossing");
      require(stats.ingested_columns == 1 && stats.ingested_tiles == 0,
              "empty-column counts differ");
      require(compositor.finalize() == campaign::Verdict::kMoat,
              "completed empty report grid not negative");
    }
    // Appending a column preserves every row, even beyond a batching target.
    {
      auto g = fixture::grid(1); g.j_low[0] = 4; g.j_high[0] = 10;
      ColumnBatch batch; append_column_to_batch(batch, g, 0, 7);
      require(batch.tiles.size() == 7 && batch.columns.size() == 1,
              "column unexpectedly split");
      for (int row = 0; row < 7; ++row)
        require(batch.tiles[row].j == row + 4, "rows not in increasing order");
    }
    std::cout << "PASS: six real application-helper cases; CPU synthetic dispatcher only.\n";
    return 0;
  } catch (const std::exception& e) {
    std::cerr << e.what() << '\n'; return 1;
  }
}
