#define DIRECT_TESTING
#include "direct.cpp"
#include <cmath>
#include <random>
#include <sstream>
#include <tuple>

// These oracles deliberately use ordinary modular reduction, elementary trial
// division, direct pair distances and graph traversal, without the sieve or DSU.
namespace test36 {
using namespace direct;
static void check(bool b, const std::string& msg) {
    if (!b) throw std::runtime_error("test failure: "+msg);
}
static u64 square(u64 x) { return x*x; }
static u64 norm(Point p) { return square(p.x)+square(p.y); }
static bool inside(u64 n,u32 r) {
    if (n<=square(r)+k_sq) return true;
    const wide t=n-square(r)-k_sq;
    return t*t<=4*wide(k_sq)*r*r;
}
static bool outside(u64 n,u32 r) {
    if (n>=square(r)+k_sq) return true;
    const wide t=square(r)+k_sq-n;
    return t*t<=4*wide(k_sq)*r*r;
}
static bool trial(u64 n) {
    if (n<2) return false;
    for (u64 d=2; d*d<=n; ++d) if (n%d==0) return false;
    return true;
}
static bool base2(u64 m) {
    u64 b=2, r=1;
    for (u64 t=m-1; t; t/=2) {
        if (t%2) r=u64(wide(r)*b%m);
        b=u64(wide(b)*b%m);
    }
    return r==1;
}
static bool better(Point a,Point b) {
    return std::make_tuple(norm(a),-int(a.x),-int(a.y)) >
           std::make_tuple(norm(b),-int(b.x),-int(b.y));
}
static bool same(Point a, Point b) { return a.x==b.x && a.y==b.y; }

static void arithmetic() {
    std::mt19937_64 rng(0x40892c7fe98aULL);
    for (unsigned g=0; g<50000; ++g) {
        u64 a[8]; bool bits[8];
        for (unsigned j=0; j<8; ++j) {
            if (g<=16383) a[j]=u64(8*g+j)*2+3;
            else a[j]=3+2*(rng()%499999999999999999ULL);
        }
        fermat_batch<8>(a,bits);
        for (int j=0; j<8; ++j) {
            bool one=false;
            fermat_batch<1>(a+j,&one);
            check(one==bits[j] && bits[j]==base2(a[j]),"Montgomery lane");
        }
        const u32 radius=13+u32(rng()%999999988ULL);
        const auto low=inner_limit(radius), high=outer_limit(radius);
        check(inside(low,radius) && !inside(low+1,radius),"inner collar tightness");
        check(outside(high,radius) && !outside(high-1,radius),"outer collar tightness");
        const u64 n=rng()%(square(radius_cap)+1);
        const u32 r=isqrt(n), t=ceil_root(n);
        check(square(r)<=n && n<square(r+1) && square(t)>=n && (!t || square(t-1)<n),
              "integer roots");
        const u32 y=1+u32(rng()%99999999);
        check(isqrt(square(y))==y && isqrt(square(y)-1)==y-1 && ceil_root(square(y)+1)==y+1,
              "perfect square boundaries");
    }
    check(isqrt(0)==0 && ceil_root(0)==0 && isqrt(square(100000000))==100000000,
          "endpoint roots");
    const u64 extra=731091453720727681ULL;
    bool accepted=false;
    fermat_batch<1>(&extra,&accepted);
    check(base2(extra) && accepted && extra==604603777ULL*1209207553ULL,
          "K40 Fermat survivor");
    const u64 tricky[8]={3,5,341,561,1105,1729,6400759908935701ULL,5294718843617521ULL};
    bool keep[8]; fermat_batch<8>(tricky,keep);
    for (int i=0; i<8; ++i) check(keep[i] && base2(tricky[i]),"base-2 pseudoprime");
    check(56571901ULL*113143801ULL==tricky[6] && 51452497ULL*102904993ULL==tricky[7],
          "explicit composite factors");
    check(decimal((wide(1)<<127)+317)=="170141183460469231731687303715884106045",
          "decimal encoding");
}

static Stats brute_graph(const std::vector<Point>& points, u32 inner, u32 outer) {
    Stats s;
    const auto n=points.size();
    std::vector<std::vector<std::size_t>> adj(n);
    // Sort by the other coordinate. Only skip pairs whose y difference
    // alone exceeds the bound. Check every remaining squared distance.
    std::vector<std::size_t> order(n);
    for (std::size_t i=0; i<n; ++i) order[i]=i;
    std::sort(order.begin(),order.end(),[&](auto i, auto j){return points[i].y<points[j].y;});
    for (std::size_t k=0; k<n; ++k) {
        const auto i=order[k];
        const auto p=points[i];
        ++s.vertices;
        s.inner+=(inside(norm(p),inner));
        s.outer+=(outside(norm(p),outer));
        s.sum_x+=p.x; s.sum_y+=p.y;
        s.moment+=(square(p.x)+1)*(square(p.y)+1);
        for (std::size_t h=k; h>0; --h) {
            const auto j=order[h-1];
            const auto q=points[j];
            if (q.y+6<p.y) break;
            const auto dx=std::int64_t(p.x)-q.x, dy=std::int64_t(p.y)-q.y;
            if (dx*dx+dy*dy<=k_sq) {
                ++s.edges;
                adj[i].push_back(j); adj[j].push_back(i);
            }
        }
    }
    std::vector<bool> seen(n,false);
    std::vector<std::size_t> frontier;
    for (std::size_t i=0; i<n; ++i) {
        if (seen[i]) continue;
        seen[i]=true;
        frontier.assign(1,i);
        bool touches=false;
        Point far{};
        for (std::size_t j=0; j<frontier.size(); ++j) {
            const auto id=frontier[j];
            const Point p=points[id];
            if (inside(norm(p),inner)) touches=true;
            if (better(p,far)) far=p;
            for (auto v : adj[id]) if (!seen[v]) {
                seen[v]=true;
                frontier.push_back(v);
            }
        }
        s.unions+=frontier.size()-1;
        if (touches && better(far,s.best)) s.best=far;
    }
    return s;
}
static void compare_graph(const Stats& got, const Stats& want) {
    check(got.vertices==want.vertices, "vertex count");
    check(got.edges==want.edges, "all pairs distance count");
    check(got.unions==want.unions, "connected component count");
    check(got.inner==want.inner && got.outer==want.outer, "closed radial marks");
    check(got.sum_x==want.sum_x && got.sum_y==want.sum_y && got.moment==want.moment,
          "coordinate checksums");
    check(same(got.best,want.best), "farthest inner-connected point");
}
static std::vector<Point> brute_sites(const Config& c, Stats& census, bool must_exact) {
    std::vector<Point> out;
    const u64 low=square(c.inner), high=square(c.outer);
    const u64 divisor=std::min<u64>(low-1,c.cutoff);
    for (u32 x=c.begin; x<c.end; ++x) {
        const auto x2=square(x);
        // For tiny tests scan the whole enclosing rectangle. For the high
        // slices bound it independently and check both discarded ends.
        u32 y0=0, y1=c.outer;
        if (c.outer>1000) {
            const auto low2=low>x2?low-x2:0;
            const u32 a=u32(std::sqrt(static_cast<long double>(low2)));
            y0=std::max(x,a>2?a-2:0u);
            y1=u32(std::sqrt(static_cast<long double>(high-x2)))+2;
            check(y0==x || x2+square(y0-1)<low,"bad oracle lower clipping");
            check(x2+square(y1+1)>high,"bad oracle upper clipping");
        }
        for (u32 y=y0; y<=y1; ++y) {
            const u64 n=x2+square(y);
            if (x>y || n<low || n>high) continue;
            ++census.lattice;
            bool keep=false;
            if (!x) {
                keep=trial(y) && y%4==3;
                census.axis+=keep;
            } else if (x==y) {
                keep=(x==1);
                census.diagonal+=keep;
            } else if (n%2) {
                ++census.odd;
                bool clean=true;
                // Checking every odd divisor is equivalent to checking all
                // odd prime divisors for this fixed range.
                for (u64 f=3; f<=divisor; f+=2) if (n%f==0) { clean=false; break; }
                if (clean) { ++census.tested; keep=base2(n); }
            }
            if (c.outer<=1000) {
                const bool prime=x?trial(n):(trial(y)&&y%4==3);
                check(!prime || keep, "true Gaussian prime was dropped");
                if (must_exact) check(prime==keep,"exact tiny primality");
            }
            if (keep) out.push_back({x,y});
        }
    }
    return out;
}
static Config settings(u32 a,u32 b,u32 d,u32 w,u32 x0=0,u32 x1=unset) {
    Config c;
    c.inner=a; c.outer=b; c.cutoff=d; c.width=w; c.begin=x0; c.end=x1;
    c.validate();
    check(2*square(c.full_end()-1)<=square(b) && 2*square(c.full_end())>square(b),
          "diagonal clipping");
    return c;
}

static void checkcase(const Config& c, bool exact, Point survivor={}) {
    Stats census;
    const auto expected=brute_sites(c,census,exact);
    if (survivor.y)
        check(std::any_of(expected.begin(),expected.end(),[&](Point p){return same(p,survivor);}),
              "known Fermat composite absent from candidate graph");
    const auto reference=brute_graph(expected,c.inner,c.outer);
    Sieve sieve(c);
    Worker worker(c,sieve);
    Stats raw;
    std::size_t index=0;
    for (u32 x=c.begin; x<c.end; ++x) {
        Column col;
        col.x=x;
        worker.scan(col,raw);
        for (const auto h : col.hits) {
            check(index<expected.size() && same(expected[index],{x,h.y}),"coordinate equality");
            ++index;
        }
    }
    check(index==expected.size(),"missing sites");
    const auto got=process(c).total;
    check(census.lattice==got.lattice && census.odd==got.odd && census.tested==got.tested &&
          census.axis==got.axis && census.diagonal==got.diagonal, "sieve census");
    compare_graph(got,reference);
    if (c.full() && c.outer<=250) {
        for (u32 target=c.inner+13; target<=c.outer; target+=7) {
            std::vector<Point> nested;
            for (const auto p : expected) if (norm(p)<=square(target)) nested.push_back(p);
            const auto sub=brute_graph(nested,c.inner,target);
            check((outside(norm(got.best),target))==(outside(norm(sub.best),target)),
                  "nested result disagrees with direct smaller graph");
        }
    }
}

static void synthetic(std::vector<Point> points, u32 width, u32 slabs, u32 inner=100) {
    std::sort(points.begin(),points.end(),[](Point a,Point b) {
        return std::tie(a.x,a.y)<std::tie(b.x,b.y);
    });
    points.erase(std::unique(points.begin(),points.end(),same),points.end());
    const auto expected=brute_graph(points,inner,180);
    Accumulator a(0);
    for (u32 i=0; i<slabs; ++i) {
        Piece p;
        Forest f;
        std::vector<Column> columns(width);
        for (u32 j=0; j<width; ++j) columns[j].x=i*width+j;
        for (const Point v : points) if (v.x/width==i) {
            const bool marked=inside(norm(v),inner);
            const u32 id=f.insert({v,marked});
            if (marked) extend(p.s.best,v);
            auto& col=columns[v.x%width];
            for (auto h : col.hits)
                if (square(v.y-h.y)<=k_sq) f.link(h.id,id,p.s);
            col.hits.push_back({v.y,id});
            ++p.s.vertices;
        }
        for (u32 l=0; l<width; ++l)
            for (u32 r=l+1; r<width; ++r) f.between(columns[l],columns[r],p.s);
        for (u32 j=0; j<6; ++j) {
            p.left[j]=columns[j];
            p.right[j]=columns[width-6+j];
        }
        f.export_cut(p.left,p.boundary);
        f.export_cut(p.right,p.boundary);
        a.absorb(std::move(p));
    }
    check(a.total.vertices==expected.vertices && a.total.edges==expected.edges &&
          a.total.unions==expected.unions && same(a.total.best,expected.best),
          "synthetic seam graph");
}

static void synthetic_cases() {
    for (u32 dx=1; dx<=7; ++dx)
        for (int dy=-7; dy<=7; ++dy)
            synthetic({{5,100},{5+dx,u32(100+dy)}},6,3);
    std::vector<Point> interior;
    for (u32 y=100; y<=175; y+=5) interior.push_back({9,y});
    synthetic(interior,18,2);
    synthetic({{0,13},{5,12}},6,2,7);
    synthetic({{5,107},{11,107},{17,107},{18,102},{5,113},{5,119},{5,125},
               {5,131},{5,137},{5,143},{5,149},{5,155},{5,161},{5,167},{5,173}},6,4);
    synthetic({{0,100},{6,100},{12,100},{18,100},{24,100},{23,150}},6,5);
    synthetic({},7,5);
    std::mt19937 rng(1727);
    for (unsigned j=0; j<100; ++j) {
        const auto width=u32(6+rng()%19);
        std::vector<Point> points;
        for (int k=0; k<160; ++k)
            points.push_back({u32(rng()%(4*width)),u32(100+rng()%75)});
        synthetic(std::move(points),width,4);
    }
}

static void run() {
    arithmetic();
    synthetic_cases();
    checkcase(settings(13,37,4096,6),true);
    checkcase(settings(19,43,4096,7),true);
    checkcase(settings(1,16,0,6),true);
    checkcase(settings(1,108,0,7),false);
    checkcase(settings(2,80,4096,13),false);
    for (u32 r=25; r<=120; ++r) {
        const u32 width=6+r%23;
        checkcase(settings(12,r,4096,width),true);
    }
    for (u32 d : {0u,3u,7u,13u,29u,509u,4096u,65536u}) {
        auto c=settings(40,112,d,6);
        c.jobs=1;
        checkcase(c,d>=112);
    }
    if constexpr (k_sq==40) {
        checkcase(settings(855000001,855262145,4096,6,282191702,282191708),false,
                  {282191705,807130284});
        checkcase(settings(855000001,855262145,4096,6,150333206,150333212),false,
                  {150333209,841719300});
        checkcase(settings(855000001,855262145,4096,6,604761657,604761663),false);
        checkcase(settings(999999000,1000000000,4096,6,0,6),false);
    }
    checkcase(settings(80000000,80015790,4096,6,0,6),false);
    checkcase(settings(80000000,80015790,4096,6,30530923,30530929),false,{30530926,73950135});
    checkcase(settings(80000000,80015790,4096,6,56568539,56568545),false);
    checkcase(settings(80000000,80015790,4096,6,56579701,56579708),false);
    checkcase(settings(72739560,72772328,4096,6,43833508,43833514),false,{43833511,58080480});
    checkcase(settings(72739560,72772328,4096,6,7272662,7272668),false,{7272665,72400464});
    checkcase(settings(80000000,80015788,4096,6,1365523,1365529),false,{1365526,79993095});
    checkcase(settings(80000000,80015782,4096,6,20000000,20000012),false);
}
} // namespace test36

int main() {
    try {
        std::ostringstream diagnostic;
        auto* save=std::cerr.rdbuf(diagnostic.rdbuf());
        try {test36::run();} catch (...) {std::cerr.rdbuf(save);throw;}
        std::cerr.rdbuf(save);
        std::cout << "PASS K" << direct::k_sq << " arithmetic, 210 synthetic graphs, 109 small cases, "
                  << (direct::k_sq==40?12:8) << " large slices\n";
        return 0;
    } catch (const std::exception& e) {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
