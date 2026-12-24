// By trial division, test the norm at every possible neighbour of the last landing.
#include <cstdint>
#include <iostream>
using I = std::int64_t;
I factor(I n){
    if(n%2 == 0) return 2;
    for(I f=3; f*f<=n; f+=2) if(n%f == 0) return f;
    return n;
}
int main(){
    constexpr I x=6707370, y=79734161;
    int prime=0, tested=0;
    if(factor(x*x+y*y)!=x*x+y*y) return 1;
    for(I i=-6;i<=6;i++) for(I j=-6;j<=6;j++){
        const I d=i*i+j*j;
        if(!d||d>36) continue;
        const I n=(x+i)*(x+i)+(y+j)*(y+j);
        ++tested;
        if(factor(n)==n) {
            std::cout<<x+i<<" "<<y+j<<" squared jump "<<d<<"\n";
            if(i!=1||j!=-5) return 1;
            ++prime;
        }
    }
    std::cout<<"neighbours "<<prime<<" positions "<<tested<<"\n";
    return prime!=1||tested!=112;
}
