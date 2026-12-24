"""Compute a cut of size two at 14,209 through 15,636 without assuming unique boundaries."""
from pathlib import Path
import hashlib,sys,subprocess,json,os
assert __debug__ and sys.byteorder=='little'
cert,winner,runner=[Path(k).resolve() for k in sys.argv[1:]]
s=(cert/'necessary.cpp').read_bytes()
assert hashlib.sha256(s).hexdigest()=='077fdd8d1585f7de86f4ed86e8a7741dcf3250ee04e42ba98312713013d4f41e'
src=s.decode()
head=src.split('    vector<int> gpu{S};')[0]
head=head.replace('assert(argc==3);toy();','assert(argc==2);toy();')
begin=src.index('    vector<int> q{S},par(n+1')
s0=src[begin:src.index('    assert(shortpath.size()==9094);',begin)]
tail=r'''
    auto links=lowlinks(g,S,F);
    auto detours=bypass(g,shortpath);
    assert(!links.edges.empty()&&links.edges==detours.edges&&links.sites==detours.sites);
    for(auto [u,v]:links.edges)assert(u!=S&&v!=S);
    ofstream cut("candidates-"+to_string(W)+".tsv");
    cut<<"kind\trank\tx\ty\tother_x\tother_y\n";
    int pos=0;
    for(auto [u,v]:links.edges)cut<<"jump\t"<<++pos<<'\t'<<x(p[u])<<'\t'<<y(p[u])<<'\t'<<x(p[v])<<'\t'<<y(p[v])<<'\n';
    pos=0;
    for(int v:links.sites)cut<<"prime\t"<<++pos<<'\t'<<x(p[v])<<'\t'<<y(p[v])<<"\t-\t-\n";
    cut<<"prime\t"<<++pos<<'\t'<<x(p[F])<<'\t'<<y(p[F])<<"\t-\t-\n";
    cut.close();assert(cut);
    auto [a,vertex_b]=links.edges.front();
    auto bound=[&](int ban){
        vector<char> visit(n+1);
        vector<int> alive{S};visit[S]=1;
        u64 best=0;
        for(size_t i=0;i<alive.size();++i){
            int u=alive[i];
            for(int v:g[u]){
                if(visit[v]||v==ban)continue;
                if(ban<0&&((u==a&&v==vertex_b)||(u==vertex_b&&v==a)))continue;
                visit[v]=1;alive.push_back(v);best=max(best,norm2(p[v]));
            }
        }
        assert(!visit[F]&&best<sq(R+14209-6));
        return best;
    };
    u64 edge_limit=bound(-1),prime_limit=bound(vertex_b);
    cout<<"jump "<<x(p[a])<<' '<<y(p[a])<<' '<<x(p[vertex_b])<<' '<<y(p[vertex_b])
        <<"\nafter_jump_deletion "<<edge_limit<<"\nafter_head_deletion "<<prime_limit
        <<"\ncompulsory_jumps_to_last_finish "<<links.edges.size()
        <<"\ncompulsory_primes_including_finish "<<links.sites.size()+1<<"\n";
}
'''
for w,p,n,m,digest in [(15787,winner,1035893,51,'b545a01e36a128ac15236b1313a4b693e9a116a85b7246961e4b47f7d3207732'),
                        (15636,runner,1131609,152,None)]:
    if digest is None:digest=json.loads(p.with_name('second.json').read_bytes())['site_sha256']
    assert hashlib.sha256(p.read_bytes()).hexdigest()==digest
    label='width-'+str(w)
    txt=head.replace(' W=15787;',f' W={w};').replace('p.size()==1035893',f'p.size()=={n}')
    txt=txt.replace('g[S].size()==51&&g[F].size()==1',f'g[S].size()=={m}&&g[F].size()>=1')
    with Path(label+'.cpp').open('x') as file:file.write(txt+s0+tail)
    subprocess.run(['g++','-std=c++20','-Wall','-Wextra','-O3',label+'.cpp','-o',label],check=True,timeout=115)
    print(w,digest,flush=True)
    subprocess.run(['./'+label,p],timeout=170,check=True)
print('TWO_CUTS_PASS',flush=True)
