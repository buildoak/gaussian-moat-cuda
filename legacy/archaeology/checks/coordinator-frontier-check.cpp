// Synthetic report-level regression, not Gaussian-prime or annulus evidence.
// Reuses the existing non-streaming frontier oracle and full compositor.
#include "../../../tiles-maxxing/cpp-campaign-v2/tests/test_streaming_compositor.cpp"
#include <random>

TEST(PaperComposition, ThousandSeededReportGrids) {
  std::mt19937 rng(20260921);
  for (int trial = 0; trial < 1000; ++trial) {
    SCOPED_TRACE(trial);
    const int width = 1 + rng() % 6, height = 1 + rng() % 4;
    auto grid = make_grid(std::vector<std::pair<int, int>>(width, {0, height - 1}));
    std::vector<std::vector<int>> horizontal(width + 1, std::vector<int>(height));
    std::vector<std::vector<int>> vertical(width, std::vector<int>(height + 1));
    for (auto& column : horizontal) for (auto& count : column) count = rng() % 4;
    for (auto& column : vertical) for (auto& count : column) count = rng() % 4;
    std::vector<std::vector<campaign::TileOp>> columns(width);
    for (int i = 0; i < width; ++i) {
      for (int j = 0; j < height; ++j) {
        const std::array<int, 4> sizes{vertical[i][j], vertical[i][j + 1],
                                       horizontal[i][j], horizontal[i + 1][j]};
        std::array<std::vector<std::uint8_t>, 4> faces;
        for (int f = 0; f < 4; ++f)
          for (int p = 0; p < sizes[f]; ++p) faces[f].push_back(1 + rng() % 4);
        std::vector<std::uint8_t> inner, outer;
        for (std::uint8_t label = 1; label <= 4; ++label) {
          if (rng() % 8 == 0) inner.push_back(label);
          if (rng() % 8 == 0) outer.push_back(label);
        }
        columns[i].push_back(make_tile(faces, inner, outer));
      }
    }
    campaign::StreamingCompositor streaming;
    streaming.init(grid);
    FrontierOracle full_history(grid);
    bool positive_seen = false;
    for (int i = 0; i < width; ++i) {
      streaming.ingest_column(i, columns[i]);
      full_history.ingest_column(i, columns[i]);
      EXPECT_EQ(streaming.project_frontier(), full_history.project_frontier());
      if (positive_seen) EXPECT_TRUE(streaming.has_spanning());
      positive_seen |= streaming.has_spanning();
    }
    EXPECT_EQ(streaming.finalize(), run_full(grid, columns));
  }
}
