// Check a decompressed sequence of jumps, without loading the search code.
// c++ -std=c++17 -O3 check.cpp -o check
// ./check 34 < path.steps
#include "../include/independent_moat.hpp"
#include <iostream>
#include <string_view>

using moat_verify::Point;
using moat_verify::norm_sq;
using u64 = std::uint64_t;

int main(int argc, char** argv) {
    std::ios::sync_with_stdio(false);
    u64 hops = 0;
    try {
        const bool exploratory=argc==3 && std::string_view(argv[2])=="--allow-repeats";
        if ((argc!=2 && !exploratory) ||
            (std::string_view(argv[1])!="34" && std::string_view(argv[1])!="36"))
            throw std::runtime_error("usage: check 34|36 [--allow-repeats]");
        const int k=std::string_view(argv[1])=="34" ? 34 : 36;
        const int m=k==34?5:6, base=2*m+1;
        Point p{1,1};
        const Point end=k==34 ? Point{3587889,24023000} : Point{33129139,58086090};
        const u64 limit=k==34 ? 589977476476321ULL : 4471533702369421ULL;
        if (norm_sq(end)!=limit || !gaussian_prime_point(p))
            throw std::runtime_error("bad endpoint constants");
        u64 inward=0, streak=0, longest=0, first=0, last=0, full=0;
        std::vector<u64> seen;
        seen.push_back((1ULL<<32)|1);
        char raw;
        while (std::cin.get(raw)) {
            const int j=static_cast<unsigned char>(raw);
            const int a=j/base-m, b=j%base-m, cost=a*a+b*b;
            if (++hops>100000000) throw std::runtime_error("walk too long for this check");
            if (!cost || cost>k) throw std::runtime_error("invalid jump");
            const Point q{p.a+a,p.b+b};
            if (q.a<0 || q.b<q.a || q.b>66869528 || norm_sq(q)>norm_sq(end))
                throw std::runtime_error("outside checked region");
            if (!gaussian_prime_point(q)) throw std::runtime_error("composite landing");
            if (norm_sq(q)<norm_sq(p)) {
                if (!inward) first=hops;
                last=hops;
                ++inward;
                longest=std::max(longest,++streak);
            } else streak=0;
            full+=cost==k;
            seen.push_back((u64(q.a)<<32)|u64(q.b));
            p=q;
        }
        if (std::cin.bad() || !std::cin.eof() || p.a!=end.a || p.b!=end.b)
            throw std::runtime_error("missing final prime");
        std::sort(seen.begin(),seen.end());
        const auto different=static_cast<u64>(std::unique(seen.begin(),seen.end())-seen.begin());
        if (!exploratory && different!=hops+1) throw std::runtime_error("repeated prime");
        std::cout<<"{\"jumps\":"<<hops<<",\"distinct\":"<<different<<",\"inward\":"<<inward
                 <<",\"longest_run\":"<<longest<<",\"first_inward\":"<<first
                 <<",\"last_inward\":"<<last<<",\"full_length\":"<<full<<"}\n";
        return 0;
    } catch(const std::exception& e) {
        std::cerr<<"Failed at jump "<<hops<<". "<<e.what()<<'\n';
        return 1;
    }
}
