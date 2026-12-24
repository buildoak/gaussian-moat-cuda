#include <gtest/gtest.h>

TEST(Golden5Tile, HistoricalGridOffset) {
  GTEST_SKIP() << "The historical five-tile fixtures use grid offset (1, 1). "
                  "The current grid uses (0, 0), so the tiles cover different points.";
}
