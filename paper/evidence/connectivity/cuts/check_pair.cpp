// A finite necessity certificate. The checker receives two paths and their CLOSED component.
// Endpoints connect to a virtual source S. The checker infers all candidates from the paths.
// Verify closure and primality separately with the source-to-endpoint component enumerator.
#ifdef NDEBUG
#error Assertions required
#endif
#include <algorithm>
#include <cassert>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <map>
#include <numeric>
#include <set>
#include <string>
#include <unordered_map>
#include <vector>
using namespace std;
using U=uint64_t;
using E=pair<int,int>;
struct DSU{
    vector<int> t;
    explicit DSU(int n):t(n,-1){}
    int f(int a){while(t[a]>=0){if(t[t[a]]>=0)t[a]=t[t[a]];a=t[a];}return a;}
    void join(int a,int b){
        a=f(a);b=f(b);if(a==b)return;
        if(t[a]>t[b])swap(a,b);
        t[a]+=t[b];t[b]=a;
    }
};
U sq(int x){return U(x)*x;}
int main(int argc,char**argv){
    assert(argc==4);
    const int L=80000000,H=80015787;
    vector<int> X,Y,seeds;
    unordered_map<U,int> ids;
    auto key=[](int a,int b){return (U(a)<<32)|unsigned(b);};
    ifstream file(argv[1],ios::binary);
    unsigned char bytes[8];
    int finish=-1;
    while(file.read((char*)bytes,8)){
        U w=0;for(int j=0;j<8;j++)w+=U(bytes[j])<<(8*j);
        int x=w>>32,y=w&0xffffffff;
        assert(x>=0&&y>=x&&y<=H);
        U r=sq(x)+sq(y);
        assert(r>=sq(L)&&r<=sq(H));
        int i=X.size();assert(ids.emplace(w,i).second);
        X.push_back(x);Y.push_back(y);
        if(r<=sq(L+6))seeds.push_back(i);
        if(r>=sq(H-6)){assert(finish==-1);finish=i;}
    }
    int n=X.size(),S=n;
    assert(file.eof()&&file.gcount()==0&&n==1035893&&seeds.size()==51&&finish!=-1);
    auto read_walk=[&](const string& name){
        ifstream in(name);
        int x,y;vector<int> p{S};set<int> seen;
        while(in>>x){
            assert(in>>y);
            int i=ids.at(key(x,y));
            assert(seen.insert(i).second);
            if(p.size()==1)assert(find(seeds.begin(),seeds.end(),i)!=seeds.end());
            else assert(sq(x-X[p.back()])+sq(y-Y[p.back()])<=36);
            p.push_back(i);
        }
        assert(in.eof()&&p.back()==finish);
        return p;
    };
    auto a=read_walk(argv[2]),b=read_walk(argv[3]);
    assert(a[1]!=b[1]);
    set<int> inB(b.begin(),b.end());
    set<E> edgesB;
    for(size_t i=1;i<b.size();i++)edgesB.insert(minmax(b[i-1],b[i]));
    vector<int> common;
    vector<E> cuts;
    set<E> all;
    for(size_t i=0;i<a.size();i++){
        int v=a[i];
        if(inB.count(v))common.push_back(v);
        if(i&&edgesB.count(minmax(a[i-1],v))){
            cuts.emplace_back(a[i-1],v);all.insert(minmax(a[i-1],v));
        }
    }
    assert(common.front()==S&&common.back()==finish);
    vector<int> label(n+1,-1);
    for(int j=0;j<int(common.size());++j)label[common[j]]=j;
    // Delete all common edges. Independently remove every shared vertex, including S and F.
    DSU e(n+1),v(n+1);
    vector<E> incident;
    int edges=0;
    auto add=[&](int u,int w){
        if(!all.count(minmax(u,w)))e.join(u,w);
        if(label[u]<0&&label[w]<0)v.join(u,w);
        else incident.emplace_back(u,w);
        edges++;
    };
    for(int i=0;i<n;i++)for(int dx=-6;dx<=6;dx++)for(int dy=-6;dy<=6;dy++){
        if(dx*dx+dy*dy>36||X[i]+dx<0||Y[i]+dy<0)continue;
        auto z=ids.find(key(X[i]+dx,Y[i]+dy));
        if(z!=ids.end()&&z->second>i)add(i,z->second);
    }
    // The virtual source is only a convenience: deleting the common jumps already
    // leaves all 51 starts together in the actual graph before S is attached.
    for(int q:seeds)assert(e.f(q)==e.f(seeds[0]));
    for(int q:seeds)add(S,q);
    // The quotient of the graph by the remaining edges must be exactly a chain.
    set<int> roots;
    int now=e.f(S);roots.insert(now);
    for(auto [from,to]:cuts){
        assert(now==e.f(from));
        now=e.f(to);
        assert(roots.insert(now).second);
    }
    assert(now==e.f(finish));
    for(int i=0;i<=n;i++)assert(roots.count(e.f(i)));
    // No direct edge or intervening connected set can skip a common vertex.
    vector<int> lo(n+1,n+2),hi(n+1,-1);
    for(auto [u,w]:incident){
        if(label[u]<0)swap(u,w);
        if(label[w]>=0)assert(abs(label[w]-label[u])<=1);
        else{
            int h=v.f(w);
            lo[h]=min(lo[h],label[u]);hi[h]=max(hi[h],label[u]);
        }
    }
    for(int i=0;i<n;i++)if(label[i]<0){
        int h=v.f(i);assert(hi[h]>=0&&hi[h]-lo[h]<=1);
    }
    cout<<"PAIR_PASS\nvertices "<<n<<"\nedges "<<edges-seeds.size()<<"\nstarts "<<seeds.size()
        <<"\nmandatory_edges "<<cuts.size()<<"\nblocks "<<roots.size()
        <<"\nmandatory_sites_including_finish "<<common.size()-1
        <<"\nwalk_jumps "<<a.size()-2<<' '<<b.size()-2<<'\n';
}
