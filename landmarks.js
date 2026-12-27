// Parts share the existing box layout. The last four fields describe
// the local pivot, parent or animation channel used in a particular set.
function landmarks(){
 const dock=[],metro=[],shore=[],wild=[];
 let parts=dock;
 const box=(x,y,z,w,h,d,m=0,a=0,b=0,c=0,g=0,j=0)=>parts.push(x,y,z,a,w,h,d,m,b,c,g,j);
 const beam=(x,y,u,v,z,w,d,m=0)=>box((x+u)*.5,(y+v)*.5,z,Math.hypot(u-x,v-y)+w*.44,w,d,m,Math.atan2(v-y,u-x));
 const sides=[-1,1];
 // Two pressurised rings around the spindle and counterweighted solar booms.
 for(let i=0;i<72;i++){
  const a=tau*i/72;
  for(let r of [.76,1]){
   const rib=(dr,z,w,h,d,k)=>box((r+dr)*cos(a),(r+dr)*sin(a),z,w,h,d,k,a+tau*.25,1);
   rib(0,0,r*.088,.089,.177,i%6?0:1);
   rib(.006,-.095,r*.071,.015,.014,i%4===0?2:3);
   if(i%3===0)rib(.061,0,.043,.088,.22,1);
   if(i%12===0)rib(-r*.5,0,.053,r,.08,0)
  }
  if(i%6===0)box(.18*cos(a),.18*sin(a),0,.11,.084,1.11,1,a+tau*.25,1);
 }
 box(0,0,0,.18,.18,2,3);
 for(let s of sides){
  for(let i=0;i<8;i++){
   let r=.35-.025*i;
   box(0,0,s*(.49+.061*i),r,r,.05,i%3?0:2,i*.21)
  }
  box(s*1.38,0,-.72,2.72,.046,.054,0);
  for(let j=0;j<6;j++){
   const x=s*(1.01+j*.305);
   for(let k of sides){
    box(x,.29*k,-.72,.285,.487,.018,4);
    box(x-.151,.29*k,-.72,.019,.556,.023,1);
    box(x,.549*k,-.72,.301,.024,.038,1);
   }
   box(x,0,-.72,.209,.029,.068,j%2?1:2);
  }
 }
 parts=metro;
 // Twin cable stays over the canal. Overhead line carries a six-car tram.
 for(let z of [2.3,110]){
  const deck=6.33;
  box(0,deck,z,10.3,.36,1.3,3);
  for(let side of sides){
   const v=z+.57*side;
   box(0,deck-.13,v,10.5,.071,.18,2);
   box(0,deck+.23,v,10.4,.067,.094,1);
   for(let j=-20;j<=20;j++){
    let x=j*.245;
    box(x,deck-.24,v,.018,.28,.031,0);
    if(j%3===0)box(x,deck+.27,v,.108,.025,.041,2)
   }
   for(let k of sides){
    let x=k*3.12;
    box(x,5.16,v,.33,10.71,.35,3);
    box(x,deck+3.67,v,.106,2.44,.145,1);
    box(x,deck+4.95,v,.106,.142,.145,5);
    for(let j=1;j<16;j++){
     let u=j*.193;
     const y=deck+.43+.35*j/16;
     beam(x,deck+4.68-j*.084,x-k*u,y-.39,v,.035,.039,j%4?0:2);
     if(j<9)beam(x,deck+4.68-j*.12,x+k*.22*j,deck+.1,v,.024,.024,0)
    }
   }
  }
  for(let j=0;j<6;j++){
   const car=(x,y,w,h,d,m)=>box(x,deck+.29+y,z,w,h,d,m,0,1,j,z);
   car(0,.32,1.30,.54,.761,1);
   car(0,.44,1.19,.182,.773,3);
   car(0,.122,1.26,.04,.794,1);
   car(0,.04,1.18,.073,.51,3);
   for(let n=-2;n<=2;n++)car(n*.23,.429,.179,.147,.787,2);
   if(j===0)car(.63,.24,.027,.06,.69,2)
  }
 }
 // Fast traffic on the existing circular viaducts. Angular spacing is in radians.
 for(let r of [74,87,146])for(let j=0;j<26;j++){
  const carriage=(y,w,h,d,m)=>box(0,r*.26+1.39+y,0,w,h,d,m,0,2,j,r);
  carriage(.83,3.1,1.42,1.73,0);
  carriage(1.02,2.86,.51,1.78,3);
  carriage(1.01,2.53,.35,1.81,2);
  carriage(.23,3.12,.09,1.78,1)
 }
 // Rooftop wind farms. The three swept blades taper out to warning lights.
 for(let i=0;i<16;i++){
  let side=i%2?1:-1;
  let x=side*(i%3?27:46),z=7+Math.floor(i/2)*19+(side>0?10:0),y=30+8*sin(i*3.5);
  box(x,y*.5,z,.57,y,.57,0);
  box(x,y-3,z,.65,2,.66,1);
  box(x,y,z,1.33,1.27,3.32,3);
  box(x,y,z-1.8,.78,.78,.51,1);
  box(x,y+.77,z,.16,.16,.21,5);
  for(let j=0;j<3;j++)for(let k=0;k<8;k++){
   let a=tau*j/3+.012*k;
   box(x,y,z-1.94,.711-.06*k,.94,.136,k===7?5:k===6?3:0,a,3,k+.76,i);
  }
 }
 // The bridge of each airship is suspended by pairs of brass struts.
 for(let i=0;i<2;i++){
  const s=i?-1:1;
  const part=(x,y,z,w,h,d,m,a=0)=>box(x*s,y,z,w,h,d,m,a*s,4,i);
  part(.27,-1.91,0,4.68,.57,1.16,3);
  part(.27,-2.19,0,4.43,.13,1.24,1);
  part(.47,-2.31,0,3.07,.17,.84,0);
  part(2.71,-1.91,0,.44,.31,.77,1);
  part(2.97,-1.89,0,.11,.19,.59,2);
  for(let k=-6;k<8;k++){
   part(k*.306,-1.92,0,.252,.229,1.19,2);
   part(k*.306,-2.08,0,.046,.115,1.21,1)
  }
  for(let u of sides){
   part(0,-1.66,u*.531,4.91,.062,.072,1);
   for(let k=-2;k<3;k++)part(k,-1.39,u*.47,.078,.72,.08,1,-k*.24);
   part(-2.19,-1.78,u*.81,1.18,.43,.44,0);
   part(-2.32,-1.78,u*.81,.08,.48,.47,2);
   part(-2.87,-1.78,u*.81,.42,.154,.16,1);
   for(let j=0;j<3;j++)box(-3.01*s,-1.78,u*.81,.089,.78,.154,0,0,5,i,tau*j/3)
  }
  part(.19,1.76,0,.04,.66,.04,1);
  part(.19,2.12,0,.13,.12,.13,5);
 }
 parts=shore;
 // Fractured viaduct. Individual voussoirs follow the arch, with a
 // crumbling terminal pier facing the central island.
 const spawn=(x,y,z,w,h,d,f,theta=0,a=0,b=0)=>wild.push(x,y,z,theta,w,h,d,f,random(),a,b,0);
 const rubble=(x,z,r,h)=>spawn(x,-.157,z,r,h,r*(.58+.67*random()),0,random()*tau);
 const pine=(x,y,z,h)=>spawn(x,y,z,h*(.122+random()*.143),h,h*.13,1,random()*tau);
 for(let j=0;j<=4;j++){
  const x=-5.94-2.8*j,z=4.7;
  const height=j===0?1.42:2.14;
  for(let n=0;n<9;n++)box(x,(n+.5)*height/9-.156,z,.56-.021*n,height/9+.01,.68,0,.022*(random()-.5));
  box(x,height-.13,z,.77,.175,.83,1);
  for(let k of sides){
   for(let n=0;n<4;n++)box(x+k*.25,n*.26,z,.16,.26,.79,0,(random()-.5)*.052);
  }
  if(j===4)break;
  for(let k=j?0:12;k<16;k++){
   const a=(k+.5)*tau/32;
   const r=1.398;
   const u=x-1.4+r*cos(a),v=1.56+r*sin(a);
   box(u,v,z,.303,.36,.68,0,a+tau/4);
   box(u,v,z-.34,.257,.287,.053,k%8?1:2,a+tau/4);
   if(!j)continue;
   let top=3.07+random()*.115;
   box(u,(v+top)*.5,z,.275,top-v,.55,0);
   if(k%2===1){
    let h=random()*.94;
    box(u,top-h*.52,z-.39,.047,h,.058,3);
    for(let e=0;e<6;e++)box(u+.094*sin(23*e),top-h*e/6,z-.445,.131,.119,.092,3,random()*tau)
   }
  }
  if(j){
   box(x-1.4,3.19,z,2.8,.15,.79,1);
   for(let i=0;i<7;i++)box(x-.4*i,3.38,z,.243,.08+.16*random(),.59,0,random()*.19)
  }
 }
 // Mossy columns on the opposite bank. Tilted drums and fluted shafts.
 for(let i=0;i<5;i++){
  const x=5.06+i*.612,z=5.02+i*.19,h=[.63,1.34,1.29,1.61,.48][i];
  box(x,.07,z,.471,.47,.52);
  for(let d=0;d<6;d++)box(x,.22+h*(d+.5)/6,z,.246,h/6,.263,0,.031*(random()-.5));
  for(let d=0;d<10;d++){
   let a=tau*d/10;
   box(x+.135*cos(a),h*.5+.19,z+.135*sin(a),.065,h,.065,1);
  }
  for(let j=0;j<3;j++){
   const w=.45-j*.041;
   box(x,.24+j*.05,z,w,.049,w,1);
   if(i>0&&i<4)box(x,h+.31-j*.05,z,w,.052,w,1);
  }
  box(x,h+.35,z,.389,.038,.41,3);
  for(let j=0;j<9;j++){
   let u=random()*.48;
   box(x-.14+random()*.29,h+.33-u*.5,z-.206,.038,u,.044,3,random()*.13)
  }
 }
 beam(5.46,1.75,6.58,1.61,5.32,.177,.47);
 beam(6.58,1.58,6.47,1.86,5.55,.108,.21,1);
 for(let [x,z,r,count] of [[-12,4.49,7.1,119],[6.28,5.26,2.47,45],[10,9.6,6.73,116],[-8.6,12.1,5.4,88],[-5.36,.79,2.1,27],[4.66,-.6,1.03,17]]){
  for(let i=0;i<count;i++){
   let u=random()*2-1,d=random()*2-1;
   const h=(1.-u*u)*(.18+.36*random())+.08,a=x+r*u,b=z+d*1.24;
   rubble(a,b,.22+.51*random(),h);
   if(random()<.66&&Math.abs(a)>3.97&&(Math.abs(a-5.65)>1.54||b>6.5))pine(a,h*.26-.156,b,.24+1.49*random()**2);
  }
 }
 // Reeds and lily beds around the islands. Buds emerge from successive
 // expanding ripples. All petals in a single whorl share a birth time.
 for(let i=0;i<25;i++){
  const side=i%2?1:-1;
  let x=side*(1.22+2.37*random()),z=.26-3.33*random();
  for(let k=0;k<9;k++){
   let a=random()*tau,u=x+.56*cos(a),v=z+.36*sin(a);
   let r=.056+random()*.163;
   spawn(u,-.148,v,r,.031,.81*r,2,a);
   if(k<2){
    let phase=166.37+Math.hypot(u,v)*.992+random()*.81;
    for(let j=0;j<14;j++){
     let m=j<7?.079:.054;
     spawn(u,-.116,v,m,m,m*.56,3,j*tau/7+(j<7?0:.38),phase,j<7?.17:.63)
    }
   }
  }
 }
 for(let j=0;j<36;j++){
  const x=(j%2?1:-1)*(1.63+2.7*random()),z=.94-3.29*random();
  for(let i=0;i<10;i++){
   let h=.123+.37*random();
   spawn(x+.35*(random()-.5),-.182,z+.2*random(),h*.56,h,.016+random()*.021,4,random()*tau)
  }
 }
 // Two unequal chevrons of birds take flight from behind the island.
 for(let i=0;i<19;i++){
  const row=i<12?0:1,k=i-12*row;
  const wing=k%2?1:-1;
  const x=k*.588+row*6.1+.67*random();
  const y=.165*k+.26*random()+row*1.79;
  const z=6.2+wing*k*.649+row*6.9;
  const r=.274+.096*random();
  for(let j=5;j<=7;j++)spawn(x,y,z,r,r,r,j,0,i,row)
 }
 // Subalpine forest. Both roots and ridge use the same height field.
 for(let j=0;j<1260;j++){
  let theta=(random()-.52)*2.79;
  let row=.15+random()*.66;
  let h=.26+random()**2*1.41;
  spawn(theta,0,row,.187*h,h,.181*h,8,random()*tau);
 }
 // Lichen-covered talus, loose gravel and low flowers around the living island.
 for(let j=0;j<580;j++){
  const a=random()*tau,r=.76+.34*random(),k=random();
  const x=1.698*r*cos(a),z=1.244*r*sin(a);
  const s=(.023+.165*k**4)*(.76+.39*sin(5*a)+.28*sin(11*a));
  spawn(x,0,z,s,s*(.39+.41*random()),s*(.64+.37*random()),9,random()*tau)
 }
 for(let j=0;j<63;j++){
  const a=random()*tau,r=.41+.543*random();
  const x=1.59*r*cos(a),z=1.13*r*sin(a);
  const hue=random(),h=.081+.184*random();
  const bud=168.15+1.34*r+random()*1.62;
  spawn(x,0,z,.004,h,.004,10,hue,bud,hue);
  for(let l=0;l<5;l++){
   spawn(x,0,z,.023+.014*hue,h,.021,11,l*tau*.2+hue,bud,hue)
  }
 }
 // Racemes bud at existing branch nodes. A few flowers detach into the wind.
 for(const [x,y,z,k] of twigTips){
  let hanging=k===6&&y<2.28&&Math.abs(x)>.62&&random()<.167;
  if(k===6&&!hanging||k===8&&random()>.12)continue;
  const start=(hanging?170.62:171.59)+random()*1.37;
  const phase=tau*random();
  const len=hanging?.217+.436*random():.047+.063*random();
  const count=hanging?14:4;
  spawn(x,y,z,.003,len,0,12,phase,start,hanging?1:0);
  for(let i=0;i<count;i++){
   const fraction=.12+.88*i/(count-1);
   const r=(.034-.018*fraction)*(.73+.47*random());
   spawn(x,y,z,r,len,fraction,13,phase,start,hanging?1:0)
  }
 }
 for(let i=0;i<132;i++){
  const [x,y,z]=twigTips[Math.floor(random()*twigTips.length)];
  const r=.012+.019*random();
  spawn(x,y,z,r,r,r*.69,14,random()*tau,171.54+random()*3.18,i)
 }
 // Certain petals land on the lake in the foreground on eighth notes.
 const tips=twigTips.filter(p=>p[2]<-.48&&p[1]<2.5);
 for(let j=0;j<12;j++){
  let [x,y,z]=tips[Math.floor(random()*tips.length)];
  spawn(x,y,z,.041,.039,.034,14,tau*random(),170.625+.25*j,132+j)
 }
 // Fiddleheads, little leaflets unfolding along each stem.
 for(let j=0;j<23;j++){
  let a=tau*j/23,r=.27+.64*random(),x=r*1.49*cos(a),z=r*1.14*sin(a);
  for(let n=0;n<3;n++){
   let h=.113+.204*random(),u=a+2.1*n;
   let time=167.03+r*1.23+.43*random();
   for(let k=0;k<=12;k++)spawn(x,0,z,.008,h,1,15,u,time,k)
  }
 }
 const base=wild.length;
 for(let j=0;j<11;j++){
  const anchor=wild.slice(base-156*(j*6+2));
  const s=.036+.04*random();
  for(let k=0;k<5;k++)spawn(anchor[0],0,anchor[2],s,s,s,16,j*2.4,168.3+.25*j,k)
 }
 // New growth trickles from the tops of the broken arches and columns.
 for(let j=0;j<48;j++){
  let span=j<29,k=(j-29)%3;
  const x=span?-8.91-random()*6.18:5.672+k*.612+random()*.32-.15;
  const z=span?4.268:4.925+k*.19;
  const h=span?3.23:[1.68,1.64,1.96][k];
  const len=.29+random()*(span?1.32:.61),a=random()*tau;
  const t=168.69+.15*Math.abs(x)+.69*random();
  for(let n=0;n<=9;n++)spawn(x,h,z,.017,len,1,17,a,t,n)
 }
 return [dock,metro,shore,wild].map(a=>new Float32Array(a))
}
