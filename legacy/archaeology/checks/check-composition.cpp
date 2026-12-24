// Figure fixture parity against the actual production host compositor.
// Input and expected projections are emitted by the independent JS graph oracle.
// This tests schematic report composition, not Gaussian-prime geometry or CUDA.
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <vector>
#include "campaign/streaming_compositor.h"

void require(bool condition, const char* message) {
  if (!condition) throw std::runtime_error(message);
}

int main(int argc, char** argv) {
  require(argc == 2, "usage: check-composition fixture.txt");
  std::ifstream in(argv[1]);
  require(in.good(), "cannot read fixture");
  int ncols;
  in >> ncols;
  campaign::Grid grid;
  grid.i_min = 0;
  grid.i_max = ncols - 1;
  grid.tower_offset.push_back(0);
  std::vector<std::vector<campaign::TileOp>> columns(ncols);
  std::vector<std::vector<campaign::FrontierPort>> expected(ncols);
  std::vector<bool> expected_span(ncols);
  for (int i = 0; i < ncols; ++i) {
    int count;
    in >> count;
    int jlo = 0;
    for (int t = 0; t < count; ++t) {
      int j;
      in >> j;
      if (t == 0) jlo = j;
      require(j == jlo + t, "fixture rows must be contiguous");
      campaign::TileOp op{};
      int off = 0;
      for (int f = 0; f < 4; ++f) {
        int n;
        in >> n;
        require(n >= 0 && off + n <= 192, "fixture capacity");
        op.n[f] = static_cast<std::uint8_t>(n);
        for (int p = 0; p < n; ++p) {
          int label;
          in >> label;
          require(label > 0 && label <= 128, "fixture group label");
          op.face_groups[off++] = static_cast<std::uint8_t>(label);
        }
      }
      for (int bit = 0; bit < 2; ++bit) {
        int n;
        in >> n;
        for (int k = 0; k < n; ++k) {
          int label;
          in >> label;
          campaign::bit_set(bit == 0 ? op.inner_flags : op.outer_flags, label);
        }
      }
      columns[i].push_back(op);
    }
    grid.j_low.push_back(jlo);
    grid.j_high.push_back(jlo + count - 1);
    grid.total_tiles += count;
    grid.tower_offset.push_back(grid.total_tiles);
    int spanning, size;
    in >> spanning >> size;
    expected_span[i] = spanning;
    for (int k = 0; k < size; ++k) {
      int j, ordinal, component, reach;
      in >> j >> ordinal >> component >> reach;
      expected[i].push_back({j, static_cast<std::uint8_t>(ordinal),
                            static_cast<std::uint32_t>(component),
                            static_cast<std::uint8_t>(reach)});
    }
  }
  require(!in.fail(), "truncated fixture");
  campaign::StreamingCompositor host;
  host.init(grid);
  for (int i = 0; i < ncols; ++i) {
    host.ingest_column(i, columns[i]);
    require(host.project_frontier() == expected[i], "frontier differs from BFS oracle");
    require(host.has_spanning() == expected_span[i], "positive flag differs from oracle");
    if (!expected_span[i] && i + 1 < ncols) {
      bool rejected = false;
      try { (void)host.finalize(); }
      catch (const std::runtime_error&) { rejected = true; }
      require(rejected, "premature negative accepted");
    }
    std::cout << "column " << i << ": " << expected[i].size()
              << " frontier entries, spanning=" << expected_span[i]
              << "; production parity PASS\n";
  }
  require(host.finalize() == campaign::Verdict::kSpanning, "wrong final verdict");
  require(host.project_frontier().empty(), "positive component did not retire");
  require(host.has_spanning(), "positive flag lost after retirement");
  std::cout << "PASS: all figure projections, marks, incomplete-negative rejection, "
               "and positive retirement agree with StreamingCompositor.\n";
}
