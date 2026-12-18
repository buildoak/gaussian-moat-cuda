// A residue is below 410041. Even before reduction every product is
// below 2^38, so each multiplication is exact in a JavaScript Number.
export const modulus = 410041;
export const bases = [2,3,5,7,11,13,17,19,23,29,31,37];
export const powers = [51255,102510,205020,410040];
export function gcd(a,b) {
  while (b) [a,b] = [b,a % b];
  return a;
}
export function row(a) {
  if (!bases.includes(a)) throw Error('Choose one of the twelve bases.');
  let x=a, e=powers[0], r=1;
  while (e>0) {
    if (e%2) r = r*x % modulus;
    x = x*x % modulus;
    e = Math.floor(e/2);
  }
  const values=[r];
  for (let i=1;i<4;i++) {
    r=r*r % modulus;
    values.push(r);
  }
  const i=values.indexOf(1)-1;
  if (i<0) throw Error('Expected a first 1 after at least one squaring.');
  const root=values[i];
  return {a,values,i,root,passes:root===modulus-1,
          left:gcd(root-1,modulus), right:gcd(root+1,modulus)};
}
