// Independent checker. The file contains one byte per jump, starting at (0,0).
// The byte c decodes as (c div 11 - 5, c mod 11 - 5).
// No table, floating point, residue sieve, tile or search code is used.
#include <algorithm>
#include <array>
#include <charconv>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

namespace {
using U=std::uint64_t;
using I=std::int64_t;
[[noreturn]] void reject(const char* why, U i=0) {
    std::fprintf(stderr,"REJECT jump=%llu reason=%s\n",(unsigned long long)i,why);
    std::exit(2);
}
I read_limit(const char* s) {
    I v=0;
    auto end=s+std::strlen(s);
    auto x=std::from_chars(s,end,v);
    if(x.ec!=std::errc() || x.ptr!=end || v<1 || v>3000000) reject("invalid limit");
    return v;
}
// Strong primality tests on the first twelve prime bases.
// The bound for this test is above 2^64 (Sorenson and Webster).
bool prime(U n) {
    if(n<2) return false;
    constexpr unsigned bases[]={2,3,5,7,11,13,17,19,23,29,31,37};
    for(unsigned a:bases) if(n%a==0) return n==a;
    U odd=n-1;
    while((odd&1)==0) odd/=2;
    auto mul=[&](U x,U y)->U{return static_cast<__uint128_t>(x)*y%n;};
    for(unsigned a:bases) {
        U acc=1, t=a, e=odd;
        while(e) {
            if(e%2) acc=mul(acc,t);
            t=mul(t,t);
            e/=2;
        }
        if(acc==1 || acc==n-1) continue;
        bool ok=false;
        for(e=odd*2;e<n-1;e*=2) {
            acc=mul(acc,acc);
            if(acc==n-1){ok=true;break;}
        }
        if(!ok) return false;
    }
    return true;
}
}
int main(int argc,char** argv) {
    if(argc!=4) reject("usage: verify x y file");
    const I a=read_limit(argv[1]), b=read_limit(argv[2]);
    if(a>b) reject("target outside folded octant");
    std::FILE* fp=std::fopen(argv[3],"rb");
    if(!fp) reject("cannot open file");
    I x=0,y=0,r2=0,bound=a*a+b*b;
    U count=0,inward=0,axis=0;
    std::array<U,33> hops{};
    std::vector<U> seen;
    const U maxjump=16000000;
    for(;;) {
        int byte=std::fgetc(fp);
        if(byte==EOF) break;
        if(++count>maxjump) reject("file too large",count);
        if(byte>120) reject("invalid encoding",count);
        int dx=byte/11-5, dy=byte%11-5, jump=dx*dx+dy*dy;
        if(jump<1||jump>26) reject("jump length",count);
        ++hops[jump];
        x+=dx; y+=dy;
        if(count==1 && (x!=1||y!=1)) reject("wrong first step",count);
        if(x<0||x>y||y>4300000) reject("coordinate out of range",count);
        I n=x*x+y*y;
        if(n>bound) reject("beyond supplied radius",count);
        if(x==0) {
            ++axis;
            if(y%4!=3||!prime(y)) reject("nonprime on axis",count);
        } else if(!prime(n)) reject("nonprime off axis",count);
        if(n<r2) ++inward;
        r2=n;
        seen.push_back((U(x)<<32)|U(y));
    }
    if(std::ferror(fp)||std::fclose(fp)) reject("file read error",count);
    if(!count||x!=a||y!=b) reject("wrong last point",count);
    std::sort(seen.begin(),seen.end());
    U distinct=std::unique(seen.begin(),seen.end())-seen.begin();
    std::printf("PASS x=%lld y=%lld norm=%lld jumps=%llu distinct=%llu inward=%llu axis=%llu\n",
        (long long)x,(long long)y,(long long)r2,
        (unsigned long long)count,(unsigned long long)distinct,(unsigned long long)inward,(unsigned long long)axis);
    for(unsigned i=1;i<=26;i++) if(hops[i]) std::printf("d2=%u jumps=%llu\n",i,(unsigned long long)hops[i]);
}
