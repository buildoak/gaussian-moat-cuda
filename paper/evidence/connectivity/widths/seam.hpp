// Included inside namespace direct after the graph types. A receipt preserves
// all candidate sites in both six-column cuts, their component labels and each
// such component's maximum and inner mark. The best for sealed components is
// already in Stats. The format carries a SHA-256 integrity check, no signature.
namespace seam {
constexpr std::size_t file_limit=64u*1024u*1024u;
static std::string header() {
    const std::string src=DIRECT_SOURCE_SHA;
    require(src.size()==64,"use build.sh for source-bound checkpoint support");
    return "GMSTR001"+src;
}
struct Writer {
    std::vector<u8> bytes;
    void fixed(u64 x,unsigned n=8) {
        for (unsigned i=0;i<n;++i) { bytes.push_back(u8(x));x>>=8; }
    }
    void word(u32 x) {fixed(x,4);}
    void point(Point p) {word(p.x);word(p.y);}
    void large(wide x) {fixed(u64(x));fixed(u64(x>>64));}
    void var(u32 x) {
        while (x>=128) {bytes.push_back(u8(x)|0x80);x>>=7;}
        bytes.push_back(u8(x));
    }
    void cut(const Cut& cols) {
        for (const auto& col : cols) {
            word(u32(col.hits.size()));
            u32 prev=0;
            for (const auto& h : col.hits) {
                var(h.y-prev); var(h.id); prev=h.y;
            }
        }
    }
};
struct Reader {
    std::vector<u8> bytes;
    std::size_t pos=0;
    u8 byte() {
        if (pos>=bytes.size()) throw std::runtime_error("truncated receipt");
        return bytes[pos++];
    }
    u64 fixed(unsigned n=8) {
        u64 x=0;
        for (unsigned i=0;i<n;++i) x|=u64(byte())<<(8*i);
        return x;
    }
    u32 word() {return u32(fixed(4));}
    wide large() {const wide lo=fixed();return lo|(wide(fixed())<<64);}
    Point point() {return {word(),word()};}
    u32 var() {
        u32 x=0;
        for (unsigned i=0; i<=4; ++i) {
            const u8 b=byte();
            if ((i==4 && b>=16) || (i>0 && b==0)) break;
            x|=u32(b&127)<<(i*7);
            if (b<128) return x;
        }
        throw std::runtime_error("invalid receipt varint");
    }
    void cut(Cut& cols,u32 first,u32 max_y,u32 max_len,u32 roots) {
        for (Column& col : cols) {
            col.x=first++;
            const u32 n=word();
            require(n<=max_len && 2ULL*n<=bytes.size()-pos,"bad cut count");
            col.hits.reserve(n);
            u32 y=0;
            for (u32 j=0;j<n;++j) {
                const u32 d=var(),id=var();
                if (!d || d>max_y-y || id>=roots) throw std::runtime_error("bad cut entry");
                y+=d;
                col.hits.push_back({y,id});
            }
        }
    }
};

static void publish(const std::string& path,const std::vector<u8>& bytes) {
    // Keep interrupted files distinguishable, and reject duplicate output.
    const std::string tmp=path+".part";
    const int fd=::open(tmp.c_str(),O_CREAT|O_EXCL|O_WRONLY,0600);
    require(fd>=0,"cannot create fresh partial receipt "+tmp);
    bool ok=(::access(path.c_str(),F_OK)!=0 && errno==ENOENT);
    std::size_t off=0;
    while (ok && off<bytes.size()) {
        const auto sent=::write(fd,bytes.data()+off,bytes.size()-off);
        if (sent<0 && errno==EINTR) continue;
        if (sent<=0) ok=false;
        else off+=std::size_t(sent);
    }
    if (ok && ::fsync(fd)!=0) ok=false;
    if (::close(fd)!=0) ok=false;
    if (!ok || ::rename(tmp.c_str(),path.c_str())!=0) {
        std::remove(tmp.c_str());
        throw std::runtime_error("could not publish fresh receipt "+path);
    }
}
static void save(const Config& c,const Accumulator& a) {
    require(a.keep_left && a.end==c.end,"incomplete accumulator");
    Writer w;
    for (char z : header()) w.bytes.push_back(u8(z));
    for (u32 x : {k_sq,c.inner,c.outer,c.cutoff,c.begin,c.end}) w.word(x);
    const auto& s=a.total;
    for (u64 x : {s.lattice,s.odd,s.tested,s.axis,s.diagonal,s.vertices,s.inner,
                  s.outer,s.edges,s.unions,s.moment}) w.fixed(x);
    w.large(s.sum_x); w.large(s.sum_y); w.point(s.best);
    w.fixed(s.mr7);
    w.word(u32(s.closed.size()));
    for(const auto& [r,b]:s.closed) {w.word(r); w.fixed(b.components); w.fixed(b.starts); w.fixed(b.largest);}
    w.word(u32(a.boundary.size()));
    for (const auto& r : a.boundary) {w.point(r.far);w.fixed(r.inner);}
    w.cut(a.left); w.cut(a.right);
    require(w.bytes.size()+32<=file_limit,"oversized receipt");
    const auto hash=seam_hash::digest(w.bytes);
    w.bytes.insert(w.bytes.end(),hash.begin(),hash.end());
    publish(c.save,w.bytes);
}
static Reader open_verified(const std::string& path) {
    std::ifstream in(path,std::ios::binary|std::ios::ate);
    require(bool(in),"cannot open receipt "+path);
    const auto len=in.tellg();
    require(len>=std::streampos(32) && len<=std::streampos(file_limit),"receipt size invalid");
    Reader r;
    r.bytes.resize(std::size_t(len));
    in.seekg(0);
    in.read(reinterpret_cast<char*>(r.bytes.data()),std::streamsize(r.bytes.size()));
    require(bool(in) && in.peek()==std::char_traits<char>::eof(),"receipt changed during read");
    seam_hash::Digest expected{};
    std::copy(r.bytes.end()-32,r.bytes.end(),expected.begin());
    r.bytes.resize(r.bytes.size()-32);
    require(seam_hash::digest(r.bytes)==expected,"receipt SHA-256 mismatch "+path);
    for (char z : header()) require(r.byte()==u8(z),"receipt version or source mismatch");
    return r;
}

// Independent disk-difference census for the chunk. Move the upper ordinate
// down monotonically, instead of using the sweep's two root calls per column.
static std::pair<u64,u64> census(u64 bound,u32 x0,u32 x1) {
    u64 sites=0,odd=0;
    if (2*sq(x0)>bound) return {0,0};
    u32 y=isqrt(bound-sq(x0));
    for (u32 x=x0;x<x1 && 2*sq(x)<=bound;++x) {
        while (sq(x)+sq(y)>bound) --y;
        const u32 len=y-x+1;
        sites+=len;
        if (x) odd+=len/2;
    }
    return {sites,odd};
}
static bool same(Point p,Point q) {return p.x==q.x && p.y==q.y;}
static bool dominates(Point best,Point other) {
    Point copy=best;
    extend(copy,other);
    return same(copy,best);
}
static void validate_piece(const Config& c,const Sieve& sieve,const Piece& p,
                           u32 x0,u32 x1) {
    const auto& s=p.s;
    const auto low=census(sq(c.inner)-1,x0,x1), high=census(sq(c.outer),x0,x1);
    require(s.lattice==high.first-low.first && s.odd==high.second-low.second,
            "receipt disk census mismatch");
    require(s.tested<=s.odd && s.axis<=c.outer-c.inner+1 && s.diagonal<=1 &&
            s.vertices<=s.axis+s.diagonal+s.tested && s.inner<=s.vertices &&
            s.outer<=s.vertices && s.unions<=s.vertices && s.unions<=s.edges &&
            s.edges<=64*s.vertices && (!s.vertices || s.unions<s.vertices) &&
            s.sum_x<=wide(s.vertices)*c.outer && s.sum_y<=wide(s.vertices)*c.outer &&
            p.boundary.size()<=s.vertices-s.unions,
            "receipt aggregate fields invalid");
    auto valid=[&](Point v) {
        const u64 m=v.norm();
        if (v.x<x0 || v.x>=x1 || v.y<v.x || v.y>c.outer ||
            m<sq(c.inner) || m>sq(c.outer)) return false;
        if (!v.x) return sieve.axis_prime(v.y);
        if (v.x==v.y) return v.x==1;
        if (!(m&1)) return false;
        for (u32 d : sieve.primes) {
            if (d>c.divisor_limit()) break;
            if (m%d==0) return false;
        }
        bool ok=false;
        fermat_batch<1>(&m,&ok);
        return ok && Strong7(m).prime();
    };
    require(s.inner ? valid(s.best) : same(s.best,{}),"invalid receipt maximum");
    const u64 in=inner_limit(c.inner);
    for (const auto& root : p.boundary) {
        require(valid(root.far),"root maximum fails site predicate");
        require((root.inner || root.far.norm()>in) &&
                (!root.inner || dominates(s.best,root.far)),"inconsistent marked maximum");
    }

    // Re-sieve both exterior strips, verify every site and every forced
    // connection within their union. Interior equivalences remain a claim
    // of the chunk execution, and require a full rerun to verify independently.
    Worker worker(c,sieve);
    Stats local;
    std::vector<const Column*> seen;
    std::vector<Column> cols;
    std::vector<u32> owner;
    u32 labels=0;
    for (const Cut* side : {&p.left,&p.right}) for (const Column& col : *side) {
        const auto prev=std::find_if(seen.begin(),seen.end(),[&](const Column* a){return col.x==a->x;});
        if (prev!=seen.end()) {
            const auto& hits=(*prev)->hits;
            require(hits.size()==col.hits.size() &&
                    std::equal(hits.begin(),hits.end(),col.hits.begin(),[](Hit a,Hit b) {
                        return a.y==b.y && a.id==b.id;
                    }),"overlapping cuts disagree");
            continue;
        }
        Column regen;
        regen.x=col.x;
        worker.scan(regen,local);
        require(regen.hits.size()==col.hits.size(),"cut misses a regenerated point");
        for (std::size_t i=0;i<col.hits.size();++i) {
            const auto h=col.hits[i];
            const auto& root=p.boundary[h.id];
            const Point v{col.x,h.y};
            if (h.y!=regen.hits[i].y || h.id>labels ||
                (!root.inner && v.norm()<=in) || !dominates(root.far,v))
                throw std::runtime_error("cut site or root metadata invalid");
            labels+=u32(h.id==labels);
            owner.push_back(h.id);
        }
        for (const auto& prior : cols) worker.f.between(prior,regen,local);
        seen.push_back(&col);
        cols.push_back(std::move(regen));
    }
    require(labels==p.boundary.size() && owner.size()==worker.f.nodes.size() &&
            s.axis==local.axis && s.diagonal==local.diagonal &&
            s.vertices>=local.vertices && s.edges>=local.edges && s.unions>=local.unions &&
            s.inner>=local.inner && s.outer>=local.outer && s.tested>=local.tested,
            "cut census disagrees with aggregate");
    for (u32 i=0; i<owner.size(); ++i)
        if (owner[i]!=owner[worker.f.find(i)])
            throw std::runtime_error("receipt cuts split an explicit edge");
}
static Piece load(const std::string& path,const Config& c,const Sieve& sieve,u32 expected) {
    Reader r=open_verified(path);
    require(r.word()==k_sq && r.word()==c.inner && r.word()==c.outer && r.word()==c.cutoff,
            "receipt parameters disagree with request");
    const u32 x0=r.word(), x1=r.word();
    require(x0==expected && x0<x1 && x1<=c.end && x1-x0>=reach,
            "gap, duplicate, overlap or out-of-order receipt");
    Piece p{};
    auto& s=p.s;
    for (auto* field : {&s.lattice,&s.odd,&s.tested,&s.axis,&s.diagonal,&s.vertices,
                        &s.inner,&s.outer,&s.edges,&s.unions,&s.moment}) *field=r.fixed();
    s.sum_x=r.large(); s.sum_y=r.large(); s.best=r.point();
    s.mr7=r.fixed();
    require(s.mr7<=s.tested && s.mr7+s.axis+s.diagonal>=s.vertices,"strong tests mismatch");
    const u32 count=r.word();
    require(count<=c.outer-c.inner+1,"too many bins");
    u64 owner_starts=0;
    for(u32 i=0;i<count;++i) {
        const u32 rad=r.word();
        const Bin b{r.fixed(),r.fixed(),r.fixed()};
        require(c.inner<=rad && rad<=c.outer && b.components>0 && b.components<=b.starts &&
                b.largest>0 && b.largest<=b.starts && b.starts<=s.inner &&
                s.closed.emplace(rad,b).second,"bad closed bin");
        owner_starts+=b.starts;
    }
    const u32 roots=r.word(), max_len=2*(c.outer-c.inner)+2;
    require(roots<=2*reach*max_len && 16ULL*roots<=r.bytes.size()-r.pos,"bad root count");
    p.boundary.reserve(roots);
    for (u32 j=0; j<roots; ++j) {
        const auto far=r.point();
        const auto inner=r.fixed();
        require(inner<=s.inner,"bad root multiplicity");
        owner_starts+=inner;
        p.boundary.push_back({far,inner});
    }
    require(owner_starts==s.inner,"bad starting prime total");
    r.cut(p.left,x0,c.outer,max_len,roots);
    r.cut(p.right,x1-reach,c.outer,max_len,roots);
    require(r.pos==r.bytes.size(),"trailing receipt data");
    validate_piece(c,sieve,p,x0,x1);
    return p;
}
} // namespace seam
