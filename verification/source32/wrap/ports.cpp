// Independent reconstruction of the two K=34 reports touching the shared strip.
// Build with c++ -std=c++17 -O3 ports.cpp -o ports
#include <algorithm>
#include <cstdint>
#include <iostream>
#include <stdexcept>
#include <utility>
#include <vector>

namespace {
using U = std::uint64_t;
using Point = std::pair<int, int>;
constexpr Point p{262199, 16775166}, q{262200, 16775167};
constexpr int x0 = 1024 * 256, seam = 65528 * 256;
constexpr int pad = 5;
constexpr int bound = 16778000;

void check(bool ok) {
  if (!ok) throw std::runtime_error("inconsistent reconstruction");
}

U square(int x) { return U(std::int64_t(x) * x); }

U norm(Point a) { return square(a.first) + square(a.second); }

bool adjacent(Point a, Point b) {
  return square(a.first-b.first) + square(a.second-b.second) <= 34;
}

// Trial division by every prime up to the necessary square root. The whole
// box is off the axis, inside the octant, and far from both radial collars.
std::vector<Point> region() {
  std::vector<int> divisors;
  std::vector<bool> marked(bound+1);
  for (int k=2; k<=bound; ++k) if (!marked[k]) {
    divisors.push_back(k);
    if (square(k) <= bound) for (int i=k*k; i<=bound; i+=k) marked[i] = true;
  }
  std::vector<Point> out;
  for (int x=x0-pad; x<=x0+256+pad; ++x) {
    for (int y=seam-256-pad; y<=seam+256+pad; ++y) {
      const U n = norm({x,y});
      check(0 < x && x < y && square(107) < n && n < square(bound) &&
            n < square(24289458-6));
      bool prime = true;
      for (int d: divisors) {
        if (square(d) > n) break;
        if (n % d == 0) { prime = false; break; }
      }
      if (prime) out.emplace_back(x,y);
    }
  }
  return out;
}

bool on_edge(Point a, int bottom) {
  const int x = a.first-x0, y = a.second-bottom;
  return x <= pad || x >= 256-pad || y <= pad || y >= 256-pad;
}

// Find components by flood fill. A label is allocated when we meet the
// first point of a group that touches any face strip. Tile labels depend
// on the scan order. For a horizontal port we always read x first.
struct Report { int points, groups, label, owned; };

Report compute(const std::vector<Point>& all, int bottom, bool strip, bool y_first) {
  std::vector<Point> v;
  for (auto a: all) {
    const int y = a.second - (strip ? seam : bottom);
    if (-pad <= y && y <= (strip ? pad : 256 + pad)) v.push_back(a);
  }
  if (y_first) std::sort(v.begin(), v.end(), [](Point a, Point b) {
    return Point{a.second,a.first} < Point{b.second,b.first};
  });
  std::vector<bool> seen(v.size());
  Report out{int(v.size()),0,0,0};
  for (std::size_t first=0; first<v.size(); ++first) if (!seen[first]) {
    std::vector<Point> group{v[first]};
    seen[first] = true;
    bool visible = false;
    for (std::size_t j=0; j<group.size(); ++j) {
      visible |= on_edge(group[j],bottom);
      for (std::size_t k=first+1; k<v.size(); ++k) {
        if (seen[k] || !adjacent(group[j],v[k])) continue;
        seen[k] = true;
        group.push_back(v[k]);
      }
    }
    if (strip) check(visible);
    if (!visible) continue;
    ++out.groups;
    if (group.front() != p) continue;
    check(group.size() == 2 && group.back() == q);
    out.label = out.groups;
    for (auto [x,y] : group)
      out.owned += x0 <= x && x < x0+256 && bottom <= y && y < bottom+256;
  }
  check(out.label > 0);
  return out;
}
}  // namespace

int main() {
  const auto points = region();
  for (int bottom: {seam-256,seam}) {
    const auto port = compute(points,bottom,true,false);
    const auto cpu = compute(points,bottom,false,false);
    const auto gpu = compute(points,bottom,false,true);
    check(cpu.points == gpu.points && cpu.groups == gpu.groups &&
          port.owned == cpu.owned && cpu.owned == gpu.owned &&
          cpu.owned == (bottom == seam ? 0 : 2));
    const bool lower = bottom < seam;
    check(port.points == 114 && port.groups == 13 && port.label == 3 &&
          cpu.points == (lower ? 2760 : 2699) && cpu.groups == (lower ? 38 : 41) &&
          cpu.label == (lower ? 19 : 12) && gpu.label == (lower ? 36 : 7));
    std::cout << "Tile (1024," << bottom/256 << ")   "
              << (bottom == seam ? "bottom" : "top") << " face\n"
              << "  strip primes " << port.points << "   port " << port.label
              << " of " << port.groups << '\n'
              << "  halo primes " << cpu.points << "   visible groups " << cpu.groups
              << "   x-first label " << cpu.label << "   y-first label " << gpu.label
              << "   owned in this group " << cpu.owned << '\n';
  }
}
