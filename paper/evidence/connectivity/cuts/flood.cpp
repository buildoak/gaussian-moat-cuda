// Slow cross-check. Rebuild the graph from the site set, delete one proposed
// object per trial, and search again from all 51 inner sites, without contractions.
#ifdef NDEBUG
#error Assertions required
#endif
#include <algorithm>
#include <cassert>
#include <cstdint>
#include <cstdio>
#include <fstream>
#include <iostream>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>
using namespace std;
using U=uint64_t;
U norm(int a,int b){return U(a)*a+U(b)*b;}
U key(int a,int b){return U(a)<<32|U(b);}
int main(int argc,char**argv){
    assert(argc==3);
    ifstream fin(argv[1],ios::binary);
    vector<U> radius;
    vector<int> start;
    unordered_map<U,int> idx;
    vector<pair<int,int>> edges;
    int finish=-1;
    U z=0,last=0;
    while(fin.read(reinterpret_cast<char*>(&z),sizeof(z))){
        int x=z>>32,y=z&0xffffffffu;
        assert(z>last&&x>6&&x<y-12);
        last=z;
        int i=int(radius.size());
        U r=norm(x,y);
        assert(r>=norm(80000000,0)&&r<=norm(80015787,0));
        radius.push_back(r);
        if(r<=norm(80000006,0))start.push_back(i);
        if(r>=norm(80015781,0)){assert(finish==-1);finish=i;}
        for(int a=-6;a<=0;++a)for(int b=-6;b<=6;++b){
            if((a==0&&b>=0)||a*a+b*b>36)continue;
            auto h=idx.find(key(x+a,y+b));
            if(h!=idx.end())edges.push_back({i,h->second});
        }
        assert(idx.emplace(z,i).second);
    }
    int n=int(radius.size());
    assert(fin.eof()&&!fin.gcount()&&n==1035893&&edges.size()==2162103&&start.size()==51&&finish>=0);
    vector<int> begin(n+1),ad(2*edges.size());
    for(auto [i,j]:edges){++begin[i+1];++begin[j+1];}
    for(int i=0;i<n;++i)begin[i+1]+=begin[i];
    vector<int> next=begin;
    for(auto [i,j]:edges){ad[next[i]++]=j;ad[next[j]++]=i;}
    ifstream input(argv[2]);string header;
    assert(getline(input,header));
    int rank,x,y,t,w,count=0,cuts=0,sites=0;
    string tag,c,d;
    U target;
    vector<int> seen(n),q(n);
    cout<<"kind\trank\taccessible\tmax_squared_without\n";
    while(input>>tag>>rank>>x>>y>>c>>d>>target>>w>>t){
        int a=idx.at(key(x,y));
        int b=-1;
        if(tag=="jump"){
            assert(rank==++cuts);
            b=idx.at(key(stoi(c),stoi(d)));
            assert(find(ad.begin()+begin[a],ad.begin()+begin[a+1],b)!=ad.begin()+begin[a+1]);
        }else assert(tag=="prime"&&c=="-"&&d=="-"&&rank==++sites);
        ++count;
        U best=0;
        if(b==-1)seen[a]=count;
        int end=0;
        for(int s:start)if(seen[s]!=count){seen[s]=count;q[end++]=s;}
        for(int i=0;i<end;++i){
            int u=q[i];
            best=max(best,radius[u]);
            for(int j=begin[u];j<begin[u+1];++j){
                int v=ad[j];
                if(seen[v]==count||(u==a&&v==b)||(u==b&&v==a))continue;
                seen[v]=count;
                q[end++]=v;
            }
        }
        assert((a==finish||seen[finish]!=count)&&best==target);
        assert(norm(80000000+w-6,0)<=best&&best<norm(80000000+w-5,0));
        cout<<tag<<'\t'<<rank<<'\t'<<end<<'\t'<<best<<'\n';
        if(count%250==0)cerr<<"validated "<<count<<'\n';
    }
    assert(input.eof()&&cuts==811&&sites==1612);
    cerr<<"FLOOD_PASS "<<cuts<<' '<<sites<<'\n';
}
