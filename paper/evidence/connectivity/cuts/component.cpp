// Independently enumerate the entire connected component of the known endpoint.
// Check every legal move inside the shell, with no strip or tile restrictions.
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

#include <unordered_map>
#include <unordered_set>
#include <cassert>
#include <ctime>
#include <algorithm>
#include <fstream>
#include <set>
using namespace std;
struct site{I x,y;size_t parent;unsigned depth;};
U sq(I a){return U(a*a);}
int main(int argc,char**argv){
 assert(argc==2);
 I inner=80000000,outer=atoll(argv[1]); assert(outer==80015790||outer==80015787);
 I xx=6707370,yy=79734161; U M=sq(xx)+sq(yy);
 assert(prime(M)&&M<=sq(outer)&&M>=sq(80015781));
 vector<site> q{{xx,yy,0,0}};
 auto key=[](I a,I b){return U(a)<<32|U(b);};
 unordered_map<U,array<U,64>> seen;
 size_t tested=0;
 auto fresh=[&](I x,I y){
   U& bits=seen[key(x/64,y/64)][x&63];
   U mask=U(1)<<(y&63);
   if(bits&mask)return false;
   bits|=mask;tested++;return true;
 };
 fresh(xx,yy);
 size_t n=0,top=0;U norms=0;
 I ymin=yy,ymax=yy,xmin=xx,xmax=xx;
 string pre=to_string(outer);
 ofstream starts(pre+".starts.tsv"),paths(pre+".walks",ios::binary),members(pre+".sites",ios::binary);
 assert(starts&&paths&&members);
 starts<<"x\ty\tsquared_norm\tjumps\toffset\n";
 for(size_t i=0;i<q.size();i++){
  site p=q[i]; I x=p.x,y=p.y;
  assert(x>10&&x<y-10);
  if(i%4096==0){if(i%262144==0)fprintf(stderr,"i=%zu marked=%zu cpu=%.2f\n",i,tested,double(clock())/CLOCKS_PER_SEC);assert(seen.size()<500000 && q.size()<9000000 && clock()<CLOCKS_PER_SEC*280L);}
  xmin=min(xmin,x);xmax=max(xmax,x);ymin=min(ymin,y);ymax=max(ymax,y);
  U N=sq(x)+sq(y);
  assert(N<=M);norms+=N;top+=N>=sq(80015781);
  if(N<=sq(inner+6)){
   n++;starts<<x<<"\t"<<y<<"\t"<<N<<"\t"<<p.depth<<"\t"<<paths.tellp()<<"\n";
   for(size_t t=i;t;t=q[t].parent){site r=q[t],s=q[r.parent];paths.put(char((6+s.x-r.x)*13+(6+s.y-r.y)));}
  }
  for(int a=-6;a<=6;a++)for(int b=-6;b<=6;b++){
   if((!a&&!b)||a*a+b*b>36)continue;
   I X=x+a,Y=y+b;U T=sq(X)+sq(Y);
   if(T<sq(inner)||T>sq(outer)||!(T&1))continue;
   if(fresh(X,Y)&&prime(T)) q.push_back({X,Y,i,p.depth+1});
  }
 }
 sort(q.begin(),q.end(),[](site a,site b){return a.x<b.x||(a.x==b.x&&a.y<b.y);});
 for(auto p:q){U z=key(p.x,p.y);members.write((char*)&z,8);}
 starts.close();paths.close();members.close();assert(starts&&paths&&members);
 printf("inner=%lld outer=%lld vertices=%zu starts=%zu outer15787=%zu first_x=%lld last_x=%lld first_y=%lld last_y=%lld norm_sum_mod_2_64=%llu checked=%zu\n",inner,outer,q.size(),n,top,xmin,xmax,ymin,ymax,(unsigned long long)norms,tested);
}
