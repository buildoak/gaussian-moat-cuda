// K32 best-first search from a known Gaussian prime to 1+i.
// The only input beyond integer coordinates is the production prime witness table.
// Build component links on overlapping squares, regenerate touched squares on the route.
#include <algorithm>
#include <cassert>
#include <cstddef>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <chrono>
#include <cstdint>
#include <queue>
#include <vector>
#include <unordered_map>
#include <sys/resource.h>
#include "campaign/fj64_table.h"
using namespace std;
using U=uint64_t;
using Wide=__uint128_t;
#ifndef SIDE
#define SIDE 32
#endif
constexpr int S=SIDE, W=S+5, N=W*W;
struct P{int x,y; U norm()const{return U(x)*x+U(y)*y;}bool operator==(const P&o)const{return x==o.x&&y==o.y;}};
P operator+(P a,P b){return {a.x+b.x,a.y+b.y};}
P operator-(P a,P b){return {a.x-b.x,a.y-b.y};}
static U pcalls, mcalls, maxnorm, expanded,uedges, sequence;
static time_t cutoff, max_seconds;
auto start=chrono::steady_clock::now();
double elapsed(){return chrono::duration<double>(chrono::steady_clock::now()-start).count();}
U rss(){rusage u{};getrusage(RUSAGE_SELF,&u);return uint64_t(u.ru_maxrss)*1024;}
void guard(){
 if(rss()>(2200ULL<<20)||time(nullptr)>=cutoff||elapsed()>=max_seconds){
  fprintf(stderr,"GUARD elapsed=%.1f rss=%llu\n",elapsed(),(unsigned long long)rss());exit(42);
 }
}
struct MR{
 U n,neg,one,rr,d; int k;
 U mul(U a,U b)const{Wide x=Wide(a)*b; U r=(x+Wide(U(x)*neg)*n)>>64; return r>=n?r-n:r;}
 MR(U m):n(m){
   U z=1; for(int i=0;i<6;++i)z*=2-n*z;neg=-z;
   one=(-n)%n;rr=Wide(one)*one%n;
   k=__builtin_ctzll(n-1); d=(n-1)>>k;
 }
 bool passes(U a)const{
  if(a>=n){a%=n;if(!a)return true;}
  U base=mul(a,rr),v=base;
  for(int j=62-__builtin_clzll(d);j>=0;--j){v=mul(v,v);if((d>>j)&1)v=mul(v,base);}
  if(v==one||v==n-one)return true;
  for(int j=1;j<k;++j){v=mul(v,v);if(v==n-one)return true;}
  return false;
 }
};
inline bool prime(U n){
 ++pcalls;
 if(n<2)return false;
 #define PTEST(p) if(n%p==0)return n==p
 PTEST(2); PTEST(5); PTEST(13); PTEST(17); PTEST(29); PTEST(37); PTEST(41); PTEST(53);
 PTEST(61); PTEST(73); PTEST(89); PTEST(97); PTEST(101); PTEST(109); PTEST(113); PTEST(137);
 PTEST(3); PTEST(7); PTEST(149); PTEST(157); PTEST(173); PTEST(181); PTEST(193); PTEST(197);
 #undef PTEST
 ++mcalls;
 MR m(n);if(!m.passes(2))return false;
 U h=n; h=((h>>32)^h)*0x45d9f3b3335b369ULL;h=((h>>32)^h)*0x3335b36945d9f3bULL;h=(h>>32)^h;
 return m.passes(campaign::kFj64Table[h&0x3ffff]);
}
bool valid(P p){return 0<=p.x&&p.x<=p.y&&p.norm()<=maxnorm&&
 (p.x==0?(p.y%4==3&&prime(p.y)):prime(p.norm()));}
struct Moves{P d;int di;};
vector<Moves> odd;
struct Square{
 P o;
 int32_t back[N];int q[N],l;
 int idx(P p)const{auto t=p-o;assert(t.x>=0&&t.x<W&&t.y>=0&&t.y<W);return t.y*W+t.x;}
 P point(int i)const{return o+P{i%W,i/W};}
 bool flood(P origin,P entry){
   o=origin;
   fill(back,back+N,-2);l=1; q[0]=idx(entry);back[q[0]]=-1;
   for(int j=0;j<l;++j){
     int i=q[j]; P p=point(i);
     if(p==P{1,1})return true;
     auto visit=[&](P t,int z){
       if(unsigned(t.x-o.x)>=W||unsigned(t.y-o.y)>=W||back[z]!=-2)return;
       if(valid(t)){back[z]=i;q[l++]=z;}else back[z]=-3;
     };
     for(auto &m:odd)visit(p+m.d,i+m.di);
     if(p.x<=6&&p.y<=6&&(p-P{1,1}).norm()<=32)visit({1,1},(1-o.y)*W+1-o.x);
   }return false;
 }
};
struct Seen{
 U bits[(20*W+63)/64]{};
 // four overlapping bands mapped to a unique bit per boundary site
 int bi(int i,int j)const{
   if(i<5)return j*5+i;
   if(i>=S)return W*5+j*5+i-S;
   if(j<5)return W*10+i*5+j;
   assert(j>=S);return W*15+i*5+j-S;
 }
 bool test(P p)const{int b=bi(p.x,p.y);return (bits[b/64]>>(b%64))&1;}
 void mark(P p){int b=bi(p.x,p.y);bits[b/64]|=1ULL<<(b%64);}
};
U key(P o){return (U(o.x)<<32)|unsigned(o.y);}
struct Node{P o,entry;int parent;};
struct Work{U score;Node v;bool operator<(const Work&b)const{return score>b.score;}};
int main(int argc,char**argv){
 if(argc!=6){fprintf(stderr,"walk X Y file max_seconds unix_deadline\n");return 1;}
 P target{atoi(argv[1]),atoi(argv[2])};maxnorm=target.norm();max_seconds=atol(argv[4]);cutoff=atol(argv[5]);
 assert(target.x>0&&target.x<=target.y&&target.y<3000000&&valid(target));
 for(int a=-5;a<=5;++a)for(int b=-5;b<=5;++b)if((a||b)&&((a+b)%2==0)&&a*a+b*b<=32)odd.push_back({{a,b},a+b*W});
 fprintf(stderr,"S=%d target=%d,%d norm=%llu moves=%zu\n",S,target.x,target.y,(unsigned long long)maxnorm,odd.size());
 unordered_map<U,Seen> seen;seen.reserve(100000);
 vector<Node> nodes;nodes.reserve(500000);
 priority_queue<Work> pq;
 Square t;
 pq.push({maxnorm,{{target.x/S*S,target.y/S*S},target,-1}});
 double last=-10;
 U minr=maxnorm;int goal=-1;
 while(!pq.empty()){
  auto w=pq.top();pq.pop();
  auto [o,e,from]=w.v;
  Seen &v=seen[key(o)]; if(from>=0&&v.test(e-o))continue;
  const int me=nodes.size();nodes.push_back(w.v);
  if((me&2047)==0){
   guard();
   if(elapsed()-last>=5){
    last=elapsed();
    fprintf(stderr,"elapsed=%.1f nodes=%d tiles=%zu heap=%zu expanded=%llu prime_calls=%llu mr=%llu min_r2=%llu now=%d,%d peak_mib=%lu\n",last,me,seen.size(),pq.size(),(unsigned long long)expanded,(unsigned long long)pcalls,(unsigned long long)mcalls,(unsigned long long)minr,e.x,e.y,(unsigned long)(rss()>>20));fflush(stderr);
   }
  }
  if(t.flood(o,e)){goal=me;break;}
  expanded+=t.l;
  for(int j=0;j<t.l;++j){
   P p=t.point(t.q[j]); P z=p-o;
   minr=min(minr,p.norm());
   if(z.x>=5&&z.x<S&&z.y>=5&&z.y<S)continue;
   v.mark(z);
   auto offer=[&](P b){
    if(b.x<0||b.y<0)return;
    auto f=seen.find(key(b));
    if(f!=seen.end()&&f->second.test(p-b))return;
    pq.push({p.norm(),{b,p,me}});
   };
   if(z.x<5)offer(o-P{S,0});if(z.x>=S)offer(o+P{S,0});
   if(z.y<5)offer(o-P{0,S});if(z.y>=S)offer(o+P{0,S});
  }
 }
 if(goal<0){fprintf(stderr,"No route found\n");return 2;}
 fprintf(stderr,"CONNECTED elapsed=%.3f nodes=%zu tiles=%zu heap=%zu peak_mib=%lu\n",elapsed(),nodes.size(),seen.size(),pq.size(),(unsigned long)(rss()>>20));
 // Replay just this chain in the opposite direction.
 P lastp{0,0};U jumps=0;int count=0;
 FILE*fp=fopen(argv[3],"wbx");if(!fp){perror("path");return 3;}
 auto emit=[&](P p){
  P d=p-lastp;
  if(d.norm()==0)return;
  assert(d.norm()<=32&&jumps<50000000);
  assert(fputc((d.x+5)*11+(d.y+5),fp)!=EOF);
  ++jumps;lastp=p;
 };
 P current{1,1};emit(current);
 for(int i=goal;i>=0;){
  if((++count&2047)==0)guard();
  auto [o,e,from]=nodes[i];t.flood(o,e);
  int k=t.idx(current);
  assert(t.back[k]>=-1);
  while(t.back[k]>=0){k=t.back[k];emit(t.point(k));}
  assert(lastp==e);current=e;i=from;
 }
 assert(lastp==target);assert(fclose(fp)==0);
 fprintf(stderr,"PATH elapsed=%.3f chain=%d jumps=%llu prime_calls=%llu peak_mib=%lu\n",elapsed(),count,(unsigned long long)jumps,(unsigned long long)pcalls,(unsigned long)(rss()>>20));
}
