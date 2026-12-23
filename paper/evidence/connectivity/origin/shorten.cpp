// Preserve 0 -> (1,1). At each later vertex jump directly to the last
// point in the remaining walk that is reachable from this one.
#include <algorithm>
#include <cassert>
#include <cstdint>
#include <cstdio>
#include <vector>
struct Point{int x,y; bool operator==(const Point&o)const{return x==o.x&&y==o.y;}};
using U=std::uint64_t;
int main(int argc,char**argv){
 assert(argc==3);
 auto f=std::fopen(argv[1],"rb"); assert(f);
 std::vector<Point> v(1);
 for(int b;(b=std::fgetc(f))!=EOF;){
   Point p=v.back();assert(b<=120); v.push_back({p.x+b/11-5,p.y+b%11-5});
   assert(v.size()<=16000001);
 }
 assert(!std::ferror(f)&&std::fclose(f)==0);
 assert(v.size()>=2&&v[1].x==1&&v[1].y==1);
 std::size_t sz=8;while(sz<v.size()*3)sz*=2;
 std::vector<int> table(sz);
 auto slot=[&](Point p)->int&{
   U h=U((U(unsigned(p.x))<<32)|unsigned(p.y))*0x9e3779b97f4a7c15ULL;
   h=(h^(h>>27))*0x94d049bb133111ebULL;
   auto k=(h^(h>>31))&(sz-1);
   while(table[k]&&!(v[table[k]]==p))k=(k+1)&(sz-1);
   return table[k];
 };
 for(int i=1;i<int(v.size());++i)slot(v[i])=i;
 std::vector<Point> ds;
 for(int i=-5;i<=5;++i)for(int j=-5;j<=5;++j)
   if((i||j)&&(i*i+j*j<=32))ds.push_back({i,j});
 auto out=std::fopen(argv[2],"wbx"); assert(out);
 auto write_step=[&](Point a,Point b){
    int c=(b.x-a.x+5)*11+(b.y-a.y+5);
    assert(std::fputc(c,out)!=EOF);
 };
 write_step(v[0],v[1]); int jumps=1;
 for(int i=slot(v[1]); i<int(v.size())-1;){
    int chosen=i+1;auto p=v[i];
    for(auto d:ds){
       if(p.x>6&&p.y>6&&((d.x+d.y)%2))continue;
       chosen=std::max(chosen,slot({p.x+d.x,p.y+d.y}));
    }
    write_step(v[i],v[chosen]);++jumps;i=chosen;
 }
 assert(std::fclose(out)==0);
 std::printf("initial=%zu final=%d\n",v.size()-1,jumps);
}
