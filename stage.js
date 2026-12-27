// Seeded architecture. The same assembly recurs at three radically different scales.
let seed=47731;
function random(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
const tau=Math.PI*2, {sin,cos,abs,pow,min,max,sqrt}=Math;
function machine(){
 const blocks=[];
 for(let j=0;j<3;j++){
  const rows=[17,12,10][j],r=[.68,.935,1.21][j],spin=[.63,-.39,.225][j];
  for(let y=0;y<rows;y++){
   const lat=((y+.5)/rows-.5)*Math.PI;
   const m=max(6,2*Math.floor(rows*cos(lat)*(j===0?1.12:1.6)));
   const w=r*tau*cos(lat)/m,h=r*Math.PI/rows;
   for(let a=0;a<m;a++){
    let angle=tau*(a+.48*(y%2))/m;
    let rd=random(),dep=.045+random()*.078;
    if(j===2&&((a+y*2)%9<3||y===5||y===4||y===1))continue;
    if(j===1&&((a+3*y)%11<2||y===7))continue;
    const tile=(rad,W,H,D,style,delta=0,dlat=0)=>blocks.push(angle+delta,lat+dlat,rad,j,W,H,D,style,rd,spin,0,0);
    tile(r,w*(j===0?1.08:.95),h*.90,dep,j===0?4:j===1?(rd<.27?1:0):rd<.25?1:rd<.58?2:3);
    if(j>0){
     tile(r+dep*.55,w*.84,h*.70,.024,j===1?3:rd<.22?1:0);
     if(rd>.34)tile(r+dep*.55+.019,w*.57,.012,.019,rd>.94?5:rd>.83?4:2,0,-.023);
     if(rd<.31)for(let g=-1;g<2;g++)tile(r+dep*.55+.016,w*.13,h*.50,.024,rd<.085?4:1,w*g*.206/(r*cos(lat)));
    }
   }
  }
 }
 for(let z=0;z<7;z++){
  const r=1.54+z*.143+(z===6?.32:0);
  const m=100+z*14,w=tau*r/m;
  for(let j=0;j<m;j++){
   const a=tau*j/m,rd=random();
   if(z>0&&z!==5&&j%43>32)continue;
   const ring=(rad,y,width,height,thick,style)=>blocks.push(a,y,rad,z+3,width,height,thick,style,rd,(z%2?1:-1)*(.13+z*.051),z*.51-.82,(z%2?-.08:.11)*(1+z*.3));
   ring(r,0,w*1.013,z===0?.122:.042,z%3===0?.065:.033,z===5?1:3);
   ring(r+.022,z%2?.013:-.012,w*.963,.012,.012,(j+3*z)%17===0?5:z===0?4:1);
   if(z<5&&j%3===0)ring(r+.056,0,w*.45,.088,.082,rd>.77?1:2);
   if((z===1||z===3||z===5)&&j%2===0){
    for(const s of [-1,1]){
     ring(r+.008,s*.022,w*.91,.021,.047,1);
     ring(r+.029,s*.031,w*.52,.041,.069,rd>.83?5:2);
     ring(r+.037,s*.031,w*.28,.052,.049,3);
    }
   }
   if(z===6&&j%5===0)ring(r+.053,0,.011,.015,.127,rd>.6?4:1);
  }
 }
 return new Float32Array(blocks)
}
let localCount;
function city(){
 const blocks=[];
 function box(x,y,z,w,h,d,style,seed,tone,lane=0,length=0){
  blocks.push(x,y,z,0,w,h,d,style,seed,tone,lane,length)
 }
 for(let j=-10;j<43;j++)for(let k=-13;k<=13;k++){
  if(k===0)continue;
  const s=random(),b=random();
  let x=Math.sign(k)*(Math.abs(k)*3.94+1.13)+random()*.48;
  let z=j*4.22+random()*.67;
  let h=1.9+pow(random(),2.2)*(abs(k)<2?11:18)+sin(j*.78+k*.91)*1.61;
  let w=1.54+1.94*random(),d=1.98+1.77*random();
  if(abs(k)===2&&j%7===0){h=23+random()*5;w=3.45;d=3.41}
  if(abs(k)===1&&j%5===0){h=13+6*random()}
  if(j>20&&abs(k)<4)h*=.82;
  if(j<21&&j>10&&abs(k)<3)h*=.77;
  const add=(dx,dy,dz,W,H,D,mat)=>box(x+dx,dy,z+dz,W,H,D,mat,s,b);
  add(0,h*.5,0,w,h,d,0);
  add(0,h+.09,0,w+.04,.18,d+.04,1);
  add(0,h+.3,0,w*.84,.28,d*.86,2);
  let top=h+.45;
  if(s>.48){
   const a=h*(.1+random()*.31);
   add(0,h+.22+a*.5,0,w*.67,a,d*.71,0);
   top=h+a+.22;
   add(0,top+.1,0,w*.70,.21,d*.73,2);
   add(0,top-.09,0,w*.705,.033,d*.735,3);
  }
  if(h>7&&s>.38){
   let span=random()*3.7+.56;
   add(0,top+span*.5,0,.072,span,.07,2);
   add(0,top+span,0,.057,.12,.06,3);
   add(.13*w,top+span*.25,.17*d,.15,span*.53,.13,1)
  }
  if(h>6||abs(k)<3){
   add(.42*w,h*.51,0,w*.14,h*.92,d*1.038,2);
   add(-.38*w,h*.42,.28*d,w*.19,h*.84,d*.53,0);
   add(-.507*w,h*.46,.18*d,.085,h*.88,.21,1);
   if(b>.63)add(-.527*w,h*.52,.18*d,.05,h*.54,.042,3);
   if(h>10){
    for(let n=1;n<5;n++)add(0,h*n*.194,0,w+.077,.095,d+.075,2);
   }
  }
  if(j%4===1&&k>1&&s>.56)add(-2.2,h*.52,0,4.6,.29,.51,2);
  if(abs(k)===1&&j%8===0&&j!==0){
   const altitude=8.7+(j%5)*.49;
   add(-x*.49,altitude,0,abs(x)*1.08,.24,.86,1);
   add(-x*.49,altitude-.14,-.36,abs(x)*1.08,.035,.08,3);
  }
  // Service crowns, cooling fins, cable trunks, stacked arcologies and antennas.
  if(abs(k)<=5&&j<32){
   const side=-Math.sign(k),ix=side*w,cy=h*.46;
   for(let l=-1;l<=1;l++){
    add(w*l*.168,top+.32,-.166*d,.115*w,.22+.31*b,.216*d,11);
    add(ix*.52,cy,l*.079*d,.24,h*.87,.136,11);
    if(b>.45)add(ix*.568,cy,l*.079*d,.032,h*.856,.031,10);
   }
   if(h>5){
    add(-ix*.23,top+.6,.165*d,.22*w,1.12,.16*d,2);
    for(let l=0;l<4;l++){
     let ly=top+.58+l*.138;
     add(-ix*.23,ly,.165*d,.24*w,.048,.18*d,11);
    }
    add(-ix*.23,top+1.88,.165*d,.058,1.88,.056,1);
    add(-ix*.23,top+2.84,.165*d,.074,.08,.073,12);
    add(ix*.29,h*.736,-d*.51,.184*w,h*.388,.165,1);
    for(let l=0;l<7;l++)add(ix*.29,h*(.595+.044*l),-d*.54,.17*w,h*.019,.105,10);
    if(s>.52)for(let l=1;l<4;l++){
     let y=h*(.177+l*.162);
     add(0,y,0,w+.26,.27,d+.26,11);
     add(0,y+.158,0,w+.24,.036,d+.24,10);
    }
   }
  }
 }
 // Canal lock. Tilt around Z places each piece tangential to its ring.
 for(let n=0;n<10;n++){
  let z=17+6.4*n;
  for(let j=0;j<48;j++){
   let a=tau*(j+.5)/48;
   function hoop(r,b,h,d,dz,m){
    blocks.push(-r*sin(a),4.05+r*cos(a),z+dz,a,b,h,d,m,(n+1)*.082,(j%12)/12,n,j)
   }
   hoop(3.91,.515,.62,.63,0,8);
   hoop(3.55,.439,.18,.83,0,8);
   hoop(3.59,.406,.042,.037,-.428,9);
   if(j%4===0){
    hoop(3.39,.32,.18,1.1,0,8);
    hoop(3.28,.16,.037,.86,0,9);
   }
   if(j%12===0)hoop(3.83,.085,.11,6.4,3.2,10);
  }
  for(let v of [-1,1]){
   box(v*3.68,2.1,z,.58,4.22,1.38,11,.57,.6);
   box(v*3.32,1.8,z,.065,3.6,.34,10,.57,.1);
  }
 }
 for(let k=0;k<440;k++){
  const lane=(k%2?1:-1)*(.72+random()*1.82),s=random(),y=1.7+random()*5.8;
  box(lane,y,0,.032,.029,.46+random()*1.8,5,s,random(),lane,k%12)
 }
 // Five long-range haulers. The hull narrows in steps into the flight deck.
 for(let j=-2;j<=2;j++){
  const hull=(x,y,z,w,h,d,material)=>box(x,y,z,w,h,d,13+material,.33+.14*j,j<0?.9:.2,j,0);
  hull(0,0,0,1.72,.87,6.7,0);
  for(let i=-4;i<=6;i++){
   let w=2.15-.24*max(0,i);
   hull(0,.05,i*.66,w,.96-.079*max(0,i),.603,2);
   hull(0,.52,i*.66,.64,.21,.54,1);
   if(i<=3)hull(0,-.467,i*.66,1.12,.13,.57,1)
  }
  hull(0,.59,2.9,1.1,.49,1.18,0);
  hull(0,.69,3.51,.88,.158,.061,3);
  hull(0,.88,2.4,.146,.72,.12,2);
  for(let s of [-1,1]){
   hull(.71*s,.02,-3.45,.28,1.,.33,1);
   hull(.369*s,0,-3.39,.553,.599,.155,1);
   for(let k=-2;k<=2;k++){
    hull(.369*s,k*.101,-3.49,.403,.071,.054,3);
    hull(2.31*s,k*.094,-3.678,.435,.063,.053,3);
    hull(s*(.48+.083*k),.541,k*.31-.83,.046,.19,.55,1);
   }
   hull(1.13*s,-.05,-2.37,.181,.55,.48,1);
   hull(1.13*s,-.06,-2.63,.101,.44,.066,3);
   hull(1.69*s,.34,-1.18,.174,.254,1.91,1);
   hull(1.61*s,-.05,-.56,1.99,.24,2.54,0);
   hull(1.77*s,.12,-.25,1.22,.17,2.,2);
   hull(2.31*s,.01,-1.11,.76,.66,4.85,1);
   hull(2.31*s,0.,-3.58,.61,.52,.13,0);
   for(let k=0;k<14;k++){
    let f=1.-k/14;
    hull(2.31*s,0.,-3.78-k*.27,.175*f,.128*f,.271,4)
   }
   hull(2.31*s,.64,-2.97,.126,1.15,.63,2);
   hull(2.31*s,1.13,-3.23,.132,.17,.21,3);
   for(let i=0;i<7;i++){
    hull(2.31*s,.06,.98-i*.66,.865,.69,.447,2);
    hull(2.76*s,.06,.98-i*.66,.07,.16,.31,i%3?0:3);
   }
   hull(1.074*s,.19,-1.71,.039,.078,2.52,3);
  }
 }
 localCount=blocks.length/12;
 const saved=seed;
 // Stagger the peripheral wards and group the tallest spires into citadels.
 for(let j=-21;j<=21;j++)for(let k=-23;k<=23;k++){
  if(abs(j)<5&&abs(k)<10||random()<.21)continue;
  let x=j*13+6*random(),z=68+k*13+6*random(),q=random(),a=random();
  const h=9+22*a*a+48*pow(q,6)*(.6+.39*cos(x*.061+z*.073));
  const w=4+6*random(),d=4+5*random();
  box(x,h*.5,z,w,h,d,18,q,a);
  if(a>.3){
   box(x+w*.46,h*.37,z,w*.16,h*.74,d*1.046,18,q,a);
   box(x-w*.37,h*.418,z,w*.19,h*.836,d*1.11,18,q,a)
  }
  if(h>27){
   box(x,h*1.086,z,w*.57,h*.19,d*.61,18,q,a);
   box(x,h*1.27,z,.24,h*.18,.24,21,q,a);
   box(x,h*1.36,z,.39,.49,.39,20,q,a);
   box(x,h*1.11,z,w*.635,.54,d*.66,21,q,a);
   box(x,h*.967,z,w+.1,.29,d+.1,20,q,a)
  }
 }
 for(let r of [74,87,146,216])for(let j=0;j<144;j++){
  let theta=tau*j/144,h=r*.26;
  const run=(a,b,c,d,k)=>box(a*cos(theta),b,76+a*sin(theta),a*.044,c,d,k,j/144,r,theta+tau/4);
  run(r,h,2.7,4,19);
  run(r,h+.74,.22,4.16,20);
  if(j%4===0&&abs(cos(theta))>.08)run(r,h*.48,h*.95,2.4,21);
  if(j%4===0&&abs(cos(theta))<=.08){
   for(let side of [-1,1])box(side*6,h*.48,76+r*sin(theta),1.28,h*.95,2.4,21,j/144,r);
  }
 }
 seed=saved;
 box(0,-.13,65,1700,.24,1700,7,0,0);
 return new Float32Array(blocks)
}
// A bifurcating crown with a time of emergence on each limb.
// Inside the planetary generator. The last double ring is the stator.
function reactor(){
 const a=[];
 for(let n=-6;n<=6;n++){
  const z=n*1.08;
  for(let i=0;i<56;i++){
   const theta=tau*(i+.5*(n&1))/56,k=random(),bright=i%7===0;
   function box(r,w,h,d,m,off=0){
    a.push(theta,r,z+off,0,w,h,d,m,k,n,i,0)
   }
   box(4.9,.555,.76,1.065,1);
   box(4.43,.46,.18,.94,0);
   box(4.34,.38,.055,.81,2);
   if(n%2===0)box(4.28,.373,.08,.039,3,.32);
   if(!bright){
    box(4.282,.31,.067,.47,0);
    if(i%2===0)box(4.239,.165,.05,.04,4);
   }else{
    box(4.02,.399,.41,.49,1);
    for(let j=0;j<4;j++)box(3.74+.106*j,.432,.072,.64,2)
    box(3.68,.21,.05,.25,3)
   }
  }
 }
 for(let i=0;i<12;i++){
  const angle=i*tau/12;
  function coil(r,w,h,d,m,x=0,z=0){
   a.push(angle,r,z,x,w,h,d,m,i/12,0,i,1)
  }
  coil(3.94,1.06,1.26,1.12,0);
  coil(3.52,.84,1.77,.81,1);
  for(let k=0;k<11;k++){
   coil(2.88+k*.109,.98,.073,.99,2);
   if(k%3===0)coil(2.92+k*.109,.901,.026,.912,3);
  }
  coil(2.77,.67,.34,.72,1);
  coil(2.565,.48,.085,.45,3);
  for(let v of [-1,1]){
   coil(3.09,.106,.82,.18,2,v*.419);
   coil(3.61,.117,.12,8.,3,v*.37);
  }
 }
 return new Float32Array(a)
}
const crownCount=new Uint32Array(49);
let heartwood,twigTips=[];
function tree(){
 twigTips=[];
 const out=[],dense=[],rng=()=>random()-.5;
 function limb(p,d,len,r,g,phase){
  const cuts=g<3?6:3;
  for(let i=0;i<cuts;i++){
   const h=g+i/cuts;
   const y=h*.7+phase;
   d=unit(d.map((x,k)=>x+.22*rng()+(k==1?.046:k==0?.17*sin(y*2.6):.091*cos(y*2))));
   if(g===0)d=unit([.42*cos(h*5.4),1,.28*sin(h*4.)]);
   let q=p.map((x,k)=>x+d[k]*len/cuts);
   let radius=r*(1-.34*i/cuts);
   if(g<4){
    const base=p[1]<.45&&g===0;
    dense.push(...p,radius*(base?1.38:1.17),...q,h,random(),0,phase,.31/cuts)
   }else out.push(...p,radius,...q,h,random(),0,phase,.31/cuts);
   // The first paired buds open at the live ends of new limbs.
   if(g>0&&g<6&&i===cuts-1){
    for(let s of [-1,1]){
     const a=phase+s*1.04+g*.83;
     const size=.107+.107*(1-g/6);
     out.push(...q,size*.249,q[0]+size*cos(a),q[1]+size*(.41+.62*sin(g+a)),q[2]+size*sin(a),h-.36,.41+.35*sin(5*a),1,a,0)
    }
   }
   if(g===6&&i===1||g===8&&i===2)twigTips.push([...p,g]);
   if(g>=6){
    for(let side of [-1,1]){
     const a=phase+side*(.52+i*.42)+rng();
     const s=.063+.10*random();
     const end=[p[0]+s*cos(a),p[1]+s*(rng()*1.63+(g==8?-.05:.26)),p[2]+s*sin(a)];
     out.push(...p,s*(.142+random()*.163),...end,h+.32,random(),1,a,0);
    }
   }
   p=q;
  }
  if(g===8)return;
  const n=g===0?4:g<=2?3:2+(random()<.29);
  for(let j=0;j<n;j++){
   let a=phase+tau*j/n+rng()*.77;
   let spread=j===0?.52:1.35+random()*.67;
   let v=unit([d[0]+cos(a)*spread,d[1]+(j===0?.68:rng()*1.17-.164),d[2]+sin(a)*spread]);
   limb(p,v,len*(j===0?.843:.751+random()*.094),r*(.553+random()*.183),g+1,a+1.79);
  }
 }
 limb([0,-.098,0],[0,1,0],.802,.093,0,0);
 for(let n=0;n<19;n++){
  let a=tau*random(),y=.241*random(),p=[.054+.026*sin(12*y),y,.184*y];
  for(let j=0;j<11;j++){
   a+=rng()*.83;
   let q=[p[0]+.086*cos(a),y*.72/(1.+j*.58)-.014*j+.024*rng(),p[2]+.072*sin(a)];
   dense.push(...p,.085/(1+j*.62),...q,.55+j*.189,random(),0,a,.35);p=q
  }
 }
 for(let n=0;n<5830;n++){
  const a=random()*tau,r=1.77*sqrt(random()),x=r*cos(a),z=.70*r*sin(a);
  const h=-.047*r+.048*rng()-.045;
  out.push(x,h,z,.006+.014*random(),x+.128*rng(),h+.031+.168*random()*(1-.32*r),z+.14*rng(),1.03+r*1.09,random(),2,a,0)
 }
 // Paired cotyledons drawn with the same thin folded blade as the crown.
 for(let i=0;i<2;i++)dense.push(.028,.402,.088,.147,i?-.45:.545,.721,-.109,.62,.47,3,i,0);
 // Hermite slopes and radii at joints. The continuation at a fork belongs
 // to the thickest child. Branches share their end points in all passes.
 const links=new Map(),trunks=[];
 const hashPoint=p=>p.map(x=>Math.round(1e5*x)).join(',');
 const node=p=>{
  let key=hashPoint(p);
  if(!links.has(key))links.set(key,{p,d:[0,0,0],w:0});
  return links.get(key)
 };
 for(let i=0;i<dense.length;i+=12){
  const a=node(dense.slice(i,i+3)),b=node(dense.slice(i+4,i+7));
  const d=unit(minus(b.p,a.p)),w=dense[i+3];
  for(let e of [a,b]){
   e.d=e.d.map((x,k)=>x+d[k]*w);
   e.w=Math.max(e.w,w*(e===b?.9:1))
  }
  trunks.push({a,b,i})
 }
 const rods=[];
 for(const {a,b,i} of trunks){
  const r=dense[i+3];
  rods.push(...dense.slice(i,i+12),...unit(a.d),min(r*1.21,a.w),...unit(b.d),min(b.w,r*.99),0,0,0,0)
 }
 heartwood=new Float32Array(rods);
 // Group by the quarter-step of first possible visibility. Leaves that
 // haven't appeared yet cost no work in the depth, water or beauty pass.
 const order=new Uint32Array(out.length/12);
 for(let i=0,j=0;i<out.length;i+=12,j++){
  let k=out[i+9],birth=k===3?0:out[i+7]+.81*k+(k ? .41*out[i+8] : 0);
  crownCount[order[j]=Math.floor(birth*4)]++;
 }
 const starts=crownCount.slice();
 for(let j=0,at=0;j<crownCount.length;j++){
  starts[j]=at;at+=crownCount[j];crownCount[j]=at;
 }
 const data=new Float32Array(out.length);
 for(let j=0;j<order.length;j++){
  const offset=starts[order[j]]++*12;
  for(let k=0;k<12;k++)data[offset+k]=out[j*12+k]
 }
 return data
}
const sections=[0,20,50,80,120,160,180];
const dots=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],unit=p=>p.map(x=>x/Math.hypot(...p)),minus=(a,b)=>a.map((x,i)=>x-b[i]),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
const mix=(a,b,u)=>a+(b-a)*u;
function smooth(a,b,x){let u=max(0,min(1,(x-a)/(b-a)));return u*u*(3-2*u)}
// Each cut spans exactly the same audio samples on every device. The two
// camera tracks ease in and out, both reading the current musical cue frame.
const edits=[
 [36,1.48,1],[46,1.12,1],[50,1.22,2],[80,1.63,3],
 [94,.43,4],[100,.68,3],[106,.48,4],[120,.44,2],[128,.33,4],
 [132,.52,2],[136,.44,2],[146,.36,4],[160,1.11,1]
];
function camera(sample,w,h,density,cover=false,clockSample=sample){
 const cues=score.cues(clockSample);
 const u=new Float32Array(64);u.set(new Float32Array(score.memory.buffer,cues,8));
 u[0]=sample/48000;
 const [t,kick,snare,hit,phase,down]=u;
 const act=t<20?0:t<50?1:t<80?2:t<120?3:t<160?4:5;
 let eye,look=[0,0,0],sun=[.25,.075,.94],roll=0,lens=.47,heart=[0,0,0,1];
 let power=1,sky=0,orb=1,exposure=1.04,focus=6,dof=.9,open=0,cool=0,flash=0,opacity=smooth(0,2.3,t)*smooth(180,177.8,t);
 let fog=[.114,.173,.235,.028],tone=[1,.432,.153],bloom=1.01;
 const pulse=(x,n=.31)=>Math.exp(-abs(t-x)/n);
 const around=(a,r,y)=>[sin(a)*r,y,-cos(a)*r];
 let pr=t*.307;
 if(t<50){
  const x=t-20,a=smooth(7.,18.,t),disk=smooth(16,31,t),fold=smooth(36,50,t);
  const ang=-.63+.071*t+.055*max(0,x)+1.09*sin(PI_*a);
  const r=10.7-5.21*smooth(0,19,t)+4.92*smooth(20,31,t)-7.7*smooth(37,50,t);
  eye=around(ang,r,1.25+.58*sin(t*.39)+5.72*disk-6.39*smooth(32,43,t));
  look=[.74*sin(.38*x)*a,.28*cos(.43*x)*a,.51*cos(.24*x)*a];
  roll=.183*sin(t*.24)-.44*sin(PI_*a)+.57*sin(x*.21)*disk+.71*fold;
  lens=.513-.101*smooth(0,22,t)+.186*smooth(27,35,t);
  focus=Math.hypot(...eye);dof=1.31-.77*a;
  const orbit=(.041+smooth(.1,6.5,t)*.47)*(.79+kick*.41+.21*down);
  orb=orbit+.17*disk+.52*smooth(46,50,t);
  exposure=.77+.43*smooth(.24,11,t)+.34*disk;
  cool=.17+.42*sin(PI_*a);
  flash=.071*pulse(8)+.052*pulse(20)+.26*pulse(50,.31);
  if(t>=36&&t<46){
   const m=(t-36)/10;
   eye=around(2.86+.43*m,12+3*m,5.1-3.7*m);roll=.26-.41*m;
   focus=13;exposure=1.13;flash=0;orb=.59+.13*down;
  }
 }else if(t<80){
  const a=t-50;
  const near=smooth(56.,61.7,t)-smooth(65.,71.2,t);
  const wide=smooth(66,80,t);
  const range=6.98+.44*sin(.67*a)-3.33*near+5.9*wide;
  const az=.22+.263*a-.86*wide;
  eye=around(az,range,1.15+1.46*sin(.35*a)-1.8*wide);
  look=[.66*sin(.59*t)*near+1.12*sin(4.9*wide)*wide,.31*cos(.68*t)*near-1.33*sin(3.14*wide),.36*near];
  lens=.467-.097*near+.091*wide;
  roll=-.34*sin(a*.34)-.42*near+.18*wide;
  open=smooth(55,70,t)*(.68+.31*sin(t*1.17))+.053*kick;
  orb=.078+.97*smooth(55,50,t);
  flash=.24*pulse(50,.4)+.1*pulse(80,.49);
  focus=range;exposure=1.04;
 }else if(t<160){
  sky=1;orb=.032;dof=.28;focus=21;
  heart=[0,20.,99.,3.2];
  let night=smooth(101,121,t);
  const heat=smooth(132,146,t)*smooth(159,150,t);
  fog=[.177-.146*night,.255-.178*night,.291-.165*night,.0178];
  tone=[1.,.381-.068*night,.126];power=.87-.27*night;
  sun=[.34+.23*sin(t*.083),.15+.06*cos(t*.078),1];
  if(t<94){
   let q=(t-80)/14,a=1-(1-q)**1.66;
   eye=[39*(1-a)**1.62,17.+59.*(1-a)**1.29,65.-126.*(1-a)];look=[0,11.+5.*a,91];lens=.43+.05*a;roll=-.146+.178*a;
   fog[3]=.0067+.0111*a*a;focus=31+115*(1-a);
   heart[1]=18.+2*a;orb=.19+.16*kick;
  }else if(t<100){
   let q=(t-94)/6,a=.43*q+.57*smooth(0,1,q);
   let theta=1.34-1.97*a,r=31+64*a;
   eye=[-r*sin(theta),42.+64.*a,99-r*cos(theta)];look=[0,13.-a*12.,95.];roll=.22-.47*a;lens=.479+.057*a;
   fog[3]=.011-.006*a;focus=49.+91*a;
  }else if(t<106){
   const a=(t-100)/6,z=33.+39.36*a;
   eye=[-6.2+10.6*a,35.5-5.1*a,z-7.8-3.8*sin(a*3.14)];
   look=[0,31.9+sin(a*5.7),z+1.21];roll=.21-.46*a;lens=.482;
   sun=[.23,.17,1.];power=.59;exposure=.98;
  }else if(t<120){
   const a=(t-106)/8,b=smooth(110,117,t),h=smooth(114,120,t);
   const z=-26.+4.89*(t-106)+26.8*h*h;
   eye=[-1.+1.14*smooth(106,114,t)+.47*sin(6.2*h),.77+3.32*smooth(106,116,t),z];
   look=[0,3.48+b*.59+3.12*smooth(106,109,t)*smooth(111,109,t),z+24.];lens=.517-.118*b+.19*h;
   sun=[-.12+.14*b,.11-.088*b,1];power=.77-.52*b;
   roll=.059*sin(4.1*a)-.29*b+1.18*h*h;
  }else if(t<136){
   sun=[.083,.18,1.];power=.16;
   if(t<128){
    let q=(t-120)/8;
    eye=[1.7*cos(7.*q),12.4+3.4*sin(3.14*q),-11+83*q];
    look=[.55*sin(5.4*q),4.6+6.7*smooth(.5,1,q),eye[2]+12.];
    roll=-.27*cos(7.*q);lens=.59;
   }else{
    const b=(t-128)/4;
    eye=[-2.21+.7*b,6.+10.6*b,76.+11.*b];look=[0.,16.+3*b,99];roll=-.3+.63*b;lens=.53;
   }
  }else if(t<146){
   let q=(t-136)/10,a=.46*q+.54*smooth(0,1,q),r=19+29*sin(PI_*a)**2;
   eye=[sin(a*3.9)*r,32.+(r-19)*.76,99.-cos(a*3.9)*r];look=heart.slice(0,3);roll=.274*cos(4.*a);
   fog[3]=.0178-.009*sin(PI_*a);focus=r;
   open=.9;orb=.12+.2*kick;
  }else{
   let a=(t-146)/14;
   const lift=smooth(150,159,t);
   eye=[4.62*sin(a*3.12),13.+23.*a,48.+37.*a];look=[0.,18.+11.76*lift,99.];
   heart[1]=20.+10*lift;
   roll=.025-.34*sin(a*3.14);open=.89+a;
   lens=.392+.28*a;orb=.03+.051*smooth(151.,154.,t);exposure=.94+.11*a;cool=.21*a;
  }
  tone=[1,.43-.37*heat,.131-.108*heat];
  power*=1-.46*heat;fog[0]+=.078*heat;fog[1]*=1-.56*heat;fog[2]*=1-.52*heat;
  flash=.085*pulse(132)+.19*pulse(80,.58)+.124*pulse(120,.23)+.16*pulse(136)+.098*pulse(146)+.34*pulse(152,.29)+.048*pulse(160,.45);
  const outage=smooth(146,151,t)*smooth(159,155,t);
  power*=1.-.93*outage;fog[0]*=1-.86*outage;fog[2]*=1-.54*outage;
  if(t>=132&&t<136){
   const a=(t-132)*.25;
   eye=[.91*cos(6.*a),.73*sin(6.*a),-5.66+1.86*a];look=[0,0,0];lens=.63+.09*a;roll=.18+1.06*a;
   heart=[0,0,0,.812];open=.41+.61*a;sky=0;orb=.023+.1*a;exposure=.92;focus=4.;
  }
 }else{
  const a=t-160;
  const slow=smooth(160,164,t),grow=smooth(166,173.1,t),release=smooth(173,179,t);
  const peek=smooth(165.71,167.64,t)*smooth(169.93,167.64,t);
  const r=4.9-2.45*slow+4.01*grow+2.47*release-.376*peek;
  const ang=-.354+.047*a-.015*release*(a-9)+.069*peek;
  const alt=.48+grow*.97+.38*release-.065*peek;
  eye=[sin(ang)*r,alt,-cos(ang)*r];look=[0,alt+.041*peek,0];
  lens=.443+.041*grow;roll=0;
  const fall=smooth(162,166,t);
  heart=[0,alt*(1.-fall)+.44*sin(PI_*fall),0,.1];
  cool=.127;orb=.026*(1.-smooth(165.68,166.9,t))+.088*pulse(166,.3);
  flash=.071*pulse(160,.52)+.038*pulse(166,.38);
  exposure=1.16-1.07*smooth(174.,176.53,t);
  dof=.73;focus=r;sun=[-.49,-.098+.276*smooth(164.65,174.31,t),1.];
 }
 if(cover){
  eye=[.1,1.4,-8.9];look=[0,-1.53,0];lens=.484;roll=-.09;exposure=1.05;
  orb=.25;heart=[0,0,0,.895];open=.36;flash=0;opacity=1;
 }
 if(t<50)orb*=.058+.74*smooth(6.,12.,t)*smooth(36.,31.,t)+.51*smooth(46.,50.,t);
 lens*=1.-.003*kick;
 const forward=unit(minus(look,eye)),x=unit(cross([0,1,0],forward)),y=cross(forward,x);
 const right=x.map((v,i)=>v*cos(roll)+y[i]*sin(roll)),up=cross(forward,right);
 const source=minus(heart,eye),z=dots(source,forward);
 let pos=[dots(right,source)/(2*lens*z),dots(up,source)/(2*lens*z)];
 if(t>=36&&t<46)pos=[-.46+.078*(t-36),.14-.018*(t-36)];
 if(z<.1||Math.hypot(...pos)>.96)orb=0;
 if(t>=36&&t<46)orb*=.84+.15*down;
 u.set([w,h,w/h,lens],8);
 for(let [i,p]of [[12,eye],[16,right],[20,up],[24,forward],[28,heart],[32,[...unit(sun),power]],[36,[act,pr,t>=132&&t<136?2:+cover,sky]],[40,tone],[44,fog],[48,[focus,dof,density,open]],[52,[...pos,.44,orb]],[56,[bloom,exposure,flash,opacity]],[60,[...new Float32Array(score.memory.buffer,cues+32,3),cool]]])u.set(p,i);
 const light=unit(sun),sz=dots(light,forward);
 if(sky&&sz>.02){
  u[15]=dots(right,light)/(2*lens*sz);u[19]=dots(up,light)/(2*lens*sz);
  u[27]=min(1,power*1.32)*smooth(.41,.8,sz);
 }
 return u;
}
const PI_=Math.PI;
