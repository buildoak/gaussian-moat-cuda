// Exact component counts as an annulus widens. Use the archived sieve, not its component reducer.
#ifdef NDEBUG
#error Assertions required
#endif
#define DIRECT_TESTING
#include "direct.cpp"
#include <cassert>
#include <atomic>
#include <cmath>
#include <tuple>
#include <string>
using namespace std;
using direct::u32;
using direct::u64;
using direct::sq;
using direct::Config;
constexpr u32 nil=UINT32_MAX;
constexpr int base_width=13;
struct Roll {
    u64 vertices=0,edges=0,accepted=0,boundary_edges=0;
    void add(const Roll&t) {
        vertices+=t.vertices; edges+=t.edges; accepted+=t.accepted; boundary_edges+=t.boundary_edges;
    }
};
struct Edge { u32 a,b; };
struct Contact { u32 y,id,w; };
struct Border { u32 x; vector<Contact> points; };
using Rim=array<Border,6>;
struct Tie { u32 a,b,w; };
struct Terminal { u32 starts,reach; };
struct Segment {
    Rim left,right;
    vector<Terminal> terminals;
    vector<Tie> ties;
};
struct Root {
    int parent;
    u32 mark,reach;
};
u32 top(vector<Root>&r,u32 i) {
    while(r[i].parent>=0) {
        int p=r[i].parent;
        if(r[p].parent>=0)r[i].parent=r[p].parent;
        i=p;
    }
    return i;
}
inline void linktree(Root &a,Root &b,int i){
    a.parent+=b.parent;
    b.parent=i;
    a.reach=max(a.reach,b.reach);
}
template<class Action>
inline void adjacent(const Border&a,const Border&b,Action act){
    const u32 dx=b.x-a.x;
    if(dx>6)return;
    constexpr u32 range[7]={6,5,5,5,4,3,0};
    u32 d=range[dx],lo=0;
    for(auto &p:b.points){
        while(lo<a.points.size() && a.points[lo].y+d<p.y)++lo;
        for(u32 j=lo;j<a.points.size() && a.points[j].y<=p.y+d;++j){
            const auto&q=a.points[j];
            if(dx||p.y>q.y)act(q.id,p.id,max(q.w,p.w));
        }
    }
}
struct Scan {
    direct::Worker gen;
    direct::Column col;
    direct::Stats stats;
    vector<Root> forest;
    array<Border,7> ring;
    vector<vector<Edge>> by_height;
    vector<Roll> total;
    Scan(const Config&c,const direct::Sieve&s):gen(c,s),by_height(c.outer-c.inner+1),total(by_height.size()){}
    void run(Segment&out,u32 begin,u32 end) {
        const u32 R=gen.c.inner;
        assert(begin+6<=end);
        forest.clear();
        for(u32 x=begin;x<end;++x){
            gen.f.nodes.clear();
            col.x=x; col.hits.clear();
            gen.scan(col,stats);
            auto& cur=ring[x%7];
            cur.x=x; cur.points.clear();
            bool left=x-begin<6, right=end-x<=6;
            for(auto p:col.hits){
                u64 n=sq(x)+sq(p.y);
                u32 floor=u32(sqrt(double(n)));
                while(sq(floor)>n)--floor;
                while(sq(floor+1)<=n)++floor;
                assert(floor>=R);
                u32 w=max(u32(base_width),floor-R+u32(n>sq(floor)));
                assert(w<by_height.size());
                ++total[w].vertices;
                assert(forest.size()<INT32_MAX);
                bool start=n<=sq(R+6);
                u32 mark=nil;
                if(left||right||start){
                    mark=out.terminals.size();
                    out.terminals.push_back({u32(start),0});
                }
                cur.points.push_back({p.y,u32(forest.size()),w});
                forest.push_back({-1,mark,floor-R+6});
            }
            auto boundary=[&](Border&to){
                to=cur;
                for(auto& p:to.points){
                    p.id=forest[p.id].mark;
                    assert(p.id!=nil);
                }
            };
            if(left)boundary(out.left[x-begin]);
            if(right)boundary(out.right[6-(end-x)]);
            for(u32 dx=0;dx<=min(6u,x-begin);++dx){
                adjacent(ring[(x-dx)%7],cur,[&](u32 i,u32 j,u32 w){by_height[w].push_back({i,j});});
            }
        }
        // Eliminate nonterminals. Every time two terminal-bearing classes meet, keep one tie.
        for(u32 w=base_width;w<by_height.size();++w){
            auto& events=by_height[w];
            total[w].edges+=events.size();
            u64 lost=0;
            for(auto e:events){
                u32 i=top(forest,e.a),j=top(forest,e.b);
                if(i==j)continue;
                if(forest[i].parent>forest[j].parent)swap(i,j);
                Root &a=forest[i],&b=forest[j];
                linktree(a,b,i);
                if(a.mark!=nil&&b.mark!=nil){
                    out.ties.push_back({a.mark,b.mark,w});
                } else {
                    ++lost;
                    if(a.mark==nil)a.mark=b.mark;
                }
            }
            total[w].accepted+=lost;
            events.clear();
        }
        u64 classes=0;
        for(auto &r:forest)if(r.parent<0 && r.mark!=nil){
            assert(!out.terminals[r.mark].reach);
            out.terminals[r.mark].reach=r.reach;
            ++classes;
        }
        assert(classes+out.ties.size()==out.terminals.size());
    }
};
struct Global {
    vector<Root> roots;
    vector<vector<Edge>> queue;
    vector<Roll> total;
    vector<map<pair<u32,u32>,u32>> changes;
    vector<map<u32,u32>> expiry;
    u64 cells=0,terminals=0,ties=0,inner=0;
    explicit Global(u32 w):queue(w+1),total(w+1),changes(w+1),expiry(w+7){}
    void take(const vector<Segment>& parts){
        for(auto&s:parts)terminals+=s.terminals.size();
        assert(terminals<INT32_MAX);
        roots.reserve(terminals);
        const Rim*prior=nullptr;
        u32 offset=0;
        for(auto&s:parts) {
            const u32 here=roots.size();
            for(auto t:s.terminals){
                roots.push_back({-1,t.starts,t.reach});
                inner+=t.starts;
            }
            for(auto t:s.ties)queue[t.w].push_back({t.a+here,t.b+here});
            ties+=s.ties.size();
            if(prior){
                assert((*prior)[5].x+1==s.left.front().x);
                for(auto&a:*prior)for(auto&b:s.left){
                    adjacent(a,b,[&](u32 i,u32 j,u32 w){
                        ++total[w].edges;
                        ++total[w].boundary_edges;
                        queue[w].push_back({offset+i,here+j});
                    });
                }
            }
            offset=here;prior=&s.right;
        }
    }
    void close() {
        for(u32 w=base_width;w<total.size();++w){
            for(auto e:queue[w]){
                u32 i=top(roots,e.a),j=top(roots,e.b);
                if(i==j)continue;
                if(roots[i].parent>roots[j].parent)swap(i,j);
                auto&a=roots[i];auto&b=roots[j];
                linktree(a,b,i);
                ++total[w].accepted;
                if(a.mark&&b.mark&&w>base_width)++changes[w][minmax(a.mark,b.mark)];
                a.mark+=b.mark;
            }
        }
        u64 starts=0;
        for(auto&r:roots)if(r.parent<0 && r.mark){
            assert(r.reach>=6&&r.reach<expiry.size());
            ++expiry[r.reach][r.mark];
            starts+=r.mark;
        }
        assert(starts==inner);
    }
    void save()const{
        ofstream counts("steps.tsv"),ends("expiry.tsv"),merges("merges.tsv");
        counts<<"width\tvertices\tedges\tcomponents\tboundary_edges\n";
        ends<<"last_width\tstarts\tnumber\n";
        merges<<"width\tfirst\tsecond\tnumber\n";
        Roll c;
        for(u32 w=base_width;w<total.size();++w){
            c.add(total[w]);assert(c.vertices>=c.accepted);
            counts<<w<<'\t'<<c.vertices<<'\t'<<c.edges<<'\t'<<c.vertices-c.accepted<<'\t'<<c.boundary_edges<<'\n';
            for(auto [p,n]:changes[w])merges<<w<<'\t'<<p.first<<'\t'<<p.second<<'\t'<<n<<'\n';
        }
        for(u32 w=6;w<expiry.size();++w)
            for(auto [m,n]:expiry[w])ends<<w<<'\t'<<m<<'\t'<<n<<'\n';
        counts.close();ends.close();merges.close();
        assert(counts&&ends&&merges);
        cout<<"CENSUS "<<c.vertices<<' '<<c.edges<<' '<<c.vertices-c.accepted<<' '<<inner<<"\n"
            <<"INTERFACE "<<terminals<<' '<<ties<<' '<<c.boundary_edges<<"\n";
    }
};
int main(int argc,char**argv) {
    assert(argc==7);
    Config c;
    c.inner=stoul(argv[1]);c.outer=c.inner+stoul(argv[2]);
    c.begin=stoul(argv[3]);c.end=stoul(argv[4]);if(!c.end)c.end=c.full_end();
    c.validate();assert(c.outer-c.inner<=8192);
    const u32 stride=stoul(argv[5]),jobs=stoul(argv[6]);
    assert(stride>=6 && stride<=16384 && jobs>=1 && jobs<=32);
    const u32 n=max(1u,(c.end-c.begin)/stride);
    direct::Sieve sieve(c);
    vector<Segment> parts(n);
    vector<thread> pool;
    auto started=direct::Clock::now();
    auto elapsed=[&](){return chrono::duration<double>(direct::Clock::now()-started).count();};
    mutex lock;
    atomic<u32> todo(0),done(0);
    Global result(c.outer-c.inner);
    u64 counter=0;
    for(u32 q=0;q<jobs;++q)pool.emplace_back([&](){
        Scan scan(c,sieve);
        for(;;){
            u32 i=todo++;
            if(i>=n)break;
            u32 lo=c.begin+u64(c.end-c.begin)*i/n;
            u32 hi=c.begin+u64(c.end-c.begin)*(i+1)/n;
            scan.run(parts[i],lo,hi);
            u32 count=++done;
            if(count%128==0||count==n){
                lock_guard<mutex> g(lock);
                cerr<<"REDUCED "<<count<<' '<<n<<' '<<elapsed()<<endl;
            }
        }
        lock_guard<mutex> g(lock);
        for(u32 w=base_width;w<result.total.size();++w){
            result.total[w].add(scan.total[w]);
        }
        counter+=scan.stats.vertices;
    });
    for(auto&t:pool)t.join();
    result.take(parts);
    result.close();
    u64 sum=0;for(auto&t:result.total)sum+=t.vertices;
    assert(sum==counter);
    result.save();
    cerr<<"FINISHED "<<elapsed()<<" s\n";
}
