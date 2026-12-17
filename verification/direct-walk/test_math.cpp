// Compare the search arithmetic with independent integer calculations.
#define main reverse_program
#include "reverse36.cpp"
#undef main
#include <random>
#include <vector>

static u64 isqrt128(u128 n) {
    u64 lo = 0, hi = u64(1) << 40;
    while (hi > lo+1) {
        const u64 mid = lo+(hi-lo)/2;
        if (u128(mid)*mid <= n) lo = mid;
        else hi = mid;
    }
    return lo;
}

static void check_cutoff(u64 n, int k) {
    const int t = last_outer(n,k);
    const u64 cross = isqrt128(u128(4)*n*u64(k));
    require(u64(t) == isqrt128(n+u64(k)+cross), "cutoff mismatch");
    require(within(sq(t),n,k) && !within(sq(t+1),n,k), "wrong cutoff boundary");
}

// A reference power that never converts to Montgomery residues.
static u64 direct_power(u64 a, u64 e, u64 m) {
    u64 t = 1;
    while (e) {
        if (e&1) t = u64(u128(t)*a%m);
        e >>= 1;
        a = u64(u128(a)*a%m);
    }
    return t;
}

static void check_binary_power(u64 m, u64 e) {
    Modular mod(m);
    const u64 x = mod.power_two(e);
    require(x == mod.power(2,e), "base-two power mismatch");
    require(mod.mul(x,1) == direct_power(2,e,m), "direct base-two comparison failed");
    require(mod.product(4*m-1,4*m-1) < 2*m, "unreduced product bound");
}

int main() {
    for (int k : {36,40}) {
        for (u64 n=0; n<200000; ++n) check_cutoff(n,k);
        check_cutoff(1000000000000000000ULL,k);
    }
    std::mt19937_64 rng(127);
    for (int i=0; i<200000; ++i) {
        check_cutoff(rng()%1000000000000000001ULL,(i&1) ? 36 : 40);
        const u64 m = 3+2*(rng()%499999999999999999ULL);
        Modular mod(m);
        const u64 a = rng()%m, e = rng()%(m-1);
        const u64 got = mod.mul(mod.power(a,e),1);
        require(got == direct_power(a,e,m), "modular comparison failed");
    }
    for (int i=0; i<400000; ++i) {
        const u64 m = 3+2*(rng()%499999999999999999ULL);
        check_binary_power(m,rng());
    }
    for (u64 m : {3ULL,5ULL,17ULL,193ULL,4097ULL,1000000007ULL,999999999999999999ULL})
        for (u64 e : {0ULL,1ULL,2ULL,3ULL,4ULL,0x8000000000000000ULL,0xffffffffffffffffULL})
            check_binary_power(m,e);
    constexpr unsigned N = 1000000;
    std::vector<bool> sieve(N+1,true);
    sieve[0] = sieve[1] = false;
    for (unsigned i=2; i*i<=N; ++i)
        if (sieve[i]) for (unsigned j=i*i; j<=N; j+=i) sieve[j] = false;
    for (unsigned i=0; i<=N; ++i)
        require(prime(i) == sieve[i], "primality mismatch");
    unsigned retained = 0;
    for (int b=2; b<=800; ++b) for (int a=0; a<=b; ++a) {
        if (!gaussian({a,b})) continue;
        require(candidate({a,b}), "screen lost a prime");
        ++retained;
    }
    std::cout << "PASS 600002 cutoffs, 200000 modular powers, 1000001 primality checks\n";
    std::cout << "PASS 400049 base-two powers and " << retained << " retained primes\n";
}
