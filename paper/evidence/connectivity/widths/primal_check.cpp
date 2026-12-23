#define DIRECT_TESTING
#include "direct.cpp"
int main() {
    unsigned long long n;
    while(std::cin>>n){
        if(n<3 || n>10000000000000000ULL || (n&1)==0) return 2;
        std::cout<<direct::Strong7(n).prime()<<'\n';
    }
}
