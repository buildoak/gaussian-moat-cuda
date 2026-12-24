// Count a Gaussian-prime disk and the component of 1+i in its closed octant.
// This diagnostic builds the coordinate graph directly. No tiles or GPU data.
#include <atomic>
#include <charconv>
#include <chrono>
#include <ctime>
#include <exception>
#include <iomanip>
#include <iostream>
#include <mutex>
#include <set>
#include <sstream>
#include <system_error>
#include <thread>

#include "receipt.hpp"

namespace whole32 {
namespace fs = std::filesystem;
using Clock = std::chrono::steady_clock;

struct Options {
    u32 radius = 0, parts = 1, jobs = 1, begin = 0, end = 0;
    bool resume = false, merge = false, plan = false;
    fs::path dir;

    explicit Options(int argc, char** argv) {
        std::set<std::string_view> seen;
        for (int i = 1; i < argc; ++i) {
            const std::string_view flag(argv[i]);
            check(seen.insert(flag).second, "duplicate option");
            if (flag == "--resume") resume = true;
            else if (flag == "--merge") merge = true;
            else if (flag == "--plan") plan = true;
            else {
                check(++i < argc, "missing option value");
                if (flag == "--dir") {
                    dir = argv[i];
                    continue;
                }
                const std::string_view text(argv[i]);
                u32 value = 0;
                const char* last = text.data() + text.size();
                const auto [ptr, err] = std::from_chars(text.data(),last,value);
                check(ptr == last && err == std::errc{}, "expected an unsigned integer");
                if (flag == "--radius") radius = value;
                else if (flag == "--parts") parts = value;
                else if (flag == "--jobs") jobs = value;
                else if (flag == "--begin") begin = value;
                else if (flag == "--end") end = value;
                else throw std::runtime_error("unrecognized option");
            }
        }
        if (!seen.contains("--end")) end = parts;
        check(parts && parts <= parts_cap && begin < end && end <= parts,
              "invalid strip indices");
        check(jobs >= 1 && jobs <= 32, "jobs outside [1,32]");
        check(int(plan) + int(resume) + int(merge) <= 1, "conflicting run modes");
        if (plan || merge)
            check(!begin && end == parts && jobs == 1,
                  "plan and merge require a full range and one job");
        if (plan) check(dir.empty(), "plan has no working directory");
        else check(!dir.empty(), "missing --dir");
    }
};

inline double elapsed(Clock::time_point start) {
    return std::chrono::duration<double>(Clock::now() - start).count();
}

struct Journal {
    Clock::time_point start = Clock::now();
    std::mutex lock;
    template<class... Args> void log(const char* event, const Args&... values) {
        std::lock_guard<std::mutex> guard(lock);
        const auto stamp = std::chrono::system_clock::now().time_since_epoch();
        std::ostringstream line;
        line << std::fixed << std::setprecision(6)
             << "event=" << event << " unix="
             << std::chrono::duration_cast<std::chrono::seconds>(stamp).count()
             << " elapsed_s=" << elapsed(start);
        if constexpr (sizeof...(values)) (line << ... << values);
        std::cerr << line.str() << '\n';
    }
};

struct Run {
    const Options& options;
    Disk disk;
    std::vector<Strip> strips;
    Journal journal;

    explicit Run(const Options& o)
        : options(o), disk(o.radius), strips(partition(disk,o.parts)) {}

    Piece read(u32 i, Sieve& sieve) const {
        const auto data = receipt::read(receipt::path(options.dir,i));
        return receipt::decode(data,disk,options.parts,i,strips[i],sieve);
    }

    std::vector<u32> pending() {
        std::vector<u32> work;
        if (options.resume) {
            check(fs::is_directory(fs::symlink_status(options.dir)),
                  "resume requires an existing directory");
        } else {
            fs::create_directories(options.dir);
            check(fs::is_directory(fs::symlink_status(options.dir)), "expected plain directory");
        }
        Sieve sieve(disk.radius);
        for (u32 i = options.begin; i < options.end; ++i) {
            if (fs::exists(fs::symlink_status(receipt::path(options.dir,i)))) {
                check(options.resume, "receipt already exists, choose a fresh directory or --resume");
                const auto p = read(i,sieve);
                journal.log("reuse"," part=",i," sites=",p.totals.sites);
            } else work.push_back(i);
        }
        return work;
    }

    void one(u32 i, Scanner& scanner, const std::atomic<bool>& stop) {
        const auto strip = strips[i];
        journal.log("start"," part=",i," begin=",strip.begin," end=",strip.end,
                    " planned_sites=",strip.sites);
        const auto start = Clock::now();
        auto last = start;
        auto p = scanner.scan(strip,[&](u32 next, const Census& c) {
            if (stop.load(std::memory_order_relaxed)) throw std::runtime_error("cancelled strip");
            if (next % 32 != 0 || elapsed(last) < 45) return;
            last = Clock::now();
            journal.log("progress"," part=",i," next_x=",next," sites=",c.sites,
                        " planned_sites=",strip.sites," primes=",c.primes,
                        " peak_nodes=",scanner.peak_nodes," million_sites_s=",
                        c.sites/(elapsed(start)*1e6));
        });
        const double wall = elapsed(start);
        const auto dest = receipt::path(options.dir,i);
        auto data = receipt::encode(disk,options.parts,i,p);
        p = Piece{};  // No transient graph labels are used in the recheck.
        receipt::publish(dest,data);
        const auto saved = receipt::read(dest);
        check(data == saved, "receipt changed after closing");
        const auto verified = receipt::decode(saved,disk,options.parts,i,strip,scanner.sieve);
        const auto& c = verified.totals;
        journal.log("saved"," part=",i," sites=",c.sites," primes=",c.primes,
                    " edges=",c.edges," groups=",c.primes-c.unions,
                    " boundary_groups=",verified.boundary.size()," peak_nodes=",scanner.peak_nodes,
                    " scan_s=",wall," million_sites_s=",c.sites/(wall*1e6),
                    " receipt_bytes=",saved.size()+32," payload_sha256=",
                    receipt::hex(seam_hash::digest(saved)));
    }

    void compute() {
        const auto work = pending();
        if (work.empty()) return;
        std::atomic<u32> slot{0};
        std::atomic<bool> stop{false};
        std::exception_ptr error;
        auto worker = [&]() {
            try {
                Scanner scanner(disk);
                while (!stop.load(std::memory_order_relaxed)) {
                    const u32 next = slot.fetch_add(1);
                    if (next >= work.size()) break;
                    one(work[next],scanner,stop);
                }
            } catch (...) {
                if (!stop.exchange(true)) error = std::current_exception();
            }
        };
        std::vector<std::thread> threads;
        try {
            for (u32 j = 1; j < options.jobs && j < work.size(); ++j)
                threads.emplace_back(worker);
            worker();
        } catch (...) {
            stop.store(true);
            for (auto& t : threads) t.join();
            throw;
        }
        for (auto& t : threads) t.join();
        if (error) std::rethrow_exception(error);
    }

    Census merge() {
        check(fs::is_directory(fs::symlink_status(options.dir)), "missing receipt directory");
        Sieve sieve(disk.radius);
        Piece acc;
        for (u32 i = 0; i < options.parts; ++i) {
            const auto start = Clock::now();
            auto part = read(i,sieve);
            if (!i) acc = std::move(part);
            else absorb(acc,std::move(part));
            journal.log("merged"," part=",i," next_x=",acc.strip.end,
                        " sites=",acc.totals.sites," primes=",acc.totals.primes,
                        " edges=",acc.totals.edges," validate_and_join_s=",elapsed(start));
        }
        complete(disk,acc);
        return acc.totals;
    }
};

// A direct division check for the reported endpoint is cheap even at
// the full radius. Its connectivity still depends on the complete sweep.
bool trial_prime(u64 n) {
    if (n < 2 || n % 2 == 0) return n == 2;
    for (u32 k = 3; sq(k) <= n; k += 2)
        if (n % k == 0) return false;
    return true;
}

void result(const Disk& d, const Census& c) {
    const auto p = c.source.far;
    const u64 m = p.norm();
    check(p.x ? trial_prime(m) : (p.y % 4 == 3 && trial_prime(p.y)),
          "source maximum is not a Gaussian prime");
    const u32 last = isqrt(m + 32 + isqrt(128*m));
    const bool meets = m >= d.outer;
    check(meets == (last >= d.radius), "inconsistent collar calculation");

    // Keep execution details out of the scientific summary so different
    // schedules can be compared byte for byte. Sums are exact JSON integers.
    std::cout << "{\n"
        "  \"schema\":\"WHOLE32_DISK_V1\", \"status\":\"DIAGNOSTIC_NON_CLAIM\",\n"
        "  \"scope\":\"FULL\", \"source_sha256\":\"" << receipt::source << "\",\n"
        "  \"k_sq\":32, \"radius\":" << d.radius << ", \"x_begin\":0, \"x_end\":" << d.end << ",\n"
        "  \"lattice_sites\":" << c.sites << ", \"primes\":" << c.primes
        << ", \"axis\":" << c.axis << ", \"diagonal\":" << c.diagonal << ",\n"
        "  \"edges\":" << c.edges << ", \"unions\":" << c.unions
        << ", \"components\":" << c.closed_groups << ",\n"
        "  \"sum_x\":" << c.sum_x << ", \"sum_y\":" << c.sum_y
        << ", \"moment_mod_2_64\":" << c.moment << ",\n"
        "  \"sum_norm_sq\":" << decimal(c.sum) << ",\n"
        "  \"origin_neighbors\":" << std::popcount(c.source.near)
        << ", \"neighbor_bits\":" << c.source.near << ",\n"
        "  \"source_primes\":" << c.source.size
        << ", \"source_sum_norm_sq\":" << decimal(c.source.sum) << ",\n"
        "  \"farthest\":[" << p.x << ',' << p.y << "], \"max_norm_sq\":" << m << ",\n"
        "  \"collar_primes\":" << c.collar << ", \"outer_begin_norm_sq\":" << d.outer << ",\n"
        "  \"last_outer_touched\":" << last << ", \"meets_outer\":"
        << (meets ? "true" : "false") << "\n}\n";
}

int main_impl(const Options& opt) {
    const auto launched = std::clock();
    Run run(opt);
    if (opt.plan) {
        std::cout << "part,x_begin,x_end,sites\n";
        for (u32 i = 0; i < opt.parts; ++i) {
            const auto& s = run.strips[i];
            std::cout << i << ',' << s.begin << ',' << s.end << ',' << s.sites << '\n';
        }
        return 0;
    }
    run.journal.log("configuration"," radius=",opt.radius," parts=",opt.parts,
                    " jobs=",opt.jobs," begin=",opt.begin," end=",opt.end,
                    " resume=",opt.resume," merge_only=",opt.merge,
                    " source_sha256=",receipt::source);
    if (!opt.merge) run.compute();
    if (opt.begin || opt.end < opt.parts) {
        std::cout << "{\"scope\":\"STRIPS_ONLY\",\"radius\":" << opt.radius
                  << ",\"parts\":" << opt.parts << ",\"begin\":" << opt.begin
                  << ",\"end\":" << opt.end << ",\"source_sha256\":\""
                  << receipt::source << "\"}\n";
        run.journal.log("partial");
        return 0;
    }
    const auto c = run.merge();
    result(run.disk,c);
    const auto done = std::clock();
    constexpr auto failed = static_cast<std::clock_t>(-1);
    const double cpu = launched != failed && done != failed && done >= launched
        ? (double(done) - double(launched)) / CLOCKS_PER_SEC : -1;
    run.journal.log("complete"," process_cpu_s=",cpu);
    return 0;
}

}  // namespace whole32

int main(int argc, char** argv) {
    try {
        std::cout.exceptions(std::ios::badbit | std::ios::failbit);
        const int rc = whole32::main_impl(whole32::Options(argc,argv));
        std::cout.flush();
        return rc;
    } catch (const std::exception& e) {
        std::cerr << "whole32: " << e.what() << '\n'
                  << "usage: whole32 --radius R --parts N [--plan | --dir DIR "
                     "[--jobs J] [--begin I --end K] [--resume | --merge]]\n";
        return 1;
    }
}
