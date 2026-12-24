// Discovery only. The checker independently computes crossing pairs on integer columns.
// The trace uses unit pixels around lattice sites. Each retained jump is painted
// onto every pixel its straight segment meets, including ties at grid corners.
#define DIRECT_TESTING
#include "../direct-annulus/direct.cpp"
#include <fstream>
#include <iterator>
#include <list>
#include <unordered_map>

namespace trace {
using namespace direct;
static_assert(k_sq == 36, "The outline generator uses jumps of length at most six.");
constexpr int B = 128, H = 6, P = B + 2 * H;
constexpr u32 step_cap = 130000000;
constexpr u64 budget = 50000000000ULL;
constexpr int dx[] = {1, 0, -1, 0}, dy[] = {0, 1, 0, -1};

struct Offset {
    int x, y;
};

struct Jump {
    int x, y;
    std::vector<Offset> cover;
};

// One direction of each undirected edge suffices. Compare the next
// horizontal and vertical half-integer crossings by cross-multiplication.
std::vector<Jump> jumps() {
    std::vector<Jump> out;
    for (int a = 0; a <= H; ++a)
        for (int b = -H; b <= H; ++b) {
            if ((a == 0 && b <= 0) || a * a + b * b > 36) continue;
            Jump j{a, b, {}};
            int i = 0, k = 0;
            int t = std::abs(b), sign = b < 0 ? -1 : 1;
            while (i < a || k < t) {
                int l = (2 * i + 1) * t, r = (2 * k + 1) * a;
                if (l == r) {
                    j.cover.push_back({i + 1, k * sign});
                    j.cover.push_back({i, (k + 1) * sign});
                }
                if (l <= r) ++i;
                if (r <= l) ++k;
                if (i < a || k < t) j.cover.push_back({i, k * sign});
            }
            out.push_back(std::move(j));
        }
    require(out.size() == 56, "jump enumeration");
    return out;
}
// Store a small neighborhood of the current point. The full rectangle
// holds over twelve billion lattice sites.
struct Block {
    u64 key;
    std::array<u8, B * B> cells{};
    std::array<std::uint16_t, B * B> labels{};
    explicit Block(u64 key_) : key(key_) {}
};

struct Canvas {
    std::vector<Jump> steps = jumps();
    std::list<Block> cache;
    std::unordered_map<u64, std::list<Block>::iterator> index;
    u64 sites = 0;
    Sieve sieve;
    std::vector<u8> live;
    explicit Canvas(const Config &c) : sieve(c) {}
    void paint(Block &tile, int x0, int y0) {
        require(sites + P * P <= budget, "local raster budget reached");
        sites += P * P;
        std::array<u8, P * P> retained{};
        std::vector<Offset> points;
        points.reserve(P * P / 20);
        for (int i = 0; i < P; ++i) {
            const u32 x = u32(std::abs(x0 + i - H)), lo = u32(y0 - H), hi = lo + P - 1;
            auto keep = [&](u32 y) {
                const int k = int(y - lo);
                retained[i * P + k] = 1;
                points.push_back({i, k});
                if (unsigned(i - H) < B && unsigned(k - H) < B) tile.cells[(i - H) * B + k - H] = 1;
            };
            if (x == 0) {
                for (u32 y = lo; y <= hi; ++y)
                    if (sieve.axis_prime(y)) keep(y);
                continue;
            }
            const u32 first = lo + ((x ^ lo ^ 1u) & 1u);
            live.assign((hi - first) / 2 + 1, 1);
            sieve.strike(x, first, live);
            u64 values[8];
            bool pass[8];
            u32 ys[8], used = 0;
            for (u32 k = 0; k < live.size(); ++k)
                if (live[k]) {
                    const u32 y = first + 2 * k;
                    values[used] = sq(x) + sq(y);
                    ys[used++] = y;
                    if (used == 8) {
                        fermat_batch<8>(values, pass);
                        for (u32 j = 0; j < used; ++j)
                            if (pass[j]) keep(ys[j]);
                        used = 0;
                    }
                }
            for (u32 j = 0; j < used; ++j) {
                fermat_batch<1>(&values[j], pass);
                if (pass[0]) keep(ys[j]);
            }
        }
        for (auto p : points)
            for (const auto &j : steps) {
                const int i = p.x + j.x, k = p.y + j.y;
                if (i >= P || unsigned(k) >= P || !retained[i * P + k]) continue;
                for (auto d : j.cover) {
                    const int u = p.x + d.x - H, v = p.y + d.y - H;
                    if (unsigned(u) < B && unsigned(v) < B) tile.cells[u * B + v] = 1;
                }
            }
    }
    Block &tile(int x, int y) {
        if (x < 0 || x > 500000 || y < 66000000 || y > 67500000)
            throw std::runtime_error("tile domain");
        const u64 key = (u64(x / B) << 32) | u32(y / B);
        auto it = index.find(key);
        if (it != index.end()) {
            cache.splice(cache.begin(), cache, it->second);
        } else {
            if (cache.size() >= 512) {
                auto oldest = std::prev(cache.end());
                index.erase(oldest->key);
                oldest->key = key;
                oldest->cells.fill(0);
                oldest->labels.fill(0);
                cache.splice(cache.begin(), cache, oldest);
            } else
                cache.emplace_front(key);
            index.emplace(key, cache.begin());
            paint(cache.front(), x - x % B, y - y % B);
        }
        return cache.front();
    }
    bool occupied(int x, int y) {
        if (x < 0) return false;
        return tile(x, y).cells[(x % B) * B + y % B] != 0;
    }
    std::array<int, B * B> todo;
    // Blank pixels sharing a side or a corner can be joined by walking
    // along their edges. Within a block the smallest pixel index is a
    // reproducible label, even after the block has left the cache.
    int label(int x, int y) {
        Block &t = tile(x, y);
        const int id = (x % B) * B + y % B;
        if (t.cells[id]) throw std::runtime_error("left cell is occupied");
        if (t.labels[id]) return t.labels[id];
        int used = 1, small = id;
        todo[0] = id;
        t.labels[id] = 65535;
        for (int head = 0; head < used; ++head) {
            int i = todo[head] / B, k = todo[head] % B;
            for (int a = std::max(0, i - 1); a <= std::min(i + 1, B - 1); ++a)
                for (int b = std::max(0, k - 1); b <= std::min(k + 1, B - 1); ++b) {
                    const int j = a * B + b;
                    if (t.cells[j] || t.labels[j]) continue;
                    t.labels[j] = 65535;
                    todo[used++] = j;
                    small = std::min(small, j);
                }
        }
        for (int i = 0; i < used; ++i) t.labels[todo[i]] = std::uint16_t(small + 1);
        return small + 1;
    }
};

struct Coord {
    int x, y;
    Coord step(int d) const { return {x + dx[d], y + dy[d]}; }
    bool operator==(Coord p) const { return x == p.x && y == p.y; }
};

struct Packed {
    Coord origin, end;
    u32 n = 0;
    u64 events = 0;
    std::vector<u8> bytes;
    explicit Packed(Coord p) : origin(p), end(p) {}
    void append(int d) {
        if (n >= step_cap) throw std::runtime_error("compact budget");
        if (n % 4 == 0) bytes.push_back(0);
        bytes.back() |= u8(d << (2 * (n % 4)));
        ++n;
        if (d % 2 == 0) ++events;
        end = end.step(d);
    }
    void write(const std::string &path) const {
        require(end == origin, "open compact trace");
        std::ofstream out(path, std::ios::binary | std::ios::trunc);
        out << "gaussian-cut-v1 " << origin.x << " " << origin.y << " " << n << "\n";
        out.write(reinterpret_cast<const char *>(bytes.data()), std::streamsize(bytes.size()));
        out.close();
        require(bool(out), "writing compact trace");
    }
};

struct Stop {
    u64 key;
    Coord p, q, cell;
};

// If the trace returns to the same blank region within a block, erase
// the excursion. Its two ends can be joined locally. Preserve the parity of
// crossings of a ray pointing east from the seed, or the erasure could
// remove the very loop we wanted to keep.
struct Erase {
    Coord seed;
    std::vector<Stop> stack;
    std::unordered_map<u64, u32> where;
    bool parity = false;
    u32 peak = 0;
    explicit Erase(Coord s) : seed(s) {}
    bool special(Coord cell) const { return cell.x / B == seed.x / B && cell.y / B == seed.y / B; }
    void push(Canvas &canvas, Coord p, Coord q, Coord cell) {
        u64 key = 0;
        if (cell.x >= 0) {
            // Within the block that contains the seed, use individual
            // pixels. In any other block that meets the ray, its parity
            // change is determined by the heights at entry and exit.
            const bool single = special(cell);
            const int label =
                single ? (cell.x % B) * B + cell.y % B + 1 : canvas.label(cell.x, cell.y);
            const int xmin = single ? cell.x : cell.x - cell.x % B;
            const bool sheet = parity ^ ((xmin > seed.x) && (p.y > seed.y));
            key = ((u64(cell.x / B) << 40) | (u64(cell.y / B) << 16) | (u64(label) << 1) | sheet);
        }
        if (p.x == q.x && p.x > seed.x && std::min(p.y, q.y) == seed.y) parity = !parity;
        if (cell.x < 0) key = parity;
        if (!stack.empty() && stack.back().key == key) {
            stack.back().q = q;
            return;
        }
        const auto it = where.find(key);
        if (it != where.end()) {
            u32 idx = it->second;
            while (stack.size() > idx + 1) {
                where.erase(stack.back().key);
                stack.pop_back();
            }
            stack.back().q = q;
        } else {
            if (stack.size() >= 1100000) throw std::runtime_error("stack budget");
            where.emplace(key, u32(stack.size()));
            stack.push_back({key, p, q, cell});
            peak = std::max(peak, u32(stack.size()));
        }
    }
    static constexpr int W = B + 1;
    std::array<int, W * W> queue{};
    std::array<int, W * W> mark{};
    std::array<int, W * W> from{};
    int epoch = 0;
    std::vector<int> path;
    static bool free(const Block &b, int i, int k) {
        return unsigned(i) < B && unsigned(k) < B && !b.cells[i * B + k];
    }
    static bool allowed(const Block &b, int i, int k, int d) {
        static constexpr int lx[] = {0, -1, -1, 0}, ly[] = {0, 0, -1, -1};
        // Pixel to the left or right of the directed edge is blank.
        return free(b, i + lx[d], k + ly[d]) || free(b, i + lx[(d + 3) % 4], k + ly[(d + 3) % 4]);
    }
    // Reconstruct the surviving pieces by breadth-first search along grid
    // lines adjacent to a blank pixel. Use a fixed direction order for ties.
    void join(Canvas &canvas, const Stop &s, Packed &out) {
        require(out.end == s.p, "gap in compressed walk");
        if (s.p == s.q) return;
        if (s.cell.x < 0 || special(s.cell)) {
            if (s.cell.x < 0) require(s.p.x == 0 && s.q.x == 0, "folding edge");
            while (out.end.x != s.q.x) out.append(out.end.x < s.q.x ? 0 : 2);
            while (out.end.y != s.q.y) out.append(out.end.y < s.q.y ? 1 : 3);
            return;
        }
        const auto &b = canvas.tile(s.cell.x, s.cell.y);
        const int x0 = s.cell.x - s.cell.x % B, y0 = s.cell.y - s.cell.y % B;
        auto index = [&](Coord p) {
            require(unsigned(p.x - x0) < W && unsigned(p.y - y0) < W, "tile endpoint");
            return (p.x - x0) * W + p.y - y0;
        };
        const int start = index(s.p), goal = index(s.q);
        int used = 1;
        ++epoch;
        queue[0] = start;
        mark[start] = epoch;
        for (int head = 0; head < used && mark[goal] != epoch; ++head) {
            const int i = queue[head] / W, k = queue[head] % W;
            for (int d = 0; d < 4; ++d) {
                const int a = i + dx[d], c = k + dy[d];
                if (unsigned(a) >= W || unsigned(c) >= W) continue;
                const int j = a * W + c;
                if (mark[j] == epoch || !allowed(b, i, k, d)) continue;
                mark[j] = epoch;
                from[j] = d;
                queue[used++] = j;
            }
        }
        require(mark[goal] == epoch, "lost free connection");
        path.clear();
        for (int j = goal; j != start;) {
            const int d = from[j];
            path.push_back(d);
            j -= dx[d] * W + dy[d];
        }
        for (auto it = path.rbegin(); it != path.rend(); ++it) out.append(*it);
    }
};

// Begin along the upper side of the specified pixel. At each corner take
// the leftmost turn that keeps occupied pixels on our right. The line x=0
// in corner coordinates represents the folded half-plane boundary.
void generate(Canvas &canvas, Coord top, Coord seed, const std::string &file) {
    static constexpr int lx[] = {0, -1, -1, 0}, ly[] = {0, 0, -1, -1};
    Coord start{top.x, top.y + 1}, p = start;
    int d = 0;
    Erase erased(seed);
    require(canvas.occupied(p.x, p.y - 1) && !canvas.occupied(p.x, p.y),
            "invalid initial upper face");
    u64 n = 0;
    const auto start_time = Clock::now();
    auto seconds = [&]() {
        return std::chrono::duration<double>(Clock::now() - start_time).count();
    };
    do {
        if (++n > 1000000000ULL) throw std::runtime_error("raw trace budget");
        Coord q = p.step(d);
        erased.push(canvas, p, q, {p.x + lx[d], p.y + ly[d]});
        p = q;
        if (canvas.occupied(p.x + lx[d], p.y + ly[d]))
            d = (d + 1) % 4;
        else if (!canvas.occupied(p.x + lx[(d + 3) % 4], p.y + ly[(d + 3) % 4]))
            d = (d + 3) % 4;
        if (n % 5000000 == 0)
            std::cerr << "raw=" << n << " x=" << p.x << " y=" << p.y
                      << " kept=" << erased.stack.size() << " peak=" << erased.peak
                      << " sites=" << canvas.sites << " elapsed=" << seconds() << "\n";
    } while (!(p == start) || d != 0);
    std::cerr << "closed raw=" << n << " parity=" << erased.parity
              << " kept=" << erased.stack.size() << " peak=" << erased.peak
              << " sites=" << canvas.sites << " elapsed=" << seconds() << "\n";
    require(erased.parity, "trace omitted seed");
    Packed out(start);
    u32 used = 0;
    for (const auto &s : erased.stack) {
        erased.join(canvas, s, out);
        if (++used % 20000 == 0)
            std::cerr << "compressed stops=" << used << " length=" << out.n
                      << " sites=" << canvas.sites << " seconds=" << seconds() << "\n";
    }
    std::cerr << "packed length=" << out.n << " events=" << out.events << " sites=" << canvas.sites
              << " bytes=" << out.bytes.size() << " seconds=" << seconds() << "\n";
    out.write(file);
}
} // namespace trace
int main(int argc, char **argv) {
    try {
        using namespace direct;
        require(argc == 6, "usage: generate TOP_X TOP_Y SEED_X SEED_Y output.cut");
        auto read = [&](int i) {
            std::string s(argv[i]);
            int n = 0;
            auto v = std::from_chars(s.data(), s.data() + s.size(), n);
            require(v.ec == std::errc{} && v.ptr == s.data() + s.size(), "bad integer");
            return n;
        };
        const int x = read(1), y = read(2), sx = read(3), sy = read(4);
        require(x >= 0 && x <= 500000 && y >= 66000000 && y < 67500000 && sx >= 0 && sx <= 500000 &&
                    sy >= 66000000 && sy < 67500000,
                "domain");
        Config cfg;
        cfg.inner = 65000000;
        cfg.outer = 68000000;
        cfg.cutoff = 4096;
        trace::Canvas canvas(cfg);
        trace::generate(canvas, {x, y}, {sx, sy}, argv[5]);
    } catch (const std::exception &e) {
        std::cerr << "error: " << e.what() << "\n";
        return 2;
    }
}
