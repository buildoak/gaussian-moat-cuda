// Find the roads from B to C and from B to the original island prime.
// This search knows nothing about the outline or the walk from the origin.
// From verification/island/ run
//   c++ -std=c++17 -O3 roads.cpp -o /tmp/roads
//   /tmp/roads C     > /tmp/to-c.txt
//   /tmp/roads seed  > /tmp/to-seed.txt
#define MOAT_SEARCH_ONLY
#include "../direct-walk/reverse36.cpp"
#include <string_view>

namespace {
const Point B{34036,66869081}, C{25266,66869101}, seed{40589,66869520};
constexpr Id limit=16'000'000;
constexpr Id root=UINT32_MAX;

void find_road(Point end) {
    std::unordered_map<u64,Block> marked;
    auto first=[&](Point p) {
        // All sums are odd, so one bit for two consecutive ordinates.
        require((p.a+p.b)%2==1,"wrong parity");
        auto &word=marked[Corridor::key(p.a/128,p.b/128)].bits[p.a%128];
        const u64 mask=u64(1)<<((p.b%128)/2);
        if (word&mask) return false;
        word|=mask;
        return true;
    };
    std::vector<Point> steps;
    for (int i=-6;i<=6;++i) for (int j=-6;j<=6;++j) {
        int d=i*i+j*j;
        if (0<d && d<=36 && d%2==0) steps.push_back({i,j});
    }
    require(gaussian(B) && gaussian(end) && first(B),"check the endpoints");
    // Keep all predecessors for this small search. The first path found
    // suffices. Leaving the box is forbidden, so failure proves nothing.
    std::deque<Node> all{{B,root}};
    for (Id i=0;i<all.size();++i) {
        const Point p=all[i].p;
        if (!(p-end).norm()) {
            std::vector<Point> path;
            for (Id j=i;j!=root;j=all[j].link) path.push_back(all[j].p);
            for (auto it=path.rbegin();it!=path.rend();++it)
                std::cout<<it->a<<' '<<it->b<<'\n';
            std::cout.flush();
            require(bool(std::cout),"writing path");
            std::cerr<<path.size()-1<<" jumps, "<<i<<" points expanded\n";
            return;
        }
        for (Point s:steps) {
            const Point q=p+s;
            if (q.a<0 || q.a>110000 || q.b<66840000 || q.b>66965000) continue;
            if (!first(q) || !gaussian(q)) continue;
            require(all.size()<limit && marked.size()<65000,"search limit");
            all.push_back({q,i});
        }
    }
    throw std::runtime_error("no road found");
}
}

int main(int argc,char **argv) {
    try {
        require(argc==2,"usage: roads C|seed");
        std::string_view target=argv[1];
        require(target=="C" || target=="seed","expected C or seed");
        find_road(target=="C"?C:seed);
        return 0;
    } catch (const std::exception &e) {
        std::cerr<<e.what()<<'\n';
        return 1;
    }
}
