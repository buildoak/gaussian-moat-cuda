// Work in the first octant. The only input taken from the preprint is a tip.
// Write *outgoing* jumps. Each file starts with a line "x y\n" for its
// innermost prime, then one byte for each jump.
#define MOAT_SEARCH_ONLY
#include "../direct-walk/reverse36.cpp"
#include "../direct-annulus/sha256.hpp"
#include <fstream>
#include <string>

static bool same(Point a, Point b) {return a.a==b.a && a.b==b.b;}
struct Trip {
    Point end;
    int k, m, base, ceiling;
    bool inside(Point q) const {
        return q.a>=0 && q.a<=q.b && q.b<=ceiling && q.norm()<=end.norm();
    }
    char pack(Point d) const {
        require(d.norm() && d.norm()<=u64(k), "invalid jump");
        return char(base*(d.a+m)+d.b+m);
    }
    Point unpack(char raw) const {
        const int j=static_cast<unsigned char>(raw);
        const Point d{j/base-m,j%base-m};
        require(pack(d)==raw,"bad track");
        return d;
    }
};

// Use the submitted track only to select squares. A false positive in
// the screen is harmless if the chosen walk passes the exact retest.
static void restrict_to(Corridor& c, const char* file, Point tip, const Trip& trip){
    std::ifstream in(file,std::ios::binary);
    require(bool(in), "need a track, one byte per jump");
    Point p{1,1};
    c.mark(p);
    char ch;
    while(in.get(ch)) {
        p=p+trip.unpack(ch);
        require(trip.inside(p),"track outside disk");
        c.mark(p);
    }
    require(in.eof() && !in.bad() && same(p,tip),"track misses endpoint");
    std::cerr<<"squares="<<c.cells.size()<<" side="<<c.side<<'\n';
}

int main(int argc,char** argv) {
    try {
        require(argc==6 || argc==8, "usage: origin K X Y INNER MEMORY_MiB [SIDE TRACK]");
        const int k=number(argv[1]);
        require(k==34 || k==36,"use 34 or 36");
        const Trip trip=k==34 ? Trip{{3587889,24023000},34,5,11,24289452}
                              : Trip{{33129139,58086090},36,6,13,66869528};
        const Point start{number(argv[2]),number(argv[3])};
        const int inner=number(argv[4]), cap=number(argv[5]);
        const int side=argc==8 ? number(argv[6]) : 0;
        require(trip.inside(start) && start.norm()%2 && gaussian(start), "need an odd tip");
        require(inner<trip.ceiling && !within(start.norm(),sq(inner),k), "start too close");
        require(inner || (start-Point{1,1}).norm()>u64(k), "within a jump of the start");
        require(cap>=32,"need at least 32 MiB");
        require(argc==6 || (inner==0 && side>=128 && side<=8192 && side%128==0),
                "use a whole track and a side divisible by 128");
        Corridor region{side,{}};
        if(side) restrict_to(region,argv[7],start,trip);
        // The upper limit is the ORIGINAL tip even for a later leg.
        // Backtracking may need to go farther out than our new start.
        for(bool screen=true;;screen=false) {
            Search s(k,inner,trip.end.norm(),cap,0,!side,screen,side ? &region : nullptr);
            Node hit=s.run(start);
            const Point first=inner ? hit.p : Point{1,1};
            Point p=first;
            std::string jumps;
            bool initial=true;
            bool rejected_previous=false;
            unsigned failed=0;
            s.outward(hit,[&](Point q){
                require(trip.inside(q),"out of range in trace");
                if(!initial || !inner)jumps.push_back(trip.pack(q-p));
                if(rejected_previous && failed<=10)
                    std::cerr<<"Next landing "<<q.a<<','<<q.b<<'\n';
                rejected_previous=screen && !gaussian(q);
                if(rejected_previous){
                    if(++failed<=10)std::cerr<<"Rejected at "<<jumps.size()
                        <<" after "<<p.a<<','<<p.b<<" landing="<<q.a<<','<<q.b
                        <<" norm="<<q.norm()<<'\n';
                }
                initial=false;
                p=q;
            });
            require(!initial && same(start,p),"wrong final point");
            if(failed){
                std::cerr<<failed<<" composite landing"<<(failed==1?"":"s")<<" in "<<jumps.size()
                         <<" jumps. Repeating with full tests.\n";
                // For comparison with the corrected walk. Only a digest goes
                // into the log. No rejected proposal goes to standard output.
                constexpr char digits[]="0123456789abcdef";
                const auto hash=seam_hash::digest({jumps.begin(),jumps.end()});
                std::cerr<<"Rejected jump bytes SHA-256 ";
                for(auto u:hash) std::cerr<<digits[u>>4]<<digits[u&15];
                std::cerr<<'\n';
                continue;
            }
            std::cout<<first.a<<' '<<first.b<<'\n';
            std::cout.write(jumps.data(),std::streamsize(jumps.size()));
            std::cout.flush();
            require(bool(std::cout),"write error");
            std::cerr<<"first="<<first.a<<','<<first.b<<" jumps="<<jumps.size()<<'\n';
            return 0;
        }
    } catch (const std::exception& e) {
        std::cerr<<"NO CERTIFICATE: "<<e.what()<<'\n';
        return 1;
    }
}
