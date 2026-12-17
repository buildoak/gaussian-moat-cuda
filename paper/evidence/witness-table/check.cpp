// Compile the actual device arithmetic as host C++ for comparison.
// The other implementation uses direct double-width products and division.
#include <algorithm>
#include <array>
#include <charconv>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <string>
#include <string_view>
#include <system_error>

#include "cuda_campaign/fj64_table.cuh"
#include "cuda_campaign/constants.cuh"

using U = std::uint64_t;
using W = unsigned __int128;
using Word = std::uint32_t;
static inline Word __umulhi(Word x, Word y) { return Word((U(x)*y)>>32); }
static inline U __umul64hi(U x, U y) { return U((W(x)*y)>>64); }
static inline int __ffsll(long long x) { return __builtin_ffsll(x); }
#define __device__
#define __constant__
#define __forceinline__ inline
#include "cuda_campaign/gpu_math.cuh"
#undef __device__
#undef __constant__
#undef __forceinline__

static void require(bool ok, const std::string& reason) {
    if (!ok) throw std::runtime_error(reason);
}

static U product(U x, U y, U n) { return U((W(x)*y)%n); }

static bool passes(U n, U a) {
    a %= n;
    if (!a) return true; // Same convention as the device routine.
    U e = n-1;
    int r = 0;
    while (!(e & 1)) {
        ++r;
        e >>= 1;
    }
    U x = 1;
    while (e) {
        if (e & 1) x = product(x, a, n);
        a = product(a, a, n);
        e >>= 1;
    }
    if (x == 1) return true;
    for (int i=0; i<r; ++i) {
        if (x == n-1) return true;
        if (i+1<r) x = product(x, x, n);
    }
    return false;
}

static Word index_of(U n) {
    // Only the hash wraps to 64 bits.
    U h = (n ^ (n>>32)) * U(0x045d9f3b3335b369);
    h = (h ^ (h>>32)) * U(0x03335b36945d9f3b);
    return Word((h ^ (h>>32)) % 262144);
}

struct Interval {
    U inner, outer;
    Word count=0, split=0, screened=0;
    void add(U n) {
        if (n < inner*inner || n > outer*outer) return;
        ++count;
        if (n%4 != 1) return;
        ++split;
        for (U d=3; d<=10000; d+=2) if (n%d == 0) return;
        ++screened;
    }
    void print() const {
        std::cout << inner << ".." << outer << "  strong " << count << "  1 mod 4 "
                  << split << "  no small factor " << screened << '\n';
    }
};

static void run(bool write_norms) {
    std::ios::sync_with_stdio(false);
    std::cin.tie(nullptr);
    std::array<Word,262144> hits{};
    std::array<Word,65> lengths{};
    std::array<Interval,6> bands{{{101,2823061}, {66869528,66935064},
        {72739560,72772328}, {73339843,73372611}, {80000000,80015790},
        {855000001,855262145}}};
    U previous=0;
    Word count=0, below=0;
    std::string line;
    while (std::getline(std::cin,line)) {
        if (!line.empty() && line.back()=='\r') line.pop_back();
        U n=0;
        const char* last=line.data()+line.size();
        auto parsed=std::from_chars(line.data(),last,n);
        require(parsed.ec==std::errc{} && parsed.ptr==last && n>2 && (n&1) && previous<n,
                "invalid or unordered entry after "+std::to_string(previous));
        require(count || n==2047, "unexpected first entry");
        previous=n;
        const Word index=index_of(n);
        const U a=campaign::kFj64Table[index];
        if (!passes(n,2) || passes(n,a))
            throw std::runtime_error("direct test failed at n="+line+", witness="+std::to_string(a));
        ++hits[index];
        ++lengths[64-__builtin_clzll(n)];
        ++count;
        if (n < (U(1)<<63)) {
            ++below;
            // Check both stages. A broken base-2 test must not conceal
            // an error in the second witness by rejecting every input.
            const auto ctx=cuda_campaign::mont_init_gpu(n);
            const auto s=cuda_campaign::ctz64_gpu(n-1);
            const U d=(n-1)>>s;
            if (!cuda_campaign::miller_rabin_witness_mont_gpu(ctx,d,s,2)
                || cuda_campaign::miller_rabin_witness_mont_gpu(ctx,d,s,a)
                || cuda_campaign::is_prime_fj64_prefiltered_gpu(n,campaign::kFj64Table))
                throw std::runtime_error("device formula mismatch at n="+line);
            const auto old = bands.back().screened;
            for (auto& b : bands) b.add(n);
            if (write_norms && bands.back().screened != old)
                std::cout << "K40 " << n << ' ' << index << ' ' << a << '\n';
        }
        if (count%2000000==0) std::cerr<<"checked "<<count<<'\n';
    }
    require(std::cin.eof() && !std::cin.bad(), "read failure");
    require(count==31894014 && below==23355139 && previous==18446744066047760377ULL,
            "wrong enumeration size, subtotal or last entry");
    const auto [lo,hi]=std::minmax_element(hits.begin(),hits.end());
    std::cout<<"Direct arithmetic  "<<count<<" rejected at the second test\n"
             <<"Device formula on CPU  "<<below<<" rejected below 2^63\n"
             <<"Table slots used  "<<(hits.size()-std::count(hits.begin(),hits.end(),0))
             <<"  minimum "<<*lo<<"  maximum "<<*hi<<'\n';
    Word total=0;
    for (Word bits=0;bits<lengths.size();++bits) {
        total+=lengths[bits];
        if (bits>=32 && bits%8==0)
            std::cout<<"Below 2^"<<bits<<"  "<<total<<'\n';
    }
    for (const auto& b : bands) b.print();
}

int main(int argc, char** argv) {
    try {
        require(argc==1 || (argc==2 && std::string_view(argv[1])=="--norms"),
                "usage: check [--norms] < 2-SPRP-2-to-64.txt");
        run(argc==2);
        return 0;
    } catch (const std::exception& e) {
        std::cerr<<e.what()<<'\n';
        return 1;
    }
}
