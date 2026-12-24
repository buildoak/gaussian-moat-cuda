// Construct two witnesses. The independent verifier needs only the walks and the site list.
// Capacity two on proposed mandatory vertices and jumps. Capacity one elsewhere.
#ifdef NDEBUG
#error Assertions required
#endif
#include <algorithm>
#include <cassert>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <numeric>
#include <set>
#include <string>
#include <vector>
using namespace std;
using U=uint64_t;
using E=pair<int,int>;
U pack(int a,int b){return U(a)<<32|unsigned(b);}
U sq(int a){return U(a)*a;}
int x(U p){return p>>32;}
int y(U p){return p&0xffffffff;}
U norm2(U p){return sq(x(p))+sq(y(p));}
struct Arc{int v,rev,cap,initial;};
struct Flow{
    vector<vector<Arc>> g;
    explicit Flow(int n):g(n){}
    void arc(int u,int v,int c){
        int i=g[u].size(),j=g[v].size();
        g[u].push_back({v,j,c,c});
        g[v].push_back({u,i,0,0});
    }
    // First augment twice. Then extract two simple paths along the used directed arcs.
    vector<int> route(int source,int target,bool extract){
        vector<int> pred(g.size(),-1),edge(g.size());
        vector<int> q{source};pred[source]=source;
        for(size_t h=0;h<q.size()&&pred[target]<0;h++){
            int u=q[h];
            for(int i=0;i<int(g[u].size());i++){
                Arc z=g[u][i];
                if(pred[z.v]!=-1||(extract?z.initial<=z.cap:z.cap==0))continue;
                pred[z.v]=u;edge[z.v]=i;q.push_back(z.v);
            }
        }
        assert(pred[target]!=-1);
        vector<int> path;
        for(int v=target;v!=source;v=pred[v]){
            auto &a=g[pred[v]][edge[v]];
            auto &b=g[v][a.rev];
            a.cap+=extract?1:-1;
            b.cap+=extract?-1:1;
            assert(min(a.cap,b.cap)>=0);
            if(extract&&v%2==0)path.push_back(v/2);
        }
        reverse(path.begin(),path.end());
        return path;
    }
};
int main(int argc,char**argv){
    assert(argc==2);
    ifstream input(argv[1],ios::binary);
    vector<U> sites;
    U z;
    // little-endian u64 pairs, sorted by x then y
    while(input.read((char*)&z,8))sites.push_back(z);
    assert(sites.size()==1035893&&is_sorted(sites.begin(),sites.end()));
    int n=sites.size(),start=n,finish=-1;
    auto id=[&](int a,int b){
        auto it=lower_bound(sites.begin(),sites.end(),pack(a,b));
        assert(it!=sites.end()&&*it==pack(a,b));
        return int(it-sites.begin());
    };
    ifstream ep("required-edges.tsv"),vp("required-interior.tsv");
    string header;
    getline(ep,header);getline(vp,header);
    int a,b,c,d,k;
    vector<bool> vertex(n);
    set<E> twice;
    while(vp>>a>>b)vertex[id(a,b)]=true;
    while(ep>>a>>b>>c>>d>>k){
        int i=id(a,b),j=id(c,d);
        twice.emplace(i,j);twice.emplace(j,i);
    }
    assert(vp.eof()&&ep.eof());
    Flow f(2*n+2);
    int total=0,seeds=0;
    // Enumerate edges by range queries on the sorted coordinates, without a parity test.
    for(int i=0;i<n;i++){
        U p=sites[i];
        if(norm2(p)<=sq(80000006)){f.arc(2*start+1,2*i,1);seeds++;}
        if(norm2(p)>=sq(80015781)){assert(finish==-1);finish=i;}
        f.arc(2*i,2*i+1,vertex[i]?2:1);
        for(int dx=0;dx<=6;dx++){
            int r=6;while(r*r+dx*dx>36)--r;
            U l=pack(x(p)+dx,y(p)-r),h=pack(x(p)+dx,y(p)+r);
            auto it=lower_bound(sites.begin()+i+1,sites.end(),l);
            for(;it!=sites.end()&&*it<=h;it++){
                int j=it-sites.begin(),cap=twice.count({i,j})?2:1;
                f.arc(2*i+1,2*j,cap);
                f.arc(2*j+1,2*i,cap);
                total++;
            }
        }
    }
    assert(seeds==51&&finish>=0);
    cout<<"generated_edges "<<total<<'\n';
    for(int i=0;i<2;i++)f.route(2*start+1,2*finish,false);
    for(int i=0;i<2;i++){
        vector<int> path=f.route(2*start+1,2*finish,true);
        assert(!path.empty()&&path.back()==finish);
        ofstream out(i==0?"A.xy":"B.xy");
        for(int v:path)out<<x(sites[v])<<' '<<y(sites[v])<<'\n';
        out.close();assert(out);
        cout<<"path "<<i<<" jumps "<<path.size()-1<<" start "<<x(sites[path.front()])<<' '<<y(sites[path.front()])<<'\n';
    }
}
