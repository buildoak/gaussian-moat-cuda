// Independent checker for two K=36 components. Compile with g++ -O3 -std=c++17 -pthread.
// Coordinates and box choices are inputs. No reference counts enter the search.
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <thread>
#include <cmath>
#include <numeric>
#include <limits>
using U = std::uint64_t;
using V = __uint128_t;
#define require(c) validate((c),__LINE__)
static void validate(bool condition,int line) {
    if (!condition) { std::fprintf(stderr,"inconclusive at line %d\n",line); std::abort(); }
}
static U sq(int n) { return U(n)*n; }
struct Point {
    int x, y;
    U norm() const {return sq(x)+sq(y);}
};
// Strong probable-prime tests at the first twelve primes. All sites here have
// odd norm > 10^12 after sieving, well within the deterministic range.
static bool test(U n) {
    require(n > 1000000000000ULL && n < (U(1)<<54) && (n&1));
    int s=__builtin_ctzll(n-1);
    U d=(n-1)>>s;
    for (U a: {2,3,5,7,11,13,17,19,23,29,31,37}) {
        U v=1;
        for (U e=d; e; e/=2) {
            if (e&1) v=V(v)*a%n;
            a=V(a)*a%n;
        }
        if (v==1 || v==n-1) continue;
        int k=1;
        while (k<s && v!=n-1) {v=V(v)*v%n; ++k;}
        if (v!=n-1) return false;
    }
    return true;
}
static int floorroot(U n) {
    int r=std::sqrt(double(n));
    while(sq(r)>n) --r;
    while(sq(r+1)<=n) ++r;
    return r;
}
struct Mask {
    int p, root;
};
static std::vector<Mask> masks() {
    std::vector<Mask> list;
    for(int p=3;p<8192;p+=2) {
        bool prime=true;
        for(int i=3;i*i<=p;i+=2) if(p%i==0) {prime=false;break;}
        if(!prime) continue;
        int a=1;
        while(a<p && (a*a+1)%p) ++a;
        require((a<p)==(p%4==1));
        list.push_back({p,a});
    }
    return list;
}
struct Box {
    int x0,x1,y0,y1;
    Point seed,start;
    void count() const {
        require(0<x0 && x1<y0 && y1<90000000);
        int w=x1-x0+1, h=y1-y0+1;
        require(w>12 && h>12 && U(w)*h<1000000000ULL);
        auto index=[&](Point p) {
            require(x0<=p.x && p.x<=x1 && y0<=p.y && p.y<=y1);
            return (p.y-y0)*w+p.x-x0;
        };
        auto point=[&](int i) { return Point{x0+i%w,y0+i/w}; };
        const auto factors=masks();
        std::vector<unsigned char> lattice(w*h,1);
        // Sieve complete rows before any connectivity work. Strike only sites
        // with a known proper divisor. For p=3 mod 4, p divides both coordinates.
        auto rows=[&](int t) {
            for(int j=t;j<h;j+=4) {
                int y=y0+j;
                auto *row=lattice.data()+j*w;
                for(int i=(x0+y)&1;i<w;i+=2) row[i]=0;
                for(auto m:factors) {
                    int p=m.p, b=y%p;
                    auto strike=[&](int a) {
                        int first=(a-x0%p+p)%p;
                        if(first<w) require((sq(x0+first)+sq(y))%p==0);
                        for(int i=first;i<w;i+=p) row[i]=0;
                    };
                    if(b==0) strike(0);
                    else if(m.root<p) {
                        int a=b*m.root%p;
                        strike(a);strike(p-a);
                    }
                }
                for(int i=0;i<w;++i) if(row[i]) row[i]=test(sq(x0+i)+sq(y));
            }
        };
        std::vector<std::thread> tasks;
        for(int t=0;t<4;++t) tasks.emplace_back(rows,t);
        for(auto& t:tasks) t.join();
        std::printf("box [%d,%d] x [%d,%d] sites=%d primes=%d\n",x0,x1,y0,y1,w*h,
                    int(std::count(lattice.begin(),lattice.end(),1)));
        // All 112 offsets, with no parity or radial pruning for the full search.
        std::vector<int> delta;
        for(int j=-6;j<=6;++j)for(int i=-6;i<=6;++i)
            if(i*i+j*j && i*i+j*j<=36) delta.push_back(j*w+i);
        require(delta.size()==112);
        auto flood=[&](Point p,int r,int R,int src,int dst) {
            std::vector<int> q;
            auto accept=[&](int i) {
                if(lattice[i]!=src) return;
                if(r && (point(i).norm()<sq(r) || point(i).norm()>sq(R))) return;
                lattice[i]=dst;
                q.push_back(i);
            };
            accept(index(p));
            require(!q.empty());
            for(std::size_t k=0;k<q.size();++k) {
                Point v=point(q[k]);
                require(std::min({v.x-x0,x1-v.x,v.y-y0,y1-v.y})>6);
                for(int d:delta) accept(q[k]+d);
            }
            return q;
        };
        auto full=flood(seed,0,0,1,2);
        require(lattice[index(start)]==2);
        Point lo=seed,hi=seed;
        int a=seed.x,b=a,c=seed.y,d=c;
        for(int i:full) {
            Point p=point(i);
            if(p.norm()<lo.norm())lo=p;
            if(p.norm()>hi.norm())hi=p;
            a=std::min(a,p.x); b=std::max(b,p.x); c=std::min(c,p.y); d=std::max(d,p.y);
        }
        std::printf("seed=(%d,%d) full=%zu x=[%d,%d] y=[%d,%d] margins=%d,%d,%d,%d\n",
          seed.x,seed.y,full.size(),a,b,c,d,a-x0,x1-b,c-y0,y1-d);
        std::printf("nearest=(%d,%d) norm=%llu farthest=(%d,%d) norm=%llu\n",lo.x,lo.y,
             (unsigned long long)lo.norm(),hi.x,hi.y,(unsigned long long)hi.norm());
        const int r=80000000;
        for(int width:{15636,15637,15787,15788,15790}) {
            // Removing sites on either side may split the full component.
            // Track the specified start first. Then test ALL remaining fragments.
            int parts=0, crossing=0, totalStarts=0, fromInner=0, clipped=0;
            auto fragment=[&](Point v) {
                auto q=flood(v,r,r+width,2,3);
                int left=0,right=0;
                for(int i:q) {
                    left+=point(i).norm()<=sq(r+6);
                    right+=point(i).norm()>=sq(r+width-6);
                }
                if(parts==0 || (left && right))
                    std::printf("width=%d fragment=%d size=%zu starts=%d finishes=%d\n",
                                width,parts,q.size(),left,right);
                if(!parts) require(left>0);
                ++parts;
                clipped+=int(q.size());
                totalStarts+=left;
                if(left) ++fromInner;
                if(left && right) ++crossing;
            };
            fragment(start);
            int inside=0;
            for(int i:full) {
                Point u=point(i);
                if(u.norm()<sq(r) || u.norm()>sq(r+width)) continue;
                ++inside;
                if(lattice[i]==2) fragment(u);
            }
            require(inside==clipped);
            std::printf("all fragments: clipped=%d parts=%d touching_inner=%d total_starts=%d crossing=%d\n",
                        clipped,parts,fromInner,totalStarts,crossing);
            for(int i:full) lattice[i]=2;
        }
        int first=floorroot(lo.norm()-1)+1-6, last_outer=floorroot(hi.norm())+6;
        std::printf("width=15636 interval=[%d,%d] widest_integer_band=[%d,%d] width=%d\n",
              first,last_outer-15636,first,last_outer,last_outer-first);
        auto widest=flood(lo,first,last_outer,2,3);
        require(lattice[index(hi)]==3 && widest.size()==full.size());
        std::puts("closed and connected; both extrema reached at widest placement");
    }
};
int main() {
    std::setvbuf(stdout,nullptr,_IOLBF,0);
    Box{6701000,6710000,79717000,79735000,{6707370,79734161},{6703509,79718654}}.count();
    Box{45897000,45918000,65520000,65531000,{45917485,65529274},{45900709,65521946}}.count();
    std::puts("BOTH_CHECKS_COMPLETE");
}
