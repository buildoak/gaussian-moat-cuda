// Independent closed-octant census. Subtract two disks. The upper ordinate
// falls monotonically in each disk, so no per-column root calls are needed.
#include <charconv>
#include <cstdint>
#include <exception>
#include <iostream>
#include <stdexcept>
#include <string_view>
using U = std::uint64_t;
struct Count { U all=0, odd_offaxis=0, end=0; };
static Count disk(U n, U upper, U first, U stop) {
    Count d{};
    if (2*first*first>n) return d;
    // Bracket the starting ordinate, then use only downward steps.
    U y=0, hi=upper+1;
    while (hi-y>1) {
        const U mid=(y+hi)/2;
        if (first*first+mid*mid<=n) y=mid; else hi=mid;
    }
    for (U x=first; x<stop && 2*x*x<=n; ++x) {
        while (x*x + y*y > n) --y;
        const U length=y-x+1;
        d.all+=length;
        if (x>0) d.odd_offaxis+=length/2;
        d.end=x+1;
    }
    return d;
}
static U integer(const char* s) {
    std::string_view a(s);
    U n=0;
    const auto r=std::from_chars(a.data(),a.data()+a.size(),n);
    if (r.ptr!=a.data()+a.size() || r.ec!=std::errc{} || n>1000000000)
        throw std::runtime_error("invalid integer");
    return n;
}
int main(int argc,char** argv) {
    try {
        if (argc!=3 && argc!=5) throw std::runtime_error("usage: geometry INNER OUTER [FIRST STOP]");
        const U a=integer(argv[1]), b=integer(argv[2]);
        const U first=argc==5?integer(argv[3]):0, stop=argc==5?integer(argv[4]):b+1;
        if (a==0 || b<=a || first>=stop) throw std::runtime_error("empty interval");
        const Count low=disk(a*a-1,a,first,stop), high=disk(b*b,b,first,stop);
        if (!high.end || (argc==5 && high.end!=stop)) throw std::runtime_error("x bounds outside disk");
        std::cout << "{\"x_begin\":" << first << ",\"x_end\":" << high.end
                  << ",\"lattice_sites\":" << high.all-low.all
                  << ",\"odd_offaxis_sites\":" << high.odd_offaxis-low.odd_offaxis << "}\n";
    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
