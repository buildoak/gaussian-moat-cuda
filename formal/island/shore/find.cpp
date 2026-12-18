// Where could the impala go with one jump longer than six?
// Read the two drawings produced by propose.cpp. Look for a last
// step of squared length 40 from the green to a prime outside.
// This search proposes a walk. Its order and its omissions have
// no bearing on the proof of that walk or on the proof of the cut.
#define MOAT_SEARCH_ONLY
#include "../../../verification/direct-walk/reverse36.cpp"
#include <sstream>

namespace {
constexpr Id limit = 16000000;
constexpr Id root = UINT32_MAX;

// The first column of intervals in each row is green. The second
// gives the possible landings and is unused here.
using Drawing = std::vector<std::vector<int>>;
Drawing read_green() {
    Drawing green;
    std::string line;
    while (std::getline(std::cin,line)) {
        std::istringstream read(line);
        int x, n;
        require(read >> x >> n && x == int(green.size()) && x < 110000 &&
                0 <= n && n <= 50, "expected column");
        green.emplace_back();
        auto &ends = green.back();
        for (int i = 0; i < n; ++i) {
            int lo, hi;
            require(read >> lo >> hi && 66840000 <= lo && lo <= hi && hi <= 66965000 &&
                    (ends.empty() || ends.back() < lo), "expected interval");
            ends.push_back(lo);
            ends.push_back(hi+1);
        }
    }
    require(std::cin.eof() && !std::cin.bad() && green.size() == 107871, "incomplete drawing");
    return green;
}

void search(const Drawing &green) {
    auto inside = [&](Point p) {
        if (p.a < 0 || p.a >= int(green.size())) return false;
        const auto& v = green[p.a];
        return (std::upper_bound(v.begin(), v.end(), p.b) - v.begin()) % 2 == 1;
    };

    // In this box every prime has odd coordinate sum. At a fixed
    // abscissa, at most one of each pair of heights can be visited.
    std::unordered_map<u64,Block> marked;
    auto first = [&](Point p) {
        auto &word = marked[Corridor::key(p.a/128, p.b/128)].bits[p.a%128];
        const u64 mask = u64(1) << ((p.b%128)/2);
        if (word & mask) return false;
        word |= mask;
        return true;
    };
    std::vector<Point> steps, extra;
    for (int i = -6; i <= 6; ++i) for (int j = -6; j <= 6; ++j) {
        int d = i*i+j*j;
        if (0 < d && d <= 36 && d%2 == 0) steps.push_back({i,j});
        if (d == 40) extra.push_back({i,j});
    }

    Point start{0,66903163};
    require(gaussian(start) && first(start) && inside(start), "start on the mirror");
    std::deque<Node> all{{start,root}};
    for (Id i = 0; i < all.size(); ++i) {
        const Point p = all[i].p;
        for (Point s : extra) {
            const Point q = p+s;
            if (q.a < 0 || inside(q) || !gaussian(q)) continue;
            std::vector<Point> path{q};
            for (Id j = i; j != root; j = all[j].link) path.push_back(all[j].p);
            for (auto it = path.rbegin(); it != path.rend(); ++it)
                std::cout << it->a << ' ' << it->b << '\n';
            require(bool(std::cout.flush()), "cannot write walk");
            return;
        }
        for (Point s : steps) {
            const Point q = p+s;
            if (q.a < 0 || q.a > 110000 || q.b < 66840000 || q.b > 66965000) continue;
            if (!first(q) || !gaussian(q)) continue;
            require(inside(q), "candidate outside even at six");
            require(all.size() < limit && marked.size() < 65000, "search limit");
            all.push_back({q,i});
        }
    }
    throw std::runtime_error("no way out found");
}
}

int main() {
    try {
        search(read_green());
        return 0;
    } catch (const std::exception &e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
