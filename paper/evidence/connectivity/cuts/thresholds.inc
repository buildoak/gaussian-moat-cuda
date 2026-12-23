// For each compulsory object at the widest crossing, delete it and determine the
// largest squared radius still reachable from ANY start. A prefix maximum on the
// chain of pieces recovers these values for all the deletions at once.
    assert(cuts.size()==811 && common.size()==1613);
    vector<int> level(n+1,-1);
    level[e.f(S)]=0;
    int depth=0;
    for(auto [l,r]:cuts){
        assert(level[e.f(l)]==depth);
        level[e.f(r)]=++depth;
    }
    auto radius2=[&](int i){return sq(X[i])+sq(Y[i]);};
    vector<U> stopEdge(cuts.size()+1),stopSite(common.size());
    for(int i=0;i<n;++i){
        int block=level[e.f(i)];
        int first=label[i]>=0?label[i]:lo[v.f(i)];
        assert(block>=0&&first>=0);
        stopEdge.at(block)=max(stopEdge.at(block),radius2(i));
        stopSite.at(first)=max(stopSite.at(first),radius2(i));
    }
    for(auto p:{&stopEdge,&stopSite}){
        for(size_t j=1;j<p->size();++j)p->at(j)=max(p->at(j-1),p->at(j));
        assert(p->back()==radius2(finish));
        p->pop_back();
        assert(p->front()>=sq(L)&&p->back()<sq(H-6));
    }
    assert(stopSite.back()==stopEdge.back());
    // Independently flood the graph with just one forbidden item.
    auto reachable=[&](E forbidden,int banned){
        vector<char> found(n+1);
        vector<int> q{S};
        found[S]=true;
        U limit=0;
        for(size_t j=0;j<q.size();++j){
            int x=q[j];
            if(x!=S)limit=max(limit,radius2(x));
            for(int y:neighbors[x]){
                if(found[y]||y==banned)continue;
                if((x==forbidden.first&&y==forbidden.second)||(y==forbidden.first&&x==forbidden.second))continue;
                found[y]=true;
                q.push_back(y);
            }
        }
        assert(!found[finish]);
        return limit;
    };
    auto lastWidth=[&](U z){
        int lo=0,hi=H-L+1;
        while(hi-lo>1){
            int w=lo+(hi-lo)/2;
            if(z>=sq(L+w-6))lo=w;
            else hi=w;
        }
        assert(z>=sq(L+lo-6)&&z<sq(L+lo-5));
        return lo;
    };
    ofstream table("deletions.tsv");
    table<<"kind\trank\tx\ty\tother_x\tother_y\tmax_squared_without\tlast_width_without\tflood_checked\n";
    for(int type=0;type<2;++type){
        const auto& z=type?stopSite:stopEdge;
        vector<int> probe{0,int(z.size())-1};
        for(int j=1;j<5;++j)probe.push_back(j*z.size()/5);
        for(int w:{14000,15000,15500,15637,15700,15780,15782,15786}){
            int p=lower_bound(z.begin(),z.end(),sq(L+w-6))-z.begin();
            probe.push_back(p-1);probe.push_back(p);
        }
        int checked=0;
        for(int i=0;i<int(z.size());++i){
            int x=type?common[i+1]:cuts[i].first;
            bool test=find(probe.begin(),probe.end(),i)!=probe.end();
            if(test){
                U measured=type?reachable({-1,-1},x):reachable(cuts[i],-1);
                assert(z[i]==measured);
                ++checked;
            }
            table<<(type?"prime":"jump")<<'\t'<<i+1<<'\t'<<X[x]<<'\t'<<Y[x]<<'\t';
            if(type)table<<"-\t-";
            else table<<X[cuts[i].second]<<'\t'<<Y[cuts[i].second];
            table<<'\t'<<z[i]<<'\t'<<lastWidth(z[i])<<'\t'<<test<<'\n';
        }
        cout<<"explicit_deletions "<<(type?"prime ":"jump ")<<checked<<'\n';
    }
    table.close();assert(table);
    ofstream f("component-forced.tsv");
    f<<"width\tjumps\tprimes\n";
    for(int w=13;w<=H-L;++w){
        U a=sq(L+w-6);
        f<<w<<'\t'<<(lower_bound(stopEdge.begin(),stopEdge.end(),a)-stopEdge.begin())<<'\t'
         <<(lower_bound(stopSite.begin(),stopSite.end(),a)-stopSite.begin())<<'\n';
    }
    f.close();assert(f);
