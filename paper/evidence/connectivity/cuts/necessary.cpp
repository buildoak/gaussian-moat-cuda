// Analyze the independently enumerated last component. No primality test or GPU dependency.
// Inputs are the sorted .sites file and a crossing in the two-column x y format.
// Compile with assertions enabled. Local, finite statement at R = 80,000,000 and K = 36.
#ifdef NDEBUG
#error This checker requires assertions
#endif
#include <algorithm>
#include <array>
#include <cassert>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <numeric>
#include <queue>
#include <set>
#include <string>
#include <unordered_map>
#include <vector>

using namespace std;
using u64=uint64_t;
using Edge=pair<int,int>;
constexpr int R=80000000, W=15787;
u64 sq(int n){return 1ULL*n*n;}
int x(u64 p){return int(p>>32);}
int y(u64 p){return int(p&0xffffffffULL);}
u64 key(int a,int b){assert(a>0&&b>a);return u64(a)<<32|unsigned(b);}
u64 norm2(u64 p){return sq(x(p))+sq(y(p));}
int shell(u64 p){
    u64 n=norm2(p);
    int c=int(sqrt(double(n)));
    while(sq(c)<n)++c;
    while(sq(c-1)>=n)--c;
    return c-R;
}
struct UF{
    vector<int> d;
    explicit UF(int n):d(n,-1){}
    int find(int a){return d[a]<0?a:d[a]=find(d[a]);}
    void join(int a,int b){
        a=find(a);b=find(b);
        if(a==b)return;
        if(d[a]>d[b])swap(a,b);
        d[a]+=d[b];d[b]=a;
    }
};
using Graph=vector<vector<int>>;
struct Required{vector<Edge> edges;vector<int> sites;};
// Low links on the undirected graph. Only DFS-tree edges on the S-to-F branch matter.
Required lowlinks(const Graph& g,int S,int F){
    const int n=int(g.size());
    vector<int> order(n,-1),low(n),parent(n,-1),next(n,0),stack{S};
    int clock=0;
    order[S]=low[S]=clock++;
    while(!stack.empty()){
        int u=stack.back();
        if(next[u]<int(g[u].size())){
            int v=g[u][next[u]++];
            if(v==parent[u])continue;
            if(order[v]>=0)low[u]=min(low[u],order[v]);
            else{
                parent[v]=u;order[v]=low[v]=clock++;
                stack.push_back(v);
            }
        } else {
            stack.pop_back();
            if(u!=S)low[parent[u]]=min(low[parent[u]],low[u]);
        }
    }
    assert(clock==n);
    Required ans;
    for(int u=F;u!=S;u=parent[u]){
        int p=parent[u];
        if(low[u]>order[p])ans.edges.emplace_back(p,u);
        if(low[u]>=order[p] && p!=S)ans.sites.push_back(p);
    }
    reverse(ans.edges.begin(),ans.edges.end());
    reverse(ans.sites.begin(),ans.sites.end());
    return ans;
}
// Independent criterion on any simple S-to-F path P. Remove the vertices of P.
// A connected remainder touching P at i and j bypasses the path edges [i,j)
// and the internal vertices (i,j). A chord does the same. These tests suffice:
// any alternative passage must change sides somewhere between visits to P.
Required bypass(const Graph& g,const vector<int>& path){
    int n=int(g.size()),m=int(path.size());
    vector<int> idx(n,-1),ed(m+1),pt(m+1),left(n,m),right(n,-1);
    for(int j=0;j<m;++j){
        int v=path[j];assert(idx[v]<0);idx[v]=j;
        if(j)assert(find(g[v].begin(),g[v].end(),path[j-1])!=g[v].end());
    }
    auto cover=[&](int i,int j){
        assert(0<=i&&i<j&&j<m);
        ++ed[i];--ed[j];
        ++pt[i+1];--pt[j];
    };
    UF rest(n);
    for(int a=0;a<n;a++)if(idx[a]<0)
        for(int b:g[a])if(idx[b]<0&&a<b)rest.join(a,b);
    for(int i=0;i<m;i++){
        for(int v:g[path[i]]){
            if(idx[v]<0){
                int k=rest.find(v);
                left[k]=min(left[k],i);right[k]=max(right[k],i);
            }else if(idx[v]>i+1)cover(i,idx[v]);
        }
    }
    for(int k=0;k<n;k++)if(left[k]<right[k])cover(left[k],right[k]);
    Required ans;
    int edges=0,points=0;
    for(int i=0;i<m;++i){
        edges+=ed[i];points+=pt[i];
        assert(edges>=0&&points>=0);
        if(!edges&&i<m-1)ans.edges.emplace_back(path[i],path[i+1]);
        if(!points&&i>0&&i<m-1)ans.sites.push_back(path[i]);
    }
    return ans;
}
bool possible(const Graph& g,int S,int F,int ban,Edge absent){
    vector<char> seen(g.size());
    vector<int> q{S};seen[S]=1;
    for(size_t k=0;k<q.size();k++){
        int a=q[k];
        for(int b:g[a]){
            if(!seen[b]&&b!=ban&&absent!=Edge(a,b)&&absent!=Edge(b,a)){
                if(b==F)return true;
                q.push_back(b);seen[b]=1;
            }
        }
    }
    return false;
}
void toy(){
    // Test every connected simple graph on five vertices, all source/sink deletions
    // along one BFS path. An edge outside this path cannot be mandatory.
    int tests=0;
    for(int mask=0;mask<(1<<10);++mask){
        Graph g(5);
        int k=0;
        for(int a=0;a<5;++a)for(int b=a+1;b<5;b++)if(mask&(1<<(k++))){
            g[a].push_back(b);g[b].push_back(a);
        }
        vector<int> q{0},from(5,-1);from[0]=0;
        for(size_t i=0;i<q.size();i++)for(int b:g[q[i]])if(from[b]<0)from[b]=q[i],q.push_back(b);
        if(q.size()!=5)continue;
        vector<int> path{4};
        while(path.back()!=0)path.push_back(from[path.back()]);
        reverse(path.begin(),path.end());
        Required truth;
        for(size_t i=1;i<path.size();i++){
            Edge e(path[i-1],path[i]);
            if(!possible(g,0,4,-1,e))truth.edges.push_back(e);
            if(i+1<path.size()&&!possible(g,0,4,path[i],{-1,-1}))truth.sites.push_back(path[i]);
        }
        for(auto a:{lowlinks(g,0,4),bypass(g,path)})assert(a.edges==truth.edges&&a.sites==truth.sites);
        ++tests;
    }
    assert(tests==728);
    cout<<"connected_five_vertex_tests "<<tests<<'\n';
}
void filtration(const Graph& g,const vector<u64>& pts,const vector<int>& starts){
    const int n=int(pts.size());
    vector<vector<int>> added(W+1);
    for(int i=0;i<n;i++)added.at(shell(pts[i])).push_back(i);
    UF uf(n);
    vector<unsigned char> active(n);
    int joined=-1,last=0,total=0;
    ofstream o("component-widths.tsv");
    o<<"width\tgroups_of_starts\tactive_vertices\treached_vertices\tfinishing_primes\n";
    for(int w=0;w<=W;w++){
        for(int i:added[w]){
            active[i]=1;total++;
            for(int j:g[i])if(j<n&&active[j])uf.join(i,j);
        }
        if(w<6)continue;
        set<int> groups;
        for(int s:starts){assert(active[s]);groups.insert(uf.find(s));}
        int size=0;
        for(int h:groups)size-=uf.d[h];
        if(groups.size()==1&&joined<0)joined=w;
        if(w<13)continue;
        set<int> ok;
        int finish=0;
        for(int j=w-6;j<=w;j++)for(int i:added[j])if(norm2(pts[i])>=sq(R+w-6)){
            int root=uf.find(i);
            if(groups.count(root)){
                ++finish;ok.insert(root);
            }
        }
        assert(ok==groups);
        assert(!last||int(groups.size())<=last);
        last=int(groups.size());
        o<<w<<'\t'<<groups.size()<<'\t'<<total<<'\t'<<size<<'\t'<<finish<<'\n';
    }
    o.close();assert(o&&last==1&&total==n&&joined>=6);
    cout<<"all_starts_joined_width "<<joined<<'\n';
}
int main(int argc,char**argv){
    assert(argc==3);toy();
    ifstream in(argv[1],ios::binary);
    vector<u64> p;
    unsigned char b[8];
    while(in.read(reinterpret_cast<char*>(b),8)){
        u64 w=0;
        for(int j=7;j>=0;j--)w=(w<<8)+b[j];
        assert((p.empty()||w>p.back())&&x(w)>6&&y(w)-x(w)>12&&norm2(w)%2);
        assert(sq(R)<=norm2(w)&&norm2(w)<=sq(R+W));
        p.push_back(w);
    }
    assert(in.eof()&&in.gcount()==0&&p.size()==1035893);
    int n=int(p.size()),S=n,F=-1;
    Graph g(n+1);
    unordered_map<u64,int> ids;ids.reserve(2*n);
    int edges=0;
    auto add=[&](int a,int v){
        g[a].push_back(v);g[v].push_back(a);edges++;
    };
    for(int i=0;i<n;i++){
        int a=x(p[i]),c=y(p[i]);
        for(int dx=-6;dx<=0;dx++)for(int dy=-6;dy<=6;dy++){
            if((!dx&&dy>=0)||dx*dx+dy*dy>36||(dx+dy)%2)continue;
            auto it=ids.find(key(a+dx,c+dy));
            if(it!=ids.end())add(i,it->second);
        }
        ids.emplace(p[i],i);
        if(norm2(p[i])<=sq(R+6))add(S,i);
        if(norm2(p[i])>=sq(R+W-6)){assert(F==-1);F=i;}
    }
    assert(F>=0&&g[S].size()==51&&g[F].size()==1);
    cout<<"vertices "<<n<<"\nedges "<<edges-int(g[S].size())<<"\n";
    vector<int> gpu{S};
    int a,c;
    ifstream file(argv[2]);
    while(file>>a>>c)gpu.push_back(ids.at(key(a,c)));
    assert(file.eof()&&gpu.size()==10334&&gpu.back()==F);
    vector<int> q{S},par(n+1,-1);
    par[S]=S;
    for(size_t i=0;i<q.size();i++)for(int j:g[q[i]])if(par[j]<0){
        par[j]=q[i];q.push_back(j);
    }
    assert(int(q.size())==n+1);
    vector<int> shortpath{F};
    while(shortpath.back()!=S)shortpath.push_back(par[shortpath.back()]);
    reverse(shortpath.begin(),shortpath.end());
    assert(shortpath.size()==9094);
    auto required=lowlinks(g,S,F);
    for(auto& path:{gpu,shortpath}){
        auto second=bypass(g,path);
        assert(required.edges==second.edges&&required.sites==second.sites);
    }
    assert(!required.edges.empty()&&required.edges.back().second==F);
    ofstream out("required-edges.tsv"),pv("required-interior.tsv");
    out<<"a\tb\tc\td\tsquared_length\n";
    pv<<"x\ty\n";
    for(auto [i,j]:required.edges){
        assert(i!=S&&j!=S);
        int a=x(p[i]),b=y(p[i]),c=x(p[j]),d=y(p[j]);
        out<<a<<'\t'<<b<<'\t'<<c<<'\t'<<d<<'\t'<<(a-c)*(a-c)+(b-d)*(b-d)<<'\n';
    }
    for(int i:required.sites)pv<<x(p[i])<<'\t'<<y(p[i])<<'\n';
    out.close();pv.close();assert(out&&pv);
    cout<<"shortest_jumps "<<shortpath.size()-2<<"\nmandatory_jumps "<<required.edges.size()
        <<"\nmandatory_primes_except_finish "<<required.sites.size()<<'\n';
    for(size_t i:{size_t(0),required.edges.size()/2,required.edges.size()-1}){
        assert(!possible(g,S,F,-1,required.edges[i]));
    }
    int detours=0;
    set<Edge> cut(required.edges.begin(),required.edges.end());
    for(size_t i=2;i<gpu.size()&&detours<3;i+=101){
        Edge e(gpu[i-1],gpu[i]);
        if(!cut.count(e)){assert(possible(g,S,F,-1,e));detours++;}
    }
    assert(detours==3);cout<<"deletion_checks 6\n";
    filtration(g,p,g[S]);
}
