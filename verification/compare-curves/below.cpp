// In the K=36 region, how much of the outside lies this close to zero?
// Reuse the reader, row convention and digest from the six upper checks.
// This pass recovers the small set at issue. It does not check all exits.
#include <sstream>
#define CURVE_UNIT_TEST
#include "curve.cpp"

namespace {
using namespace curve;

void extract(const char *archive) {
    Claim c = read_claim(std::cin);
    require(c.k == 36 && c.p == Point{58086090,33129139}, "expected the K=36 endpoint");
    Input source(std::cin, archive, c);
    auto [lo,hi] = derive_band(source.lo4,source.hi4);
    const U cut = sq(66294379); // through the last of the three starting collars
    require(lo == 4394910168348063 && cut < hi && hi == 4471534110976674, "wrong band");
    Canonical hash(c.k,c.p,lo,hi);
    // x >= b. Once 2*b*b >= hi, no point of norm <= cut remains.
    const int stop = ceil_root((hi+1)/2);
    std::ostringstream result;
    unsigned count = 0;
    Row row;
    for (int next = 0; next < stop;) {
        Band a = source.band(next, stop);
        for (int b = a.base; b < min(a.end,stop); ++b) {
            int i = a.index[b-a.base], n = a.index[b-a.base+1] - i;
            row.build(b, n ? a.columns.data()+i : nullptr, n, lo, hi, &hash);
            for (auto gap : row.outside) {
                if (norm(gap.l,b) > cut) break;
                int end = min(first_at_least(b,cut+1)-1, gap.h);
                require(b <= gap.l && gap.l <= end && norm(end,b) <= cut &&
                        (end == gap.h || norm(end+1,b) > cut), "wrong intersection");
                require(++count <= 10000, "unexpected number of intervals");
                result << b << ' ' << gap.l << ' ' << end << '\n';
            }
        }
        next = a.end;
    }
    require(hash.finish() == "d3b3e9762d96f1a473d2fe1670e14f7b75ebdc776b2dedcf23a6bcb5c85e0f8d",
            "the region changed");
    std::cout << result.str();
    require(bool(std::cout), "output failed");
}
}

int main(int argc, char **argv) {
    try {
        curve::require(argc == 2, "expected path to archive");
        extract(argv[1]);
        return 0;
    } catch (const std::exception &e) {
        std::cerr << "Extraction failed. " << e.what() << '\n';
        return 1;
    }
}
