// 熵光 II. 16 positions per bar. Kick, plucks and theme events are shared with the visual score.
static constexpr int chords[][7]={
 {37,49,52,56,59,64,68}, // C#m7
 {33,45,52,56,61,64,71}, // Amaj9
 {40,47,52,56,59,66,68}, // Eadd9
 {35,47,51,54,59,63,66}, // B
 {30,49,54,57,61,64,68}, // F#m9
 {32,47,51,56,59,63,68}, // G#m
 {33,49,52,57,61,64,69},
 {35,47,54,59,61,66,71},
 {37,49,52,56,61,63,68},
 {28,47,52,56,59,64,68}
};
static constexpr int progression[90]={
 0,0, 8,8,1,1,2,2,7,3,
 0,0,1,1,2,2,7,3, 4,4,1,1,7,3,7,
 0,1,2,3,4,1,7, 0,1,2,3,4,6,7,3,
 1,1,2,2,4,4,7,3, 0,1,2,3,4,1,2,7, 4,6,7,3,
 0,1,2,3,4,6,7,3, 0,1,2,3,4,1,7,3, 4,1,7,3,
 0,0,1,1,2,2,7,8,8,8
};
static inline bool chapter(int b){return b==0||b==10||b==25||b==40||b==60||b==80;}
static int drum(int step){
 if(step<0||step>=1440)return 0;
 int b=step>>4,i=step&15;
 if(b>=80)return b==80&&i==0;
 if(b>=74)return b==74?i==0||i==7:b==75?i==2:false;
 if(b<6)return 0;
 bool four=(b>=25&&b<40)||(b>=52&&b<78);
 bool rest=(b==24||b==39||b==59||b==79);
 if(rest&&i>=12)return 0;
 if(b>=40&&b<44)return 0;
 bool k=four?i%4==0:(i%8==0);
 bool sn=(b>=14&&b<40||b>=48)&&i%8==4;
 return k+2*sn;
}
static bool plucked(int b,int i){
 if(b<6||b>=74||b>=40&&b<44)return false;
 if((b==24||b==39||b==59||b==79)&&i>=12)return false;
 if(b<10||b>=44&&b<48)return i==2||i==10;
 if((b%4==3||b%8==6)&&i>=10)return false;
 if(b>=56&&b<76||b>=28&&b<39)return !(i&1)&&!((i==4||i==12)&&b%2);
 return i%4==2;
}
struct Phrase {int pitch,length;};
// A four-note question. Leave a breath at the cadence. In the last act the
// answer falls to the octave below, this time without percussion.
static Phrase phrase(int b,int i){
 if(b<10||b>=87)return {};
 constexpr int notes[8][5]={
 {68,71,73,0,0},{0,76,73,71,0},{68,0,66,0,64},{66,0,0,0,63},
 {64,66,69,0,0},{0,73,0,76,0},{78,0,76,73,71},{66,0,0,0,0}
 };
 constexpr int rhythm[4][5]={{0,4,8,12,14},{0,3,6,10,14},{0,4,7,10,13},{0,3,8,11,14}};
 int j=(b-(b<25?10:b<32?25:b<40?32:b<48?40:b<60?48:b<80?60:80))&7;
 const int* c=chords[progression[b]];
 if(b>=74&&b<76)return {};
 if(b>=76&&b<80)return {b==76?i==0?68:i==6?71:i==10?73:0:b==77&&i==3?76:b==78&&i==0?66:0,6};
 if(b==24||b==31||b==39||b==59)return {i?0:66,8};
 if(b<25||b>=80||b>=40&&b<48){
  if(j==0)return {i==0?68:i==6?71:i==10?73:0,6};
  if(j==1)return {i==3?76:i==10?71:0,7};
  if(j==7)return {};
  if(b>=84)return {i==0?c[4]:i==6&&b==84?64:i==11&&b==85?63:0,8};
  return {i==0?c[j==4?2:4]+12:i==(j&1?11:7)&&j!=5?c[3]+12:0,8};
 }
 if(b>=56&&b<60||b>=76)return {i==0?c[3]+12:i==11&&(b==57||b==77)?c[2]+12:0,10};
 int r=(j+(b>=60?1:0))&3;
 for(int m=0;m<5;m++)if(i==rhythm[r][m]){
  int n=notes[j][m];
  if(b>=68&&m==2&&j<6)n=c[4]+12;
  if(b>=48&&b<56&&j==3&&m==4)n=0;
  int next=m+1;while(next<5&&!notes[j][next])next++;
  return {n,(next==5?16:rhythm[r][next])-i};
 }
 return {};
}
static bool leads(int b,int i){return phrase(b,i).pitch>0;}
static void event(int s){
 int b=s>>4,i=s&15;
 if(b>=88)return;
 const int* c=chords[progression[b]];int root=c[0];
 bool quiet=b<10||b>=74,breakdown=b>=40&&b<48;
 bool high=b>=60&&b<74, strong=high||b>=25&&b<40;
 bool lift=b==24||b==39||b==59;
 int drumEvent=drum(s);
 if(b==73&&(i==0||i==6||i==12))start(Rust,25,.142f,-.48f+.08f*i,3.86f,.054f,3.75f,.67f);
 if(b==75&&i==8)start(Air,32,.107f,.22f,1.06f,.91f,.11f,.67f,-1);
 if((b==40||b==47||b==50||b==57||b==66)&&i==0)start(Rust,root,.063f,.41f,3.26f,.04f,2.84f,.52f);
 if((b==82||b==84)&&i==0)start(Water,61,.042f,b==82?-.61f:.57f,6.1f,1.26f,3.76f,.74f);
 if(b==83&&(i==0||i==2||i==5||i==10))start(Drop,73+(i==2?3:i==5?7:i==10?12:0),.15f/(1.f+.37f*i),.51f-.104f*i,.77f,.0007f,.74f,.61f);
 if(i==0){
  bool change=!b||progression[b]!=progression[b-1]||chapter(b)||b==87;
  if(change&&b!=74&&b!=75){
   float len=progression[b]==progression[b+1]?4.f:2.f;
   for(int j=1;j<=5;j++)
    start(Pad,c[j],(quiet?.052f:.061f)*(j==1?1.1f:.91f),(j%2?-.77f:.77f)*(.47f+j*.1f),len+.89f,quiet?.74f:.28f,.994f,.58f,j*.17f);
   start(Cello,root,quiet?.091f:.070f,-.03f,len+.42f,.12f,.56f,.19f);
   if(b>=16&&b<80){
    start(Strings,c[3],.058f,-.66f,len+.55f,.36f,.69f,.51f,.22f);
    start(Strings,c[4]+12,.031f,.67f,len+.59f,.45f,.79f,.54f,.64f);
   }
   if(b>=36&&b<49||b>=64&&b<76||b>=81){
    start(Choir,c[2],.054f,.32f,len+.91f,.62f,1.12f,.62f,.21f);
    start(Choir,c[4],.052f,-.35f,len+.99f,.54f,1.22f,.58f,.74f);
   }
  }
  if(chapter(b)||b==18||b==32||b==48||b==68||b==76){
   start(Air,46,b>=80?.046f:.082f,0,3.85f,.004f,3.35f,.65f,1);
   start(Timp,root,b==0?.24f:b>=80?.117f:.18f,0,2.1f,.003f,1.74f,.22f);
   start(Bell,c[3]+12,.100f,-.32f,3.7f,.002f,3.3f,.64f);
   if(b>=25&&b<74)start(Cymbal,56,.107f,.37f,2.98f,.001f,2.51f,.47f);
  }
  if(b<80&&chapter(b+2))start(Air,47,.128f,.12f,4.01f,3.86f,.08f,.42f,-1);
 }
 if(i==11&&b%4==2&&strong)start(Snare,52,.054f,-.34f,.16f,.004f,.13f,.54f);
 if(i==15&&b%8==3&&high)start(Tom,c[2],.154f,-.28f,.347f,.012f,.29f,.35f);
 if(drumEvent&1)start(Kick,31,(b==74?(i?.282f:.361f):b==75?.197f:quiet?.31f:breakdown?.34f:(high?.704f:.59f)*(i==0?1.f:i==8?.93f:.825f)),0,.416f,.0007f,.07f,.016f);
 if(drumEvent&2)start(strong?Clap:Snare,55,(high?.312f:.241f)*(i==4?.887f:1.f),.01f,.34f,.0008f,.19f,.28f);
 if(lift&&i==14)start(Tom,c[1],.15f,-.09f,.249f,.001f,.17f,.29f);
 if(lift&&i==12)start(Tom,c[2],.19f,.19f,.281f,.001f,.21f,.29f);
 if(b>=10&&b<74&&!breakdown&&!(lift&&i>=12)){
  if(i%4==2&&!(b%4==3&&i>9))start(Hat,64,high?.094f:.062f,(i&4)?.3f:-.32f,.17f,.002f,.142f,.14f,.73f);
  else if(b>=18&&i%2==0)start(Hat,68,i==0?.034f:.022f,-.18f,.069f,.001f,.05f,.19f,.07f);
  if((strong||b>=54)&&i%2&&!(b%4==3&&i>9))start(Shake,67,i%4==3?.046f:.025f,.45f*randf(),.105f,.012f,.09f,.2f);
 }
 if(!quiet&&!(lift&&i>=12)){
  if(strong||b>=52){
   if(i%4==2)start(Bass,root,i==2?.23f:.186f,0,.239f,.008f,.052f,.045f);
   if(i==15&&high&&(b%4==1))start(Bass,root+12,.089f,0,.111f,.009f,.057f,.11f);
  }else if(i%8==0)start(Bass,root,breakdown?.104f:.169f,.02f,.894f,.024f,.231f,.093f);
 }
 if(b<=1){
  int key=b==0?i==0?68:i==6?71:i==10?73:0:i==3?76:i==10?71:0;
  if(key)start(Piano,key,.129f,-.11f,3.03f,.01f,2.76f,.65f);
 }else if(b<10&&i==0){
  start(Piano,c[b%2?4:3]+12,.164f,.23f,3.77f,.006f,2.8f,.58f);
  if(!(b&1))start(Piano,c[2],.19f,-.34f,3.89f,.005f,2.7f,.55f);
 }
 if(plucked(b,i)){
  constexpr int arp[8]={1,3,2,4,1,5,4,3};
  int pitch=c[arp[(i/2+(b%2?4:0))&7]];
  float accent=(i%4==2?.96f:.53f)*(.89f+.12f*sinp(s*.0234375f));
  start(Pluck,pitch,(strong?.115f:.117f)*accent,.65f*sinp(.03125f*s),.71f,.003f,.57f,.44f);
  if((b>=16&&b<40||b>=52&&b<78)&&i%8==6)start(Shimmer,pitch+12,.048f,(i<8?1:-1)*.63f,1.18f,.025f,.98f,.63f);
 }
 auto line=phrase(b,i);
 if(line.pitch){
  float touch=(i==0?1.f:i%4?.77f:.88f)*(.91f+.16f*sinp(.0078125f*s-.21f));
  if(b>=25&&b<40||b>=48&&b<74){
   float len=line.length*.125f;
   start(Lead,line.pitch,touch*(high?.149f:.119f),-.096f,len+.12f,.032f,.185f,.48f,randf());
   if(i==0||len>.49f)start(Strings,line.pitch-12,.062f*touch,.33f,len+.21f,.103f,.23f,.46f,.36f);
   if((b>=48&&b<56||b>=68)&&i==0)start(Piano,line.pitch-12,.136f,.27f,1.89f,.005f,1.43f,.53f);
   if(high&&i==0)start(Bell,line.pitch+12,.061f,-.43f,1.51f,.003f,1.26f,.57f);
  }else{
   start(Piano,line.pitch,.211f*touch,-.07f,2.64f,.004f,1.9f,.52f);
   if(i==0)start(Bell,line.pitch+12,.036f,.38f,2.38f,.003f,1.84f,.62f);
  }
 }
 // A changing inner voice answers in the space between melodic phrases.
 if((b>=8&&b<25||b>=40&&b<48||b>=80)&&((i==5&&b%2)||(i==13&&b%2==0)||(i==9&&b%4==1))){
  start(Piano,c[i==9?4:i==5?2:3],i==5?.12f:.078f,.42f,2.46f,.008f,1.94f,.64f);
 }
 if(b==83&&i==0){
  start(Bell,85,.102f,-.11f,4.9f,.006f,4.62f,.79f);
  start(Timp,33,.097f,0,2.66f,.003f,2.34f,.52f);
 }
 if((b==84||b==86)&&(i==0||i==1||i==3||i==5)){
  int voice=i==0?1:i==1?2:i==3?4:5;
  start(Piano,c[voice],.125f-.011f*i,(i-3)*.127f,4.28f,.009f,3.43f,.68f);
 }
 if(b==87&&i==0){
  start(Bell,73,.151f,0,4.91f,.003f,4.3f,.67f);
  start(Piano,61,.22f,0,4.94f,.004f,4.4f,.61f);
 }
}
