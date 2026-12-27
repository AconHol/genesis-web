// GENESIS / original score "熵光". 48 kHz stereo. All musical events and camera cues use the same integer grid.
using u32=unsigned; using i16=short;
#define API(f) extern "C" __attribute__((export_name(#f)))
extern "C" __attribute__((import_module("env"),import_name("sin"))) double sine(double);
extern "C" __attribute__((import_module("env"),import_name("pow"))) double power(double,double);
constexpr int RATE=48000, STEP=6000, BAR=STEP*16, LENGTH=90*BAR, N=76;
constexpr float PI=3.14159265359f;
static inline float sat(float x){return x<0?0:x>1?1:x;}
static inline float smooth(float a,float b,float x){float u=sat((x-a)/(b-a));return u*u*(3-2*u);}
static inline float absf(float x){return __builtin_fabsf(x);}
static inline float soft(float x){return x*(1.f+.04f*x*x)/(1.f+.36f*x*x);}
static float wav[8193],freq[128],dec[4000];
static inline float sinp(float p){
  p=(p-__builtin_floorf(p))*8192.f;int k=int(p);return wav[k]+(p-k)*(wav[k+1]-wav[k]);
}
static inline float expn(float n){return dec[int(sat(n*.0625f)*3999)];}
static inline float frac(float f){return f-__builtin_floorf(f);}
static u32 rng=0x7feb352d;
static inline float randf(){rng^=rng<<13;rng^=rng>>17;rng^=rng<<5;return (rng>>8)*(2.f/16777216.f)-1.f;}
struct Voice{int mode,age,life;double phase;float sub,dt,vol,pan,attack,release,send,a,b,env,pitch;};
static Voice bank[N];static int cur;
enum {Pad=1,Bell,Pluck,Bass,Kick,Clap,Hat,Lead,Timp,Air,Shimmer,Choir,Snare,Cello,Piano,Strings,Shake,Tom,Cymbal,Rust,Water,Drop};
// Delays in integer samples. The shader asks this same function for transients.
static int playStep;
static int behind(int mode,int step){
 int i=step&15;
 if(!i)return 0;
 if(mode==Pluck)return (i&2?346:79)+(step*37%151);
 if(mode==Snare||mode==Clap)return i==4?309:196;
 if(mode==Lead||mode==Piano)return (i&1?438:183)+(step*19%223);
 if(mode==Hat||mode==Shake)return i&1?619:126;
 return 0;
}
static void start(int type,int key,float v,float pan,float len,float attack,float tail,float wet,float mod=0){
 Voice& x=bank[cur];cur=(cur+1)%N;
 int delay=behind(type,playStep);
 if(type==Pad||type==Choir||type==Cello||type==Strings)delay+=int((randf()+1)*1000);
 if(type==Piano||type==Strings||type==Lead||type==Pluck){v*=.99f+.08f*randf();pan+=.042f*randf();}
 x={type,-delay,int(len*RATE),0,0,freq[key]/RATE,v,pan,1/(attack*RATE+.00001f),1/(tail*RATE+.00001f),wet,0,0,0,mod};
}
#include "arrangement.hpp"
static float dl[18000],dr[12000],comb[8][8192],filt[8];
static int delayL,delayR,idx[8];
static constexpr int lens[8]={2383,2731,3067,3569,4357,4789,5501,6263};
static float prevL,prevR,hpL,hpR,duck;
static u32 pos;
static float out[8192];
API(init) void init(){
 for(int i=0;i<8193;i++)wav[i]=sine(6.283185307179586*i/8192.);
 for(int i=0;i<128;i++)freq[i]=440*power(2,(i-69)/12.);
 for(int i=0;i<4000;i++)dec[i]=power(2.718281828459045,-i*(16./3999));
}
API(pcm) float* pcm(){return out;}
API(render) int render(int count){
 if(count>4096)count=4096;
 if(pos+count>LENGTH)count=LENGTH-pos;
 for(int frame=0;frame<count;frame++,pos++){
  if(pos%STEP==0){playStep=pos/STEP;event(playStep);}
  float l=0,r=0,a=0,b=0,dry=0;
  for(int j=0;j<N;j++){
   Voice& v=bank[j];if(!v.mode)continue;
   if(v.age<0){++v.age;continue;}
   float t=v.age*(1.f/RATE),e=sat(v.age*v.attack)*sat((v.life-v.age)*v.release),p=v.phase;
   float s=0,dt=v.dt;
   switch(v.mode){
    case Rust:{
     float k=expn(4.f*t);
     dt*=.88f+.45f*k;
     float x=randf();
     v.a+=.071f*(x-v.a);v.b+=.018f*(v.a-v.b);
     s=(v.a-v.b)*1.78f+(sinp(p)+.32f*sinp(p*1.52f)+.27f*sinp(p*3.016f))*expn(t*.86f)
       +k*(.17f*sinp(7.6f*p)+.23f*sinp(9.37f*p));
     break;}
    case Water:{
     float swell=.63f+.18f*sinp(.439f*t)+.17f*sinp(.711f*t);
     v.a+=swell*.35f*(randf()-v.a);v.b+=.079f*(v.a-v.b);
     s=(v.a-v.b)*swell*.66f;
     break;}
    case Drop:{
     dt*=1.f-.56f*expn(58.f*t);
     s=sinp(p+.14f*sinp(p*2.17f)*expn(26.f*t))*expn(t*12.f);
     break;}
    case Pad:{
     float vib=sinp(t*.22f+v.pitch),q=sinp(p*1.00314f+.16f*vib)+sinp(p*.9953f-.09f*vib);
     s=.57f*q+.32f*sinp(p+.22f*sinp(v.pitch+t*.11f))+.14f*sinp(p*1.998f+.094f*q)+.073f*sinp(p*3.007f);
     s*=.84f+.16f*vib; break;}
    case Cello:{
     float q=sinp(p+.013f*sinp(t*4.8f));
     s=q+.25f*sinp(p*2.f+.016f*q)+.13f*sinp(p*3.004f)+.08f*sinp(p*4.999f);
     break;}
    case Bell:{
     float m=expn(t*6.4f),q=sinp(p+.144f*m*sinp(3.009f*p));
     s=(q+.32f*sinp(p*2.0028f)+.19f*sinp(p*3.02f)*expn(t*3.f)) * expn(t*1.74f);
     s+=(.11f*sinp(5.43f*p)+.17f*sinp(6.83f*p))*m;break;}
    case Shimmer:s=(sinp(p)+.44f*sinp(p*1.007f)+.28f*sinp(2.003f*p))*expn(3.6f*t);break;
    case Pluck:{
     float pl=expn(17.f*t);
     s=(sinp(p+(.022f+.176f*pl)*sinp(p*2.f))+.36f*sinp(p*2.005f)+.31f*pl*sinp(p*4.98f))*expn(6.5f*t);break;}
    case Bass:{
     float env=expn(15.f*t),q=sinp(p);
     s=soft(1.74f*q+.31f*sinp(2*p)+(.34f*env+.14f)*sinp(3*p+.17f*env*sinp(2*p)))+.2f*sinp(p*.501f);break;}
    case Lead:{
     float vibrato=smooth(.084f,.49f,t)*(.027f+.019f*v.pitch);
     float vel=expn(4.6f*t);
     dt*=1.f-.011f*expn(32*t)+vibrato*.059f*sinp(t*(4.96f+.31f*v.pitch));
     float lip=sinp(p+.021f*sinp(t*4.16f+v.pitch));
     float breath=randf();v.a+=.14f*(breath-v.a);
     float reed=sinp(p+.126f*vel*sinp(2*p))+.32f*sinp(2*p+.016f*lip)+.18f*sinp(3*p);
     float sil=.38f*sinp(p*.997f)+.23f*sinp(p*1.003f);
     s=(.79f*reed+sil+.088f*v.a*(1+3*vel)+.094f*vel*sinp(5.021f*p))*(.77f+.14f*vel+.09f*sinp(.89f*t));
     break;}
    case Kick:{
     dt=(49.f+122.f*expn(45*t)+312.f*expn(365*t))/RATE;
     s=soft(1.67f*sinp(p))*expn(t*9.3f)+.077f*randf()*expn(t*410);dry+=s*e*v.vol;break;}
    case Snare:case Clap:{
     float n=randf();v.a+=.24f*(n-v.a);v.b+=.48f*(v.a-v.b);
     float transient=expn(22*t);
     dt=(174.f+91*expn(44*t))/RATE;
     s=.54f*sinp(p)*transient+.18f*sinp(1.69f*p)*transient;
     s+=(v.a-v.b*.83f)*4.2f*expn(t*13.f)*(1+.36f*sinp(78*t)*expn(t*27));
     if(v.mode==Clap)s+=.25f*(n-v.a)*expn(11.9f*t);
     break;}
    case Hat:{
     float n=randf();float h=n-v.a;v.a+=.72f*h;
     s=h*(.78f+.22f*sinp(7501*t))*expn((v.pitch>.3f?24.f:68.f)*t);break;}
    case Timp:{
     dt=v.dt*(1+1.72f*expn(t*17.f));float n=randf();v.a+=.036f*(n-v.a);
     s=(sinp(p)+.34f*sinp(1.503f*p)+.13f*sinp(3.009f*p))*expn(2.8f*t)+1.9f*v.a*expn(8*t);break;}
    case Air:{
     float u=v.pitch<0?t*.25f:expn(t*1.24f);
     float n=randf();v.a+=(.042f+.45f*u)*(n-v.a);v.b+=.03f*(v.a-v.b);
     s=(v.a-v.b)*(u+.04f)*1.28f;break;}
    case Choir:{
     float v1=.039f*sinp(4.59f*t+v.pitch);
     float q=p+.32f*v1;
     float a1=sinp(q)+.38f*sinp(1.005f*q);
     float formant=sinp(3*q)+.56f*sinp(q*4.012f)+.49f*sinp(q*6.008f);
     s=a1*.63f+formant*(.183f+.08f*sinp(t*.22f+v.pitch))+.071f*sinp(q*8.01f);
     break;}
    case Strings:{
     float q=p+.023f*sinp(t*(4.86f+.34f*v.pitch)+v.pitch)*smooth(.03f,.48f,t);
     float grain=randf();v.a+=.11f*(grain-v.a);
     float vib=sinp(q*.9978f)+sinp(q*1.003f);
     float upper=.48f*sinp(2.006f*q)+.29f*sinp(3.002f*q)+.205f*sinp(4.012f*q)+.12f*sinp(6.003f*q);
     s=.47f*vib+.4f*sinp(q)+(.71f+.29f*sinp(t*.32f+v.pitch))*upper+.04f*v.a;break;}
    case Piano:{
     float mod=.11f*expn(t*15.f)*sinp(3.012f*p);
     float fund=.67f*sinp(p+mod)+.35f*sinp(1.0015f*p+mod);
     float harm=.49f*sinp(2.0005f*p)+.27f*sinp(3.0031f*p)+.12f*sinp(4.0079f*p);
     float hammer=.19f*sinp(5.019f*p)+.098f*sinp(7.04f*p)+.067f*randf();
     s=expn((.71f+16.f*dt)*t)*fund+expn(2.94f*t)*harm*(.42f+2.25f*v.vol)+expn(23.f*t)*hammer;
     s+=expn(1.53f*t)*.12f*sinp(p*.9974f+.041f*sinp(p*2.));break;}
    case Tom:{
     dt=v.dt*(1+.63f*expn(t*29));s=(sinp(p)+.36f*sinp(1.57f*p))*expn(11.4f*t);break;}
    case Shake:case Cymbal:{
     float n=randf();v.a+=.61f*(n-v.a);v.b+=.44f*(v.a-v.b);
     float hiss=(n-v.a)+.54f*(v.a-v.b);
     float metal=.23f*sinp(5162*t+.89f*sinp(6131*t))+.15f*sinp(7733*t+.9f*sinp(3207*t));
     s=hiss*(.75f+metal)*expn((v.mode==Shake?18.9f:1.81f)*t);break;}

   }
   v.phase+=dt;if(v.mode!=Kick){
    float value=s*v.vol*e;
    float left=value*(.72f-.46f*v.pan),right=value*(.72f+.46f*v.pan);
    l+=left;r+=right;a+=left*v.send;b+=right*v.send;
   }
   if(++v.age>=v.life)v.mode=0;
  }
  if(pos%STEP==0&&(drum(pos/STEP)&1))duck=.52f;
  duck*=.99971f;
  float echoL=dl[delayL],echoR=dr[delayR];
  dl[delayL]=b+.37f*echoR;dr[delayR]=a+.33f*echoL;
  if(++delayL>=18000)delayL=0;if(++delayR>=12000)delayR=0;
  float sum=0;for(int j=0;j<8;j++){float& c=filt[j];c+=.53f*(comb[j][idx[j]]-c);sum+=c;}
  for(int j=0;j<8;j++){
   float inp=(j&1?a+.29f*echoL:b+.29f*echoR);
   comb[j][idx[j]]=(j&2?inp:-inp)*.61f+.837f*(.25f*sum-filt[j]);
   if(++idx[j]==lens[j])idx[j]=0;
  }
  float wl=.25f*(filt[0]-filt[1]+filt[2]-filt[6]),wr=.25f*(filt[4]-filt[3]+filt[7]-filt[5]);
  l=dry+(l+.225f*echoL+.81f*wl)*(1-.61f*duck);r=dry+(r+.225f*echoR+.81f*wr)*(1-.61f*duck);
  hpL=.9988f*hpL+l-prevL;hpR=.9988f*hpR+r-prevR;prevL=l;prevR=r;
  float fade=sat((LENGTH-pos)/121000.f)*sat(pos/3600.f);
  out[frame*2]=.91f*soft(1.28f*hpL)*fade;out[frame*2+1]=.91f*soft(1.28f*hpR)*fade;
 }
 return count;
}
static float data[12];
API(cues) float* cues(u32 sample){
 int step=sample/STEP;
 float time=float(sample)/RATE;
 float K=0,S=0,P=0,M=0,H=0;
 for(int j=step;j>=0&&j>step-6;j--){
  int d=drum(j);float age=(sample-j*STEP)/48000.f;
  int b=j/16,i=j%16;
  float p=age-behind(Pluck,j)/48000.f,m=age-behind(Lead,j)/48000.f,s=age-behind(Snare,j)/48000.f;
  if(!P&&plucked(b,i)&&p>=0){P=expn(p*12.f);H=float(i)/16;}
  if(!M&&leads(b,i)&&m>=0)M=expn(m*4.6f);
  if((d&1)&&!K)K=expn(age*10.f);
  if((d&2)&&!S&&s>=0)S=expn(s*14.f);
 }
 data[0]=time;data[1]=K;data[2]=S;data[3]=expn((sample%STEP)/6800.f);
 data[4]=float(sample%BAR)/BAR;data[5]=expn((sample%BAR)/18000.f);
 data[6]=float(step/16);data[7]=float((step/16)<90?progression[step/16]:0);
 data[8]=P;data[9]=M;data[10]=H;
 return data;
}
