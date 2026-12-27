// Shared encoder and decoder. I is the compressed buffer, d holds raw bytes.
// Lines marked E or D are selected at build time.
function unpack(I,d){
let A=new Uint8Array(1<<25),H=new Int32Array(19),J=H.slice(),X=H.slice(),W=new Int32Array(65536),P=W.slice(),L=W.slice();
let a=0,b=-1,z=0,p=0,r=0,q=0,u=0,B=0,S=0,h,i,j,k,o,t,v,w,m,g,F,l;
for(i=0;i<4;i++)z=z*256+I[p++]|0; // D
// Deterministic lookup tables for log odds and sigmoid.
for(i=-2048,h=.0000001125351747;i<=2048;i++,h*=1.007843097206448){
 P[2048+i]=1+65534*h/(1+h)|0;
}
for(i=0,h=.5;i<256;i++){
 for(j=0;h<i+.125;j++)h*=1.007843097206448;
 L[i]=i?j+128:0;h=.5
}
for(i=0;i<d.length;i++){
 for(h=j=k=0;j<17;j++){
  if(j)h=Math.imul(h+(d[i-j]|0)+1,317)|0;
  if(j<=6||j==8||j==11||j==16)H[k++]=h;
 }
 H[k++]=r>>8&255;H[k++]=q;H[k++]=r&0xFF00FF;
 H[k++]=u;H[k++]=r&0xf0f0f0ff;
 let N=k;
 for(t=1;t<256;){
  m=(r&255)*32;
  g=8192+B*32;
  F=17408+S*32;
  for(j=o=0;j<N;j++){
   h=J[j]=(Math.imul(H[j]*31+j,263)+t&16777215)*2;
   l=X[j]=L[A[h+1]]-L[A[h]];
   o+=l*(W[j]+W[m+j+32768]+W[g+j]+W[F+j])
  }
  w=P[Math.min(4096,Math.max(0,2048+(o>>12)))];
  v=a+Math.floor(((b-a)>>>0)*w/65536)|0;
  k=(z>>>0)<=(v>>>0)?1:0; // D
  k=(d[i]&(128>>B))?1:0; // E
  if(k)b=v;else a=v+1|0;
  while(!((a^b)&-16777216)){
   z=z<<8|I[p++]; // D
   I.push(a>>>24); // E
   a<<=8;b=b<<8|255;
  }
  S=S*2+k&255;
  t=t*2+k;B=B+1&7;
  for(j=0;j<N;j++){
   h=J[j]+k;
   if(A[h]<255)A[h]++;
   if(A[h^1]>3)A[h^1]=2+(A[h^1]>>1);
   l=(65536*k-w)*X[j];
   W[j]+=l+524288>>20;
   W[m+j+32768]+=l+262144>>19;
   W[g+j]+=l+524288>>20;
   W[F+j]+=l+262144>>19;
  }
 }
 d[i]=k=t-256;
 r=r<<8|k;
 q=q<<4|k>>4;q&=16777215;
 u=(k>64&&k<123||k==95)?Math.imul(u,31)+k|0:0;
}
for(j=4;j;j--){I.push(a>>>24);a<<=8} // E
return d
}
