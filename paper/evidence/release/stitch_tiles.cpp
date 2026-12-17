// Regenerate the 157 tiles in the worked K=36 example using only the
// independent checker. Print their reports and a fresh coordinate path.
// The Python driver checks the stitch edges and compares every point.
#include "../../../verification/include/independent_moat.hpp"
#include <iostream>

using namespace moat_verify;

// Validate the second walk only after the first has been reconstructed.
// Mark each site by membership in the enumerated union of Gaussian primes.
int compare_direct(const RowConfig& row, const std::unordered_map<std::uint64_t, int>& index) {
    Point last{};
    for (int n = 0; n < 9093; ++n) {
        Point p;
        if (!(std::cin >> p.a >> p.b) || p.a < 0 || p.b < p.a || p.b > std::int64_t(row.r_outer)
            || !in_annulus(p, row) || !gaussian_prime_point(p)) return 1;
        if (n == 0 && !geo_inner(norm_sq(p), row)) return 1;
        if (n > 0 && !within_k(p, last, row.k_sq)) return 1;
        std::cout << (index.count(point_key(p)) ? '1' : '0');
        last = p;
    }
    std::cout << '\n';
    std::cin >> std::ws;
    return std::cin.eof() && geo_outer(norm_sq(last), row) ? 0 : 1;
}

// A multi-source BFS in the union of the clipped tile halos. The tie
// order is tile appearance, then (a,b), then lexicographic jump.
bool print_path(const RowConfig& row, const std::vector<Point>& points,
                const std::unordered_map<std::uint64_t, int>& index) {
    std::vector<int> queue, parent(points.size(), -1);
    int outer = 0;
    for (int id = 0; id < static_cast<int>(points.size()); ++id) {
        const auto norm = norm_sq(points[id]);
        if (geo_inner(norm, row)) {
            parent[id] = id;
            queue.push_back(id);
        }
        if (geo_outer(norm, row)) ++outer;
    }
    const auto inner = queue.size();
    const auto jumps = offset_palette(row.k_sq);
    for (std::size_t head = 0; head < queue.size(); ++head) {
        const int u = queue[head];
        const Point p = points[u];
        if (geo_outer(norm_sq(p), row)) {
            std::vector<int> path;
            for (int i = u;; i = parent[i]) {
                path.push_back(i);
                if (parent[i] == i) break;
            }
            std::cout << points.size() << ' ' << inner << ' ' << outer << ' ' << path.size() << '\n';
            for (auto it = path.rbegin(); it != path.rend(); ++it)
                std::cout << points[*it].a << ' ' << points[*it].b << '\n';
            return true;
        }
        for (const Point d : jumps) {
            auto hit = index.find(point_key({p.a + d.a, p.b + d.b}));
            if (hit == index.end() || parent[hit->second] != -1) continue;
            parent[hit->second] = u;
            queue.push_back(hit->second);
        }
    }
    return false;
}

int main() {
    const RowConfig row{36, 80000000, 80015787};
    std::vector<Point> points;
    std::unordered_map<std::uint64_t, int> index;
    auto add_tile = [&](const TileCoord& tile) {
        for (const auto& prime : enumerate_primes_in_box(tile, row)) {
            const Point p{prime.a, prime.b};
            if (index.emplace(point_key(p), static_cast<int>(points.size())).second)
                points.push_back(p);
        }
    };
    auto emit = [](const auto& values) {
        for (auto value : values) std::cout << unsigned(value) << ' ';
    };
    for (int t = 0; t < 157; ++t) {
        int i, j;
        if (!(std::cin >> i >> j) || i < 0 || j < i || j > int(row.r_outer/kTileSide)) return 1;
        const TileCoord tile{i, j, i*kTileSide, j*kTileSide};
        const auto op = build_tileop(tile, row);
        if (op.tile_flags) return 1;
        emit(op.n);
        emit(op.face_groups);
        emit(op.inner_flags);
        emit(op.outer_flags);
        std::cout << '\n';
        add_tile(tile);
    }
    if (!print_path(row, points, index) || compare_direct(row, index)) return 1;
    // Keep the same collar definitions and add just the tile containing
    // all 43 missing sites of the last excursion on the direct walk.
    add_tile({26201, 311449, 26201*kTileSide, 311449*kTileSide});
    return print_path(row, points, index) ? 0 : 1;
}
