// These controls use only the C++ standard library. The reference builds
// one full dense disk and runs a breadth-first search for each component.
#include <array>
#include <iostream>
#include <stdexcept>
#include <vector>

#include "receipt.hpp"

namespace {
using namespace whole32;

unsigned rejected = 0, sweeps = 0;

template<class F> void reject(F f) {
    try { f(); }
    catch (const std::runtime_error&) { ++rejected; return; }
    throw std::runtime_error("corrupt input accepted");
}

Census brute(int radius) {
    const int top = radius * radius;
    std::vector<bool> prime(top+1,true);
    prime[0] = prime[1] = false;
    for (int p = 2; p <= radius; ++p)
        if (prime[p])
            for (int n = p*p; n <= top; n += p) prime[n] = false;

    const int stride = radius+1;
    std::vector<bool> member(stride*stride), visited(stride*stride);
    std::vector<int> start;
    Census out;
    for (int y = 0; y <= radius; ++y) {
        for (int x = 0; x <= y; ++x) {
            const int n = x*x+y*y;
            if (n > top) break;
            ++out.sites;
            if (!(x ? prime[n] : (y%4 == 3 && prime[y]))) continue;
            const int k = x + stride*y;
            start.push_back(k);
            member[k] = true;
            ++out.primes;
            out.axis += !x;
            out.diagonal += x == y;
            out.sum_x += x;
            out.sum_y += y;
            out.sum += n;
            out.moment += u64(x*x+1)*(y*y+1);
            const u64 gap = top+32-n;
            out.collar += top <= 32 || gap*gap <= 128u*u64(top);
        }
    }
    std::vector<int> queue;
    for (const int s : start) {
        if (visited[s]) continue;
        ++out.closed_groups;
        Group g;
        queue.clear();
        queue.push_back(s);
        visited[s] = true;
        for (std::size_t j = 0; j < queue.size(); ++j) {
            const int k = queue[j];
            const int x = k%stride, y = k/stride, n = x*x+y*y;
            ++g.size;
            g.sum += n;
            if (n <= 32) g.near |= 1u << (6*x+y);
            if (u64(n) > g.far.norm()) g.far = {u32(x),u32(y)};
            for (int a = std::max(0,x-5); a <= std::min(radius,x+5); ++a) {
                for (int b = std::max(a,y-5); b <= std::min(radius,y+5); ++b) {
                    const int target = a + stride*b;
                    if (!member[target] || target == k ||
                        (a-x)*(a-x)+(b-y)*(b-y) > 32) continue;
                    out.edges += target < k;
                    if (!visited[target]) {
                        queue.push_back(target);
                        visited[target] = true;
                    }
                }
            }
        }
        if (g.near & (1u<<7)) out.source = g;
    }
    out.unions = out.primes - out.closed_groups;
    out.closed_primes = out.primes;
    out.closed_sum = out.sum;
    return out;
}

Piece run(const Disk& d, u32 parts, bool save) {
    const auto plan = partition(d,parts);
    Scanner scanner(d);
    Sieve verifier(d.radius);
    Piece all;
    for (u32 i = 0; i < parts; ++i) {
        const auto s = plan[i];
        check(s.begin == all.strip.end && s.end > s.begin &&
              (parts == 1 || s.end-s.begin >= 10), "invalid partition");
        auto part = scanner.scan(s,[](u32,const Census&){});
        if (save) {
            const auto bytes = receipt::encode(d,parts,i,part);
            auto again = receipt::decode(bytes,d,parts,i,s,verifier);
            check(again.totals == part.totals && again.boundary == part.boundary &&
                  receipt::encode(d,parts,i,again) == bytes, "checkpoint round trip");
            part = std::move(again);
        }
        if (!i) all = std::move(part);
        else absorb(all,std::move(part));
    }
    complete(d,all);
    ++sweeps;
    return all;
}

void comparisons(u32 radius) {
    const Disk d(radius);
    const Census answer = brute(int(radius));
    check(run(d,1,false).totals == answer, "unsplit disk differs from direct search");
    check(run(d,1,true).totals == answer, "single checkpoint differs from direct search");
    for (u32 n : {2u,3u,7u,d.end/10}) {
        if (n > 1 && n <= d.end/10)
            check(run(d,n,true).totals == answer, "joined strips differ from direct search");
    }
    if (radius == 768 || radius == 1025) {
        // The isolated point (0,563) contributes to the whole disk only.
        check(answer.primes == answer.source.size + 1 &&
              answer.sum - answer.source.sum == 563u*563, "axis isolation check");
    }
}

// Exercise dense seam connectivity at the full radius without scanning the
// full graph. Both cuts are retained, with exactly ten x columns in total.
void distant() {
    Disk d(2823061);
    const auto plan = partition(d,64);
    check(plan.front().begin == 0 && plan.back().end == d.end, "partition endpoints");
    u64 sites = 0;
    for (u32 i=0; i<plan.size(); ++i) {
        check(plan[i].end - plan[i].begin >= 10 &&
              (!i || plan[i].begin == plan[i-1].end), "partition gap");
        sites += plan[i].sites;
    }
    check(sites == partition(d,1).front().sites, "partition area");
    // Choose a short column height to keep this test quick.
    const u32 x = d.end - 50000;
    Strip s{x,x+10,0};
    for (u32 a=x; a<s.end; ++a) s.sites += d.height(a);
    Scanner scanner(d);
    auto p = scanner.scan(s,[](u32,const Census&){});
    const auto bytes = receipt::encode(d,3,1,p);
    Sieve verifier(d.radius);
    const auto q = receipt::decode(bytes,d,3,1,s,verifier);
    check(q.totals == p.totals && p.boundary == q.boundary &&
          q.totals.sum > std::numeric_limits<u32>::max(), "high radius receipt");
}

void negative() {
    reject([] { Disk bad(1); });
    reject([] { Disk bad(radius_cap+1); });
    const Disk d(437);
    const auto plan = partition(d,3);
    reject([&] { partition(d,0); });
    reject([&] { partition(d,d.end/10+1); });
    Scanner scanner(d);
    Sieve verifier(d.radius);
    auto noop = [](u32,const Census&){};
    auto p = scanner.scan(plan[1],noop);
    auto prefix = scanner.scan(plan[0],noop);
    reject([&] { complete(d,prefix); });
    reject([&] { absorb(prefix,scanner.scan(plan[2],noop)); });
    reject([&] { absorb(prefix,prefix); });
    reject([&] { scanner.scan({10,12,3},noop); });
    reject([&] { scanner.scan({0,d.end+1,3},noop); });
    const auto bytes = receipt::encode(d,3,1,p);
    auto decode = [&](const receipt::Bytes& v) {
        receipt::decode(v,d,3,1,plan[1],verifier);
    };
    reject([&] { receipt::decode(bytes,d,3,0,plan[1],verifier); });
    reject([&] { receipt::decode(bytes,d,4,1,plan[1],verifier); });
    reject([&] { receipt::decode(bytes,Disk(438),3,1,plan[1],verifier); });
    reject([&] { auto bad=bytes; bad.pop_back(); decode(bad); });
    reject([&] { auto bad=bytes; bad.push_back(0); decode(bad); });
    for (std::size_t offset : {0,8,84,92,100,132,188,204,256,260}) {
        reject([&] { auto bad=bytes; bad.at(offset)^=1; decode(bad); });
    }
    reject([&] { auto g=p; ++g.totals.closed_groups; g.balance(); });
    reject([&] { auto g=p; ++g.totals.sum; g.balance(); });
    reject([&] { auto g=p; ++g.boundary.at(0).size; g.balance(); });
    reject([&] { auto g=p; g.boundary.at(0).near=seed; receipt::validate(d,g); });
    reject([&] { auto g=p; g.boundary.at(0).far={0,0}; receipt::validate(d,g); });
    reject([&] {
        Column a{1,{{1,0}}}, b{5,{{5,1}}};
        receipt::forced(a,b);  // exactly d² = 32
    });
    reject([&] {
        Column a{2,{{5,0},{10,1}}};
        receipt::forced(a,a);
    });
    reject([] {
        const receipt::Bytes malformed{128,0};
        receipt::Reader in{malformed};
        in.var(UINT32_MAX);
    });
    check(receipt::hex(seam_hash::digest({'a','b','c'})) ==
          "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
          "SHA-256 test vector");
}
}  // namespace

int main() {
    try {
        for (u32 r=2; r<=100; ++r) comparisons(r);
        for (u32 r : {121,145,193,255,256,257,478,512,563,567,568,768,1025})
            comparisons(r);
        distant();
        negative();
        std::cout << "PASS " << sweeps << " direct comparisons, high-radius cut, "
                  << rejected << " rejections\n";
        return 0;
    } catch (const std::exception& e) {
        std::cerr << "FAIL graph: " << e.what() << '\n';
        return 1;
    }
}
