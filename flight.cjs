const fs=require('fs');
const score=new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync("genesis.wasm")),{env:Math}).exports;
score.init();
const assert=require("node:assert/strict");
const {wood,camera,city,machine,tree,crownCount,smooth,landmarks,reactor}=new Function('score',fs.readFileSync('stage.js','utf8')+fs.readFileSync('landmarks.js','utf8')+';return {camera,city,machine,tree,crownCount,smooth,landmarks,reactor,wood:()=>heartwood}')(score);
machine();const p=city();
for(let s=80;s<146;s++){
 if(s>=132&&s<136)continue;
 let close=Infinity,info;
 for(let k=0;k<60;k++){
  const t=s+k/60, [x,y,z]=camera(Math.floor(t*48000),1920,900,1).slice(12);
  for(let i=0;i<p.length;i+=12){
   const a=p[i+7];
   if(a===5||a>=13&&a<18)continue;
   const dx=x-p[i],dz=z-p[i+2],th=a>=18?p[i+10]:0;
   if(Math.abs(dx)>10||Math.abs(dz)>10)continue;
   const d=Math.max(Math.abs(dx*Math.cos(th)+dz*Math.sin(th))-p[i+4]*.5,Math.abs(y-p[i+1])-p[i+5]*.5,Math.abs(dx*Math.sin(th)-dz*Math.cos(th))-p[i+6]*.5);
   if(d<close){close=d;info=[t,x,y,z,a,p[i],p[i+1],p[i+2]].map(v=>v.toFixed(2)).join(' ')}
  }
 }
 assert(close>.10,'Scenery meets camera at '+info)
}
const data=tree();
reactor();
const [,extra,bank,fauna]=landmarks();
assert.equal(wood().length/24,421);
assert.equal(data.length/12,42840);
assert.equal(fauna.length/12,7717);
for(const mesh of [data,wood(),fauna])assert(mesh.every(Number.isFinite),"Non-finite growth or placement data");
let low=[Infinity];
for(let frame=80*60;frame<160*60;frame++){
 const t=frame/60;
 if(t>=132&&t<136)continue;
 const [cx,cy,cz]=camera(frame*800,1920,900,1).slice(12);
 const off=smooth(146,156,t),active=Math.min(146,t)+3*smooth(146,152,t);
 const sy=smooth(80,86,t)*(1-off);
 for(let i=0;i<extra.length;i+=12){
  let x=extra[i],y=extra[i+1],z=extra[i+2],a=extra[i+3],type=extra[i+8],u=extra[i+9],r=extra[i+10];
  if(type>=4){
   // One envelope includes the complete gas cell, fins, crew pod and propellers.
   if(i>0&&extra[i-4]>=4&&extra[i-3]===u)continue;
   const dt=active-86;
   x=(u===0?1:-1)*(-13.4+4.91*Math.sin(.151*dt));
   const avoid=smooth(91,97,active)*smooth(113,107,active);
   y=(34.2-2.4*u)*(1-avoid)+28.55*avoid+.38*Math.sin(.58*dt+u);
   z=46+24.3*u+1.9*Math.sin(.15*dt);
   if(t>91&&t<111){
    for(let j=-2;j<=2;j++){
     const hz=33+(t-100)*6.56+12*Math.abs(j);
     const hy=32+2*Math.abs(j)+.64*Math.sin(t-100+j)+21*smooth(104,117,t);
     const gap=Math.max(Math.abs(x-j*9.7)-9.55,Math.abs(hz-z)-7.95,Math.abs(hy-y)-4.23);
     assert(gap>0,'Hauler approaches airship at '+t);
    }
   }
   const d=Math.max(Math.abs(cx-x)-6.65,Math.abs(cz-z)-3.4,Math.abs(cy-y*sy+off*1.8)-sy*2.73);
   if(d<low[0])low=[d,t,i/12,type,x,y,z];
   continue;
  }
  if(type===1){
   const f=.047+(active-106)*.169-u*.067+r*.021;
   x+=(f-Math.floor(f))*20.4-10.2;
  }
  if(type===2){
   const theta=active*(r===87?-.116:.119)+r-.013-u*3.22/r;
   x=r*Math.cos(theta);z=76+r*Math.sin(theta);
   a=theta+Math.PI/2;
  }
  if(type===3){
   a+=active*(.73+.11*Math.sin(r))+r*2.1;
   x-=u*Math.sin(a);y+=u*Math.cos(a);
  }
  const c=Math.abs(Math.cos(a)),s=Math.abs(Math.sin(a)),w=extra[i+4]/2,h=extra[i+5]/2,d=extra[i+6]/2;
  const [hw,hh,hd]=type===2?[w*c+d*s,h,w*s+d*c]:[w*c+h*s,h*c+w*s,d];
  const clearance=Math.max(Math.abs(x-cx)-hw,Math.abs(y*sy-off*1.8-cy)-hh*sy,Math.abs(z-cz)-hd);
  if(clearance<low[0])low=[clearance,t,i/12,type,x,y,z];
 }
}
console.log("New parts min. camera clearance and time",low.slice(0,2));
assert(low[0]>.10,'Camera meets new part: '+low);
assert.equal(crownCount[44],data.length/12);
let start=0;
for(let step=0;step<=44;step++){
 const end=crownCount[step];
 assert(start<=end);
 // All instances excluded at the end of this interval must still have zero size.
 for(let j=end*12;j<data.length;j+=12){
  let kind=data[j+9];
  assert(kind!==3);
  assert(data[j+7]+kind*.81+(kind>.5?data[j+8]*.41:0)>=(step+1)/4-.00001);
 }
 start=end
}
console.log('Static flight clearance verified. Tree counts at 166, 168, 170, 172 and 174 s',
 [166,168,170,172,174].map(t=>crownCount[Math.floor(44*smooth(165.87,173.22,t)+.001)]))
