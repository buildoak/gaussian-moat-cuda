// Sum of squared Gaussian radii in a closed octant.
// Independent of the plane sweep, the GPU and primality witness tables.
// Weighted version of paper/evidence/k32-coverage/prime-count.cpp.
#include <algorithm>
#include <charconv>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>
#include <system_error>
#include <type_traits>
#include <vector>

namespace {
using U = std::uint64_t;
using Wide = __uint128_t;
struct Residues {
    Wide a, b; // sums in classes 1 and 3 modulo 4
};

// Prefix of odd integers 3..n. 5 + 9 + ... + (4h+1) = h(2h+3).
// 3 + 7 + ... + (4j-1) = j(2j+1).
Residues odds(U n) {
    const Wide h = (n - 1) / 4, j = (n + 1) / 4;
    return {h * (2 * h + 3), j * (2 * j + 1)};
}

template <bool exchange>
void strike(Residues& dest, U p, Residues short_prefix, Residues before) {
    // Exactly those integers whose least prime factor is p. For each one
    // remove p times its remaining factor from the appropriate residue sum.
    Wide x = p * (short_prefix.a - before.a);
    Wide y = p * (short_prefix.b - before.b);
    dest.a -= exchange ? y : x;
    dest.b -= exchange ? x : y;
}

struct Total { Wide core, axis, off_axis; };
Total sums(U r) {
    if (r > 2823061) throw std::invalid_argument("radius outside the K32 experiment");
    if (r < 2) return {0,0,0};
    U n = r*r;
    std::vector<Residues> low(r+1), high(r);
    for (U a=1; a<=r; ++a) low[a] = odds(a);
    for (U i=1; i<r; ++i) high[i] = odds(n/i);
    Wide axis = 0;
    for (U p=3; p<=r; p+=2) {
        Residues before = low[p-1];
        if (low[p].a == before.a && low[p].b == before.b) continue;
        if (p%4 == 3) axis += p*p;
        const U end = std::min(n/(p*p), r-1), split = std::min(end, (r-1)/p);
        auto remove = [&](auto flip) {
            constexpr bool reverse = decltype(flip)::value;
            for (U i=1; i<=split; ++i)
                strike<reverse>(high[i], p, high[i*p], before);
            for (U i=split+1; i<=end; ++i)
                strike<reverse>(high[i], p, low[n/(i*p)], before);
            for (U a=r; a>=p*p; --a)
                strike<reverse>(low[a], p, low[a/p], before);
        };
        if (p%4 == 3) remove(std::true_type{});
        else remove(std::false_type{});
    }
    // (1,1), the axis primes and one point for each split prime.
    return {2, axis, high[1].a};
}

std::string decimal(Wide v) {
    std::string s;
    do {
        s.push_back(char('0'+v%10));
        v /= 10;
    } while (v);
    std::reverse(s.begin(),s.end());
    return s;
}

void test() {
    const U limit = 1536;
    std::vector<bool> prime(limit*limit+1,true);
    prime[0]=prime[1]=false;
    for (U p=2;p<=limit;++p) if (prime[p])
        for (U j=p*p;j<=limit*limit;j+=p) prime[j]=false;
    std::vector<U> values(limit*limit+1);
    for (U y=1; y<=limit; ++y)
        for (U x=0; x<=y && x*x+y*y<=limit*limit; ++x) {
            U v=x*x+y*y;
            if (!x ? prime[y] && y%4==3 : prime[v]) values[v]+=v;
        }
    U sum=0, next=0;
    for (U r=0; r<=limit; ++r) {
        while (next<=r*r) sum+=values[next++];
        auto a=sums(r);
        if (sum!=a.core+a.axis+a.off_axis)
            throw std::logic_error("mismatch at "+std::to_string(r));
    }
    if (decimal((Wide(1)<<96)+14)!="79228162514264337593543950350")
        throw std::logic_error("128-bit formatting");
}
}

int main(int argc, char** argv) {
    if (argc==1) {
        test();
        std::cout << "Checked every integer radius from 0 to 1536 by direct enumeration.\n";
        return 0;
    }
    for (int k=1;k<argc;++k) {
        std::string field=argv[k];
        U r{};
        auto [pos,ec]=std::from_chars(field.data(), field.data()+field.size(),r);
        if (ec!=std::errc{} || pos!=field.data()+field.size() || r>2823061) {
            std::cerr<<"Expected integer radii from 0 to 2823061.\n";
            return 2;
        }
        auto a=sums(r);
        std::cout<<r<<'\t'<<decimal(a.core)<<'\t'<<decimal(a.axis)<<'\t'
                 <<decimal(a.off_axis)<<'\t'<<decimal(a.core+a.axis+a.off_axis)<<'\n';
    }
}
