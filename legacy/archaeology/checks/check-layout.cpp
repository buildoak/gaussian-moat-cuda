// Host-only check of the actual CPU/CUDA record declarations and CPU helpers.
// Does not compile or execute CUDA kernels.
#include "campaign/tileop.h"
#include "cuda_campaign/tileop.cuh"
#include <cassert>
#include <cstring>
#include <iostream>

int main() {
  static_assert(sizeof(campaign::TileOp) == sizeof(cuda_campaign::TileOp));
  static_assert(campaign::MAX_GROUPS_PER_TILE == 128);
  static_assert(campaign::MAX_PORTS_PER_TILE == 192);
  static_assert(campaign::OVERFLOW_BIT == 1);
  static_assert(campaign::EMPTY_BIT == 2);
  static_assert(campaign::TOWER_CLOSING_BIT == 4);
  for (int label = 1; label <= 128; ++label) {
    campaign::TileOp op{};
    campaign::bit_set(op.inner_flags, label);
    campaign::bit_set(op.outer_flags, 129-label);
    for (int q=1;q<=128;++q) {
      assert(campaign::bit_test(op.inner_flags,q) == (q==label));
      assert(campaign::bit_test(op.outer_flags,q) == (q==129-label));
    }
    const auto* bytes = reinterpret_cast<const unsigned char*>(&op);
    assert(bytes[196+(label-1)/8] == (1u<<((label-1)%8)));
    assert(bytes[212+(128-label)/8] == (1u<<((128-label)%8)));
  }
  campaign::TileOp fixture{};
  const unsigned char counts[]={3,1,2,2},lists[]={1,2,1,1,1,1,1,1};
  std::memcpy(fixture.n,counts,4);
  std::memcpy(fixture.face_groups,lists,8);
  campaign::bit_set(fixture.inner_flags,1);
  campaign::bit_set(fixture.inner_flags,2);
  assert(campaign::face_offset(fixture,campaign::Face::I)==0);
  assert(campaign::face_offset(fixture,campaign::Face::O)==3);
  assert(campaign::face_offset(fixture,campaign::Face::L)==4);
  assert(campaign::face_offset(fixture,campaign::Face::R)==6);
  cuda_campaign::TileOp gpu{};
  std::memcpy(&gpu,&fixture,256);
  assert(gpu.inner_flags[0]==3);
  for (int i=8;i<192;++i) assert(gpu.face_groups[i]==0);
  for (int i=0;i<16;++i) assert(gpu.outer_flags[i]==0);
  for (int i=0;i<27;++i) assert(gpu.reserved[i]==0);
  assert(gpu.tile_flags==0);
  std::cout << "PASS: actual CPU/CUDA layout declarations; 32768 flag reads; 256 byte-position checks; fixture counts, masks, padding and face offsets.\n";
}
