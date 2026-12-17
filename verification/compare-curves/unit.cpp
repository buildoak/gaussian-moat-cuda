// Compile separately. These tests need no deposited data.
#define CURVE_UNIT_TEST
#include "curve.cpp"
#include <random>

using namespace curve;

static bool reference_two(U n) {
    U odd = n-1;
    while (!(odd%2)) odd /= 2;
    U y = 1, a = 2;
    for (U e = odd; e > 0; e /= 2) {
        if (e%2) y = (Wide(y)*a)%n;
        a = (Wide(a)*a)%n;
    }
    if (y == 1) return true;
    for (U e = odd; e < n-1; e *= 2) {
        if (y == n-1) return true;
        y = (Wide(y)*y)%n;
    }
    return false;
}

static void arithmetic(std::mt19937_64 &gen) {
    for (U n = 3; n < 200000; n += 2) {
        require(survives_two(n) == reference_two(n), "small witness");
        if (trial(n)) require(survives_two(n), "dropped a prime");
    }
    require(survives_two(2047) && !trial(2047), "pseudoprime regression");
    for (int i = 0; i < 100000; ++i) {
        U n = gen() % (U(1) << 62) | 3;
        require(survives_two(n) == reference_two(n), "large witness");
        n = (gen() % (U(1) << 60)) * 4 + 1;
        if (n >= 3) require(survives_two(n) == reference_two(n), "1 modulo 4");
        int x = 1 + gen()%XMAX;
        require(ceil_root(sq(x)) == x && ceil_root(sq(x)+1) == x+1,
                "square root correction");
    }
    for (int a = 1; a < 500; ++a)
        for (int b = 0; b <= a; ++b)
            require(!prime(a,b) || possible(a,b), "rejected a prime cell");
    require(!possible(5,0) && possible(7,0) && possible(1,1), "axis or diagonal");
}

static void one_jump() {
    // The unique surviving K=26 pair in this sweep, before exact division.
    // These two lists are the vertical sides of the deposited curve.
    int from[]{963309,965812,966492,967685,967825,968430,973402};
    int to[]{963309,965812,966500,967685,967824,968430,973403};
    Row a, b;
    a.build(270458,from,7,944901103011,1031528618029,nullptr);
    b.build(270461,to,7,944901103011,1031528618029,nullptr);
    require(has(a.inside,968433) && has(b.outside,968430) && has(b.inside,968431),
            "K=26 crossing geometry");
    require(possible(968433,a.y) && possible(968430,b.y), "K=26 filter");
    require(norm(968433,a.y) == U(710989)*1421977 && !prime(968433,a.y) &&
            prime(968430,b.y), "K=26 false positive");
}

static void geometry(std::mt19937_64 &gen) {
    for (int iter = 0; iter < 1500; ++iter) {
        int k = iter%40+1;
        int r = 0;
        while ((r+1)*(r+1) <= k) ++r;
        int b = gen()%23;
        U lo = gen()%400, hi = lo + gen()%1300 + 1;
        Row rows[29];
        for (int y = max(0,b-r); y <= b+r; ++y) {
            vector<int> v(gen()%36);
            for (int &x : v) x = int(gen()%56) - 4;
            std::sort(v.begin(),v.end());
            rows[y].build(y, v.data(), int(v.size()), lo, hi, nullptr);
            for (int x = y; x < 60; ++x) {
                int parity = 0;
                for (int q : v) if (q >= x) parity ^= 1;
                bool in = norm(x,y) < lo || (norm(x,y) < hi && parity);
                require(has(rows[y].inside,x) == in && has(rows[y].outside,x) != in,
                        "direct parity comparison");
            }
            int prev = -2;
            for (auto t : rows[y].inside) {
                require(t.l >= y && t.l > prev+1 && t.l <= t.h, "nonmaximal interval");
                prev = t.h;
            }
        }
        List deep = rows[b].inside, work;
        for (int y = max(0,b-r); y <= b+r; ++y) {
            int d = 0;
            while ((d+1)*(d+1) + (y-b)*(y-b) <= k) ++d;
            remove_near(deep,rows[y].outside,d,work);
            deep.swap(work);
        }
        bool violation = false;
        U dangerous = 0, kept = 0, pairs = 0;
        for (int x = b; x < 50; ++x) {
            if (!has(rows[b].inside,x)) continue;
            bool safe = true;
            for (int y = max(0,b-r); y <= b+r; ++y)
                for (int a = max(y,x-r); a <= x+r; ++a) {
                    if (norm(a-x,y-b) > U(k) || has(rows[y].inside,a)) continue;
                    safe = false;
                    if (possible(x,b)) ++pairs;
                    if (prime(x,b) && prime(a,y)) violation = true;
                }
            if (!safe) {
                ++dangerous;
                if (possible(x,b)) ++kept;
            }
            require(has(deep,x) == safe, "literal disk differs from erosion");
        }
        Exclusion test(k,r,{100,10});
        bool rejected = false;
        try { test.check(b,[&rows](int y) -> const Row & { return rows[y]; }); }
        catch (const std::runtime_error &e) {
            if (std::string(e.what()).find("prime exit ") != 0) throw;
            rejected = true;
        }
        require(rejected == violation, "prime crossing mismatch");
        if (!rejected)
            require(test.stats.danger == dangerous && test.stats.kept == kept &&
                    test.stats.pairs == pairs, "exposure counts");
    }
}

int main() {
    std::mt19937_64 gen(24600452);
    arithmetic(gen);
    one_jump();
    geometry(gen);
    std::cout << "Exact arithmetic, direct parity, disk, and crossing tests passed.\n";
}
