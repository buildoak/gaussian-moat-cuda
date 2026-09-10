#include <cassert>
#include <iostream>

#ifdef NDEBUG
#error "Verification assertion tests must retain assertions in every build type"
#endif

int main(int argc, char**) {
  int evaluated = 0;
  assert(++evaluated == 1);
  if (evaluated != 1) return 2;
  // The contract test invokes this with an argument to require a real abort.
  assert(argc == 1 && "boundary assertion contract deliberate failure");
  std::cout << "assertion evaluated\n";
  return 0;
}
