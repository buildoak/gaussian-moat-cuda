// Can we actually get to P in Figure 28? Look backwards from P.
// This time the queue favours the prime nearest the point we want.
// That is a way of finding a walk, with no claim about its length.
#define MOAT_SEARCH_ONLY
#include "../../../verification/direct-walk/reverse36.cpp"

namespace {
constexpr Point P{78919,66888840}, seed{40589,66869520};
constexpr Id root = UINT32_MAX;

void search() {
    std::unordered_map<u64,Block> marked;
    auto first = [&](Point p) {
        // One bit per pair of heights. The only possible primes in
        // this box have odd coordinate sum.
        require((p.a+p.b)%2==1,"wrong parity");
        auto& word = marked[Corridor::key(p.a/128,p.b/128)].bits[p.a%128];
        const u64 mask = u64(1) << ((p.b%128)/2);
        if (word & mask) return false;
        word |= mask;
        return true;
    };
    std::vector<Point> steps;
    for (int i = -6; i <= 6; ++i) for (int j = -6; j <= 6; ++j) {
        int d = i*i+j*j;
        if (0 < d && d <= 36 && d%2 == 0) steps.push_back({i,j});
    }
    require(gaussian(P) && gaussian(seed) && first(P),"check the endpoints");
    std::deque<Node> all{{P,root}};
    auto farther = [&](Id i, Id j) {
        u64 a = (all[i].p-seed).norm(), b = (all[j].p-seed).norm();
        return a > b || (a == b && i > j);
    };
    std::priority_queue<Id,std::vector<Id>,decltype(farther)> queue(farther);
    queue.push(0);
    while (!queue.empty()) {
        Id i = queue.top();
        queue.pop();
        const Point p = all[i].p;
        if ((p-seed).norm() == 0) {
            for (Id j = i; j != root; j = all[j].link)
                std::cout << all[j].p.a << ',' << all[j].p.b << '\n';
            require(bool(std::cout.flush()),"writing walk");
            return;
        }
        for (Point s : steps) {
            const Point q = p+s;
            if (q.a < 0 || q.a > 110000 || q.b < 66840000 || q.b > 66965000) continue;
            if (!first(q) || !gaussian(q)) continue;
            require(all.size() < 8000000 && marked.size() < 65000,"search limit");
            all.push_back({q,i});
            queue.push(Id(all.size()-1));
        }
    }
    throw std::runtime_error("no walk found");
}
}

int main() {
    try {
        search();
        return 0;
    } catch (const std::exception &e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
