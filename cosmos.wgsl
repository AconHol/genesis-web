// Layered dust clouds in scattering light. The expensive sky pass runs at half resolution.
// Above the terminator and under the atmosphere of the last planet.
fn limb(c:vec3f,p:vec2f,o:vec2f,r:f32,t:f32)->vec3f{
 let a=(p-o)/r;
 let d=length(a);
 let rim=abs(d-1.)*r;
 let n=vec3f(a,sqrt(max(0.,1.-d*d)));
 // Surface relief and a separate advecting layer of high cloud.
 let sun=normalize(vec3f(-.66,.4,-.25));
 if(d>1.002&&rim>.0011){
  return c+vec3f(.066,.51,.98)*(.22+.82*sat(dot(sun,n)))*(.91*exp(-rim*127.)+.19*exp(-rim*21.));
 }
 let rot=-.44+t*.043;
 let axis=ry(rx(n,.41),rot);
 let daylight=ry(rx(sun,.41),rot);
 let sea=cloud(axis*5.5+noise(4.*axis).xyz*.63);
 let geo=cloud(axis*28.);
 let fine=cloud(axis*93.);
 let topo=sea+.24*geo+.105*fine;
 let light=dot(sun,n);
 let shelf=sw(-.011,.011,topo);
 let shallow=sw(-.053,.014,topo);
 let ocean=mix(vec3f(.003,.044,.127),vec3f(.011,.238,.263),shallow);
 let plateau=sw(.09,.26,topo+.064*geo);
 let moss=mix(vec3f(.092,.138,.059),vec3f(.33,.226,.118),sw(.07,.26,abs(axis.y)*geo+topo));
 let snow=sw(.82,.996,abs(axis.y)+geo*.25+fine*.16);
 let landColor=mix(moss,vec3f(.391,.283,.19),plateau)*(.94+.71*fine);
 let hue=mix(mix(ocean,landColor,shelf),vec3f(.86,.95,.99),snow);
 let storm=axis*8.4+vec3f(.014*t,.011*t,.322);
 let lat=axis.y+.088*geo;
 let warp=vec3f(.79*cos(19.*lat),.11*sin(lat*31.),.53*sin(lat*19.));
 let jet=storm+warp+noise(storm*.56).grb;
 let pressure=cloud(jet);
 let silk=cloud(jet*3.36+.9*noise(jet*.7).rgb);
 let vapor=pressure+.42*silk+.23*cloud(jet*11.4);
 let field=sw(.046,.264,vapor);
 let shadow=sw(.049,.26,cloud(jet+.167*daylight)+.32*silk);
 let cloudLight=sw(-.15,.24,vapor-cloud(jet+.088*daylight));
 let day=sat(light);
 let snowCloud=mix(vec3f(.43,.54,.67),vec3f(.97,.97,.96),cloudLight);
 let hills=.87+.48*geo+.37*fine;
 let terrain=hue*(.021+.84*day)*mix(1.,hills,shelf)*(1.-.63*shadow);
 let cloudDeck=snowCloud*(.014+.87*day)+warm*.047*sw(.24,.0,abs(light));
 let planet=mix(terrain,cloudDeck,field*.94);
 let cities=sw(.048,.0,abs(topo-.023))*sw(.64,.926,noise(axis*371.).x)*sw(.11,-.17,light);
 let corridor=sw(.008,.001,abs(geo+.41*topo))*sw(.041,.19,topo);
 let shore=(cities+.25*corridor*sw(.0,-.27,light))*(1.-.81*field);
 let haze=vec3f(.066,.51,.98)*(.22+.82*sat(light));
 let daybreak=haze*(.91*exp(-rim*127.)+.19*exp(-rim*21.));
 let gleam=sat(dot(n,normalize(sun+vec3f(0.,0.,1.))));
 let spec=(pow(gleam,62.)+.162*pow(gleam,11.))*(1.-.84*shelf);
 let twilight=exp(-abs(light)*19.)*(.4+.6*field);
 let band=abs(axis.y+.116*geo+.021*silk);
 let aurora=exp(-61.*abs(band-.672))*sw(.18,-.23,light);
 let veil=pow(sat(cos(118.*axis.x+18.*geo+t)),5.);
 let fire=sw(.69,.91,noise(axis*18.+floor(t*4.)).g)*sw(.03,-.32,light);
 let electric=pow(sat(cos(t*26.+axis.y*7.)),9.)*fire*field;
 let lights=vec3f(.03,.91,.69)*aurora*(.069+.139*veil)+vec3f(.39,.62,1.)*electric*1.07;
 let land=lights+planet+warm*shore*1.46+spec*(1.-field)*vec3f(.79,.928,1.)*.91+haze*.22*pow(sat(d),6.)+warm*.054*twilight;
 return mix(land,c,sw(-.001,.001,(d-1.)*r))+daybreak;
}
@fragment fn space(i:Screen)->@location(0) vec4f{
 let d=ray(i.uv);let time=f.clock.x;
 if(f.act.z>1.5){return vec4f(.001,.004,.008,1.);}
 if(time>=164.18){return vec4f(0.);}
 let day=f.act.w;let cosSun=dot(d,f.sun.xyz);
 var color=vec3f(.0016,.0028,.007);
 let galaxy=ry(rz(d,.51),.6+.003*time);
 let latitude=abs(galaxy.y-.055);
 let band=exp(-latitude*3.3);
 let bright=pow(sat(cosSun),16.);
 var mist=vec3f(0.);
 var trans=1.;
 if(day<.999){
  let s=galaxy*3.63+vec3f(0.,.1,.011*time);
  for(var k=0;k<13;k++){
   let x=f32(k)/13.;
   let p=s*(1.2+x*.81)+vec3f(15.,6.,2.7*x);
   let v=noise(p*.93).yzw;
   let n=cloud(p*2.43+v*1.51);
   let detail=cloud(p*6.1+2.2*v);
   let density=max(0.,n*1.69+detail*.66+.13*band-.092);
   let cold=vec3f(.019,.106,.214);
   let hot=vec3f(.297,.078,.031);
   let hue=mix(cold,hot,sw(.30,.71,v.x+.08*galaxy.z));
   let lit=(.07+.89*band)*(.25+4.*bright)*(.23+1.32*square(1.-x));
   mist+=trans*density*lit*hue*sw(.18,.48,v.z);
   trans*=exp(-density*.74);
  }
  color+=mist*(.15+f.flair.z*.83)*sw(1.5,14.,time)+pow(sat(cosSun),75.)*.024*f.tone.rgb;
 }
 if(day>.001){
  var sky=air(d);let atmo=exp(-abs(d.y)*4.);
  var cover=0.;var scatter=0.;
  if(d.y>-.037){for(var k=0;k<9;k++){
   let h=9.+f32(k)*.92;
   let v=d/max(.057,d.y+.17);
   let p=vec3f(v.x*h+time*.055,h*.66,v.z*h)*.38;
   let n=cloud(p+noise(p*.4).yzw*1.26);
   let a=sat((n+.094)*1.36);
   scatter+=(1.-cover)*a*sw(.02,.25,n)*.47;
   cover+=(1.-cover)*a*.34;
  }
  }
  let m=sw(-.09,.12,d.y);
  sky*=1.-m*cover*.78;
  sky+=m*scatter*(f.fog.rgb*.53+f.tone.rgb*(.05+bright*1.5));
  sky+=f.tone.rgb*(1.-sw(.00048,.00065,1.-cosSun))*5.;
  sky=mix(sky,air(d)*.73,sw(.007,-.037,d.y));
  // Distant silhouettes on the far shore.
  let azimuth=atan2(d.x,d.z);
  let cityAge=sw(79.,87.,time)*sw(156.,146.,time);
  for(var j=0;j<3;j++){
   let k=f32(j);
   let c=(azimuth+f.eye.x*.0037)*(34.+k*22.);
   let n=hash2(vec2f(floor(c),19.51+k));
   let h=-.012+cityAge*(.035+.13*square(n)+.073*noise(vec3f(c*.07,k,0.)).x)*(.84-.193*k);
   if(d.y<h&&d.y>-.14){
    let haze=sky*(.77-.08*k)+f.fog.rgb*(.14+.034*k);
    let windows=sw(.86,.97,hash2(vec2f(floor(c*5.),floor(d.y*530.))));
    sky=mix(sky,haze+warm*windows*.043*cityAge*sw(-.034,.01,d.y),sw(h+.0015,h-.0015,d.y)*sw(-.034,.016,d.y));
   }
  }
  let heat=sw(130.,142.,time)*sw(157.,150.,time);
  if(heat>.001){
   let p=d/max(.086,d.y+.25)*3.25+vec3f(.089*time,.3*time,.0);
   let smoke=cloud(p+noise(p*.331).zwx);
   let density=sw(-.14,.271,smoke+.51*cloud(p*2.62));
   sky=mix(sky,vec3f(.051,.013,.016),density*heat*.68);
   sky+=heat*vec3f(1.,.076,.009)*sw(.26,.001,abs(smoke))*sw(.68,.13,d.y)*(.054+.098*f.clock.z);
  }
  color=mix(color,sky,day);
 }
 if(time>13. && time<50.){
  let eye=rx(rz(f.eye.xyz,-.22),.11);
  let view=rx(rz(d,-.22),.11);
  let mid=-eye.y/select(view.y,.0001,abs(view.y)<.0001);
  let path=clamp(mid,.21,13.);
  let e=eye+view*path;
  let curl=atan2(e.z,e.x)-f.act.y*.27;
  let rad=length(e.xz);
  let turbulence=cloud(e*1.7+vec3f(time*.016,3.,0.));
  let feather=.5+.5*cos(4.*(curl-2.43*log(rad+.43)+.24*turbulence));
  let nebula=(.16+.9*feather)*exp(-abs(e.y)*1.6)*sw(8.,4.,rad)*sw(13.,22.,time)*sw(49.,43.,time);
  let warmth=sw(5.1,1.2,rad);
  let fire=mix(vec3f(.018,.11,.27),vec3f(.48,.18,.047),warmth);
  color+=fire*nebula*sw(-.15,.23,turbulence)*.25;
  color*=1.-.55*nebula*sw(.0,-.24,turbulence);
 }
 return vec4f(max(color,vec3f(0.)),1.);
}
@group(1) @binding(0) var sceneTex:texture_2d<f32>;
@group(1) @binding(1) var linearS:sampler;
fn stars(p:vec2f,size:f32)->vec3f{
 let uv=p*size;
 let x=floor(uv);let k=hash2(x);
 let delta=fract(uv)-.19-.62*vec2f(hash2(x+2.7),hash2(x-8.3));
 let r2=dot(delta,delta);
 let e=(.16+5.*pow(k,28.))*sw(.80,.91,k)*exp(-r2*620.);
 return mix(vec3f(.44,.65,.99),vec3f(1.,.73,.49),hash2(x+42.))*e;
}
@fragment fn heavens(i:Screen)->@location(0) vec4f{
 let rd=ray(i.uv);let p=rd.xy;
 var c=textureSampleLevel(sceneTex,linearS,i.uv,0.).rgb;
 let q=pow(abs(rd),vec3f(7.));
 let weights=q/(q.x+q.y+q.z);
 if(f.act.z>1.5||f.act.w==1.){return vec4f(c,1.);}
 let sparkle=weights.z*stars(p,65.)+weights.x*stars(rd.yz,65.)+weights.y*stars(rd.zx,65.);

 let time=f.clock.x;
 let uv=(i.uv-.5)*vec2f(f.view.z,-1.);
 if(time<164.18){
  let dustLayer=weights.z*stars(p,116.)+weights.x*stars(rd.yz,116.)+weights.y*stars(rd.zx,116.);
  c+=(sparkle+.29*dustLayer)*(.69-.31*f.flair.z)*sw(1.7,8.,time);
 }
 if(time>162.){
  let point=normalize(vec3f(.386,.271,1.));
  let moon=distance(rd,point);
  let starsHere=sparkle*sw(.026,.21,rd.y)*sw(.111,.121,moon)*(.62-.46*sw(164.,172.,time));
  if(rd.y< -.008&&time>164.18){return vec4f(waterLight(rd,i.uv,vec3f(0.)),1.);}
  var radiance=horizon(rd,time)+starsHere;
  if(rd.y<0.&&time>162.73){radiance=waterLight(rd,i.uv,radiance);}
  return vec4f(mix(c,radiance,crossing(i.uv)),1.);
 }

 // An eclipsed moon on the far side of the machine.
 let axis=normalize(vec3f(-.48,.38,.93));
 let along=dot(axis,rd);let d=length(rd-axis*along);
 if(along>0. && d<.28){
  let radius=.144;
  let normal=normalize(rd-axis*along-axis*sqrt(max(0.,square(radius)-d*d)));
  let light=normalize(vec3f(1.,.11,.68));
  let m=cloud(normal*5.7+time*.005);
  let tex=vec3f(.086,.097,.124)*(.51+m+.48*cloud(normal*19.));
  let edge=pow(1.-sat(-dot(normal,rd)),4.);
  let mask=sw(.141,.144,d);
  let rim=pow(sat(dot(normal,light)),1.8);
  let moon=tex*(.04+max(0.,dot(normal,light))*2.)+ice*rim*edge*1.8;
  let x=mix(moon,c,mask)+ice*rim*.28*exp(-abs(d-radius)*108.);
  c=mix(c,x,sw(38.,55.,time)*(1.-sw(75.,80.,time)));
 }
 if(time>=36. && time<46.){
  let k=(time-36.)*.1;
  let o=vec2f(.38-.51*k,-.117+.18*k);
  let radius=.34+.125*k;
  let q=R(uv-o,.42-.6*k);
  let ring=length(q*vec2f(1.,5.4));
  let cloudlet=noise(vec3f(ring*157.,0.,0.)).y;
  let lanes=sw(.46,.52,ring)*sw(.83,.64,ring)*sw(.04,.085,abs(ring-.58));
  let angle=atan2(q.y*5.4,q.x);
  let drift=vec3f(ring*298.,angle*91.+time*4.1,1.);
  let clumps=.55+.96*noise(drift).r;
  let night=sw(.83,.35,cos(angle+.46));
  let bands=.69+.19*cos(193.*ring)+.081*cos(395.*ring);
  let grains=mix(ice,warm,cloudlet);
  let belt=grains*lanes*(.066+.34*cloudlet)*bands*bands*clumps*(.33+.93*night);
  c=limb(c+belt*sw(0.,.02,q.y),uv,o,radius,time)+belt*sw(.0,-.02,q.y);
 }
 if(time>=68.&&time<80.&&f.act.z<.5){
  let k=sw(68.,80.,time);
  let q=R(uv,-.27+.44*k);
  c=mix(c,limb(c,q,vec2f(.43-k*.7,-1.98+.72*k),1.47,time),sw(68.,70.,time));
 }
 return vec4f(c,1.);
}
// Logarithmic arms, turbulent ion plumes and collapsing shells.
struct Speck{point:vec4f, radiance:vec4f}
@group(1) @binding(4) var<storage,read_write> dustOut:array<Speck>;
@group(1) @binding(5) var<storage,read> dustIn:array<Speck>;
@compute @workgroup_size(128) fn particles(@builtin(global_invocation_id) id:vec3u){
 let index=id.x;let k=index*37u;
 let s=vec4f(rand(k+1),rand(k+2),rand(k+3),rand(k+4));
 let j=vec4f(rand(k+5),rand(k+6),rand(k+7),rand(k+8));
 let time=f.clock.x;let beat=f.clock.y;let state=i32(f.act.x);
 let az=s.x*TAU;let v=2.*s.y-1.;let u=sqrt(1.-v*v);
 let axis=vec3f(u*cos(az),v,u*sin(az));
 var pos=vec3f(0.);var energy=1.;var size=1.;
 var tint=mix(vec3f(.29,.59,1.),vec3f(1.,.59,.18),s.w);
 let rarity=pow(j.w,11.);
 let dim=.05+rarity*4.;
 let blink=pow(.5+.5*sin(2.*time+33.*s.x+6.*s.y),3.);
 let collapse=sw(43.5,50.,time);
 if(state<2){
  let onset=sw(1.9,12.,time);
  let gather=sw(9.,26.,time);
  let arm=floor(j.x*4.);
  let fuzz=square(j.y);
  let scatter=(j.z-.5)*(.08+2.7*fuzz)+.22*sin(1.55*s.z*TAU+arm*4.7)*sw(.35,.27,j.w);
  let rad=.10+pow(s.z,.85)*7.8;
  let arc=f.act.y*.27+arm*PI*.5+2.43*log(rad+.43)+scatter+.09*sin(1.34*rad+arm*4.1);
  var p=vec3f(cos(arc)*rad,(s.x-.5)*(.1+.48*j.y)+.18*sin(rad*1.3+arc),sin(arc)*rad);
  let displace=cloud(p*.88+vec3f(1.,0.,.04*time));
  p+=.50*(noise(p*1.5+time*.02).xyz-.5)+displace*.48;
  p=rz(rx(p,-.11),.22);
  let birth=axis*(.12+6.1*s.z)*(.32+.83*sw(3.,12.,time));
  let tendril=sin(az*7.+s.z*7.-time*.54);
  var star=ry(rz(birth,.8*s.z),time*.14+s.z*3.7);
  star.y*=.09+.57*sw(2.,17.,time);
  star.y+=.27*tendril*s.z;
  pos=mix(star,p,gather);
  pos=ry(pos,collapse*4.2+s.z*collapse);
  pos*=1.-.94*collapse;
  let warmCenter=sw(4.2,1.,rad);
  tint=mix(mix(vec3f(.17,.55,1.),vec3f(.57,.31,.93),j.y),vec3f(1.,.52,.16),sat(.5+.59*sin(arm*4.+rad*.89)+warmCenter+.95*displace));
  tint=mix(tint,vec3f(1.,.86,.59),warmCenter*.58);
  tint=mix(mix(ice,warm,s.w),tint,gather);
  energy=mix(.012,.41,onset)*(.5+.55*blink)*(1.-.75*collapse);
  energy*=.56+sw(.32,.04,abs(scatter))*.32;
  let filament=cloud(p*.97+vec3f(time*.015,0.,0.));
  energy*=mix(1.,(.18+1.71*sw(-.087,.19,filament))*sw(7.92,6.27,rad),gather);
  let wave=pow(sat(cos(rad*2.01-TAU*f.score.x)),7.);
  energy*=1.+(.21+f.light.y*.63)*wave+.68*f.light.x*sw(.18,.02,abs(s.z-f.light.z));
  tint=mix(tint,vec3f(.04,.49,.76),sw(.14,.35,filament)*.76*gather);
  if(state==0){energy*=sw(1.,3.,time)*(.23+1.8*pow(abs(tendril),11.));}
  if(time>18.&&time<35.&&s.w>.81){
   let t=sw(18.,24.,time)*sw(35.,30.,time);
   let track=floor(j.x*19.);
   let a=.5*PI*(track%4.)+log(rad+.44)*2.43+f.act.y*.27+.24*sin(.7*track+rad);
   let g=a+.09*sin(1.47*rad+track*3.)+.048*(s.x-.5);
   let cloudline=vec3f(cos(g)*rad,(j.y-.5)*.086+.13*cos(g+rad),sin(g)*rad);
   let surge=pow(sat(cos(rad*1.94+track*.91-time*PI)),5.);
   pos=mix(pos,rz(rx(cloudline,-.11),.22),t);
   energy*=1.+t*(surge*1.83-.52);
   tint=mix(tint,mix(vec3f(.086,.61,.97),vec3f(1.,.77,.31),surge),t*.78);
  }
  if(s.w<.12){pos=axis*(.34+8.*j.x);energy*=.62;}
  if(time>=8. && time<20.){
   let k=sw(8.,10.,time)*sw(20.,17.3,time);
   let a=(s.z-.5)*15.;
   let arc=a*1.51+time*1.42+floor(j.w*2.)*PI;
   let rad=1.13+.66*sin(a*.62-time*.56);
   let knot=vec3f(a,rad*cos(arc),rad*sin(arc))+(s.xyz-.5)*(.064+.59*pow(j.y,4.));
   let bridge=mix(knot,vec3f(a,-knot.y,-knot.z),j.z);
   let step=sw(.9,.995,cos(a*15.));
   let rope=select(knot,bridge,step>.1&&j.x>.37);
   pos=mix(pos,ry(rz(rope,.31*sin(time*.4)),.77-.08*(time-8.)),k);
   tint=mix(tint,mix(ice,warm,sw(.42,.56,j.w)),k);
   energy=mix(energy,(.085+.71*blink)*(.47+f.light.x*.36),k);
  }
  if(time>=36.&&time<46.){energy=0.;}
  energy*=1.-.46*sw(46.,49.8,time);
  size=.8+rarity*1.34;
 }else if(state==2){
  let a=az+time*(.17+.16*j.y);
  let r=2.15+4.1*square(s.z)+.2*sin(11.*a);
  pos=vec3f(r*cos(a),(j.z-.5)*(1.04+4.*j.w),r*sin(a));
  pos=rx(rz(pos,s.w*.79-.42),.2*sin(j.x*3.+time*.2));
  pos*=sw(49.7,53.2,time);
  tint=mix(warm,ice,sw(.4,.78,s.w));
  energy=(.05+.22*blink)*(.22+.78*sw(52.,64.,time));size=.56+rarity*.47;
 }else if(state<5){
  let wake=sw(147.,160.,time);
  let z=fract(s.z+time*.013)*180.-28.;
  pos=vec3f((s.x-.5)*86.,s.y*36.+1.,z);
  energy=.074*(.16+blink);
  if(s.w<.029){
   let x=select(-1.,1.,s.x>.5)*(.86+floor(j.y*6.)*.44);
   pos=vec3f(x,2.+floor(s.y*7.)*.94,fract(s.z+sign(x)*time*.123)*162.-33.);
   energy=.72*(.61+blink);tint=select(vec3f(.96,.25,.046),vec3f(.16,.83,1.),x<0.);
  }
  pos.y+=wake*(8.+s.w*44.);
  size=.75+1.52*rarity;
  energy*=1.+4.*wake;
  // Pulses lifted from the dark water into the heart. Flow reverses as the grid fails.
  if(s.w<.29){
   let track=floor(j.y*8.);
   let flow=fract(s.z+.34*time);
   let x=(flow-.5)*49.;let curve=track*.7854+time*.073;
   let activate=sw(80.,84.,time)*sw(152.,147.,time);
   pos=vec3f(cos(curve)*x,20.*(1.-pow(abs(x/25.),1.3)),99.+x*sin(curve));
   pos+=axis*(.021+.78*pow(j.z,4.));
   let heat=sw(124.,146.,time);
   let pulse=pow(sat(cos(abs(x)*.56-time*PI+2.*PI*max(0.,time-136.))),7.);
   energy=activate*(.063+1.86*pulse+.41*f.light.x);
   tint=mix(ice,vec3f(1.,.15,.011),heat);
  }
  if(s.w>.78&&time>126.&&time<158.){
   let k=floor(s.x*7.);
   let theta=k*.89759+sin(3.*k)*.43+time*.396;
   let h=fract(s.z-time*.31);
   let r=2.8+18.*h*h+(s.y-.5)*.43;
   let n=noise(vec3f(h*6.,k*14.,time*1.54)).xyz-.5;
   let route=vec3f(r*cos(theta),.61*sin(19.*h+k)-14.*h,r*sin(theta));
   pos=f.heart.xyz+route+n*(1.1+2.2*h);
   let charge=sw(126.,134.,time)*sw(158.,151.,time);
   let flare=pow(sat(cos(h*16.+time*PI*2.+k)),5.);
   tint=mix(vec3f(1.,.082,.015),vec3f(1.,.88,.59),flare);
   energy=charge*(.09+1.06*flare)*(.34+.76*blink);
   size=.79+.57*rarity;
  }
  if(f.act.z>1.5){
   let index2=floor(s.x*12.);
   let angle=TAU/12.*index2;
   let u=s.y;
   let r=mix(.73,2.7+.072*beat-.52*sw(132.,135.96,time),u);
   let p=vec3f(8.*u,3.*index2,time*4.);
   let arc=noise(p).xyz-.5+.58*(noise(p*2.48).xyz-.5);
   let charge=sw(132.,135.85,time);
   pos=rz(vec3f(0.,r,0.)+.42*arc*sin(PI*u)+(j.xyz-.5)*.083,angle);
   tint=mix(ice,vec3f(1.,.127,.024),charge);
   energy=.23+.64*blink+beat*1.7;
   size=1.1+rarity;
  }
 }else{
  let a=time-160.;
  tint=mix(warm,ice,sw(.35,.68,j.z));
  if(time<164.){
   let rate=sw(160.,164.,time);
   let r=.5+8.*s.y;
   let angle=az+.86*a+s.y*.56;
   let z=fract(s.z-a*.58);
   let d=vec2f(cos(angle),sin(angle))*r;
   pos=f.eye.xyz+f.front.xyz*(z*54.)+f.right.xyz*d.x+f.up.xyz*d.y;
   energy=(.054+.32*blink)*(.049+pow(s.w,12.));
   energy*=sw(.001,.25,z)*sw(164.,162.,time);
   size=.63+rarity*.88;
  }else{
   pos=vec3f(10.*(s.x-.5),4.3*pow(s.y,2.),9.*(s.z-.5));
   pos.y+=.25*sin(TAU*j.y+a*.67);
   pos.x+=.21*cos(a*.58+s.y*4.);
   tint=mix(vec3f(.14,1.,.67),warm,j.y);
   energy=sw(164.,170.,time)*(.008+.19*blink)*pow(s.w,6.);
   size=1.+2.*rarity;
  }
 }
 // Sparking rivulets streaming out of the first fractured crystal.
 if((time<9.||(time>=36.&&time<46.))&&index<4200u){
  let a=TAU*(floor(s.x*13.)/13.+.022*sin(j.x+time));
  let r=fract(s.z+.18*time);
  let drift=vec3f(r*1.41+.31,.01,.56*sin(a)+.013*s.y);
  let p=rz(drift,a+r*r*.94+sin(time*.27)*.62)+(j.xyz-.5)*(.064+.19*r*r);
  let h=heartSize(time);
  let d=2.*f.view.w;
  let loc=f.flair.xy+h*p.xy;
  pos=f.eye.xyz+1.36*(f.front.xyz*(1.+h*d*p.z)+(f.right.xyz*loc.x+f.up.xyz*loc.y)*d);
  energy=sw(.0,.29,r)*sw(1.,.42,r)*(.026+.29*blink)*sw(9.,4.,time);
  tint=mix(ice,warm,s.y);size=.62+rarity;
  if(time>=36.){
   let u=fract(s.z+.437*time);
   let v=u*u;
   let interval=TAU*(s.x+v*1.91-.22*time);
   let flow=vec2f(-.46,.11)*v+bearing(interval)*(.006+.049*v+.036*pow(j.z,4.))+.01*(j.xy-.5);
   let look=f.flair.xy+flow;
   pos=f.eye.xyz+1.36*(f.front.xyz*(1.114+.12*u)+(f.right.xyz*look.x+f.up.xyz*look.y)*d);
   tint=mix(vec3f(.06,.38,1.),warm,sw(.82,.028,u));
   energy=(.091+.21*blink)*sw(1.,.31,u);
  }
 }
 // Gold motes leave the aureole and spread into ripples on the water.
 if(time>151.&&time<169.&&index<4200u){
  let at=time-161.;
  let fade=sw(151.,154.,time)*sw(169.,167.,time);
  let shed=sw(165.49+s.y*.73,167.74+s.y,time);
  let a=fract(s.z+at*(.27+.072*j.y));
  let born=sw(0.,.09,a)*sw(1.,.61,a);
  let arm=floor(8.*s.x)*PI*.25+.14*sin(at*.83)-.22*at;
  let angle=arm+1.83*a*a+.31*a+.083*a*(s.w-.5);
  let r=.796+.92*a+.38*a*a*j.z;
  var p=vec3f(cos(angle)*r,sin(angle)*r,.23*sin(arm*3.+at)*a);
  if(j.x<.31){
   let track=floor(s.x*6.)*TAU/6.;
   let u=fract(s.w-at*.39);
   let orb=satellite(track,at);
   let bend=mix(rz(orb,-.52),orb,u);
   p=bend*(.48+.52*u)+(j.xyz-.5)*.068;
   p.z+=.14*sin(u*PI*2.);
   p*=1.+.86*sw(165.,166.57,time);
  }
  let rad=.05+.133*sw(154.,160.8,time)-.119*sw(162.,166.1,time);
  let loc=f.flair.xy+rad*(p.xy+vec2f(0.,.31*sw(163.3,166.,time)));
  pos=f.eye.xyz+1.36*(f.front.xyz*(1.+p.z*rad)+(f.right.xyz*loc.x+f.up.xyz*loc.y)*2.*f.view.w);
  let w=TAU*s.x+2.*shed+time*.23;
  let z=(1.5+1.1*s.y)*(.065+shed);
  let lake=vec3f(z*cos(w),-.11+(.62+.6*rarity)*sin(PI*shed),z*sin(w));
  pos=mix(pos,lake,shed);
  tint=mix(vec3f(1.,.49,.105),vec3f(.11,.92,.69),sw(.76,.93,s.w));
  energy=.093*fade*born*(.22+blink+1.4*shed)*(1.-.7*shed);
  size=.66+rarity*1.44;
 }
 // A handful of the same filaments that brought the heart now carry pollen.
 if(time>169.&&index<8100u){
  let age=sw(169.3+s.w*2.7,175.+j.x*2.,time);
  let phase=az+time*1.27+4.*age;
  let h=1.04+age*(1.48+1.61*j.z);
  let r=age*(1.93+.83*s.y)+.065;
  let a=vec3f(r*cos(phase),h+.41*sin(3.*phase+2.*age),r*sin(phase));
  pos=vec3f(a.x+age*age*.85,a.y,a.z);
  let ember=pow(s.w,12.);
  energy=sw(.00,.34,age)*sw(1.,.68,age)*(.019+blink*.65)*(.034+.6*ember);
  tint=mix(vec3f(.24,.96,.62),vec3f(1.,.69,.193),j.y);
  size=.88+1.41*rarity;
 }
 // Spores separate from actual growing shoot tips, including in the mirror's coordinate system.
 if(time>166.&&time<172.&&index>=9000u&&index<12368u){
  let id=(index-9000u)/8u;
  let start=parts[id*2u].dims.w;
  let age=11.*sw(165.87,173.22,time)-start;
  let tip=wood(324u+u32(24.*s.y),id);
  let seed=tip.world;
  let delay=sw(.0,.13,age);
  let phase=sw(.034+j.z*.29,2.39+s.y,age);
  let orbit=az+phase*4.61;
  let lift=vec3f(.22*breeze(seed)+.49*axis.x,.23+.56*s.z,.41*axis.z);
  pos=seed+phase*lift+(.017+.097*phase)*vec3f(cos(orbit),sin(orbit),sin(orbit+1.61));
  tint=mix(vec3f(.143,.93,.58),vec3f(1.,.56,.124),s.y);
  energy=delay*sw(1.,.28,phase)*(.059+.18*blink+.17*f.light.x)*(.36+.81*j.w);
  size=.87+1.82*j.z;
 }
 // Two low clouds of fireflies over the flowering banks.
 if(time>167.&&index>=8100u&&index<8412u){
  let x=select(-1.,1.,s.w>.5);
  let a=time-166.;
  let y=az+1.27*a;
  let flash=pow(sat(sin(1.9*a+71.*j.w)),8.);
  let rise=sw(1.2+4.*j.z,3.7+4.*j.z,a);
  pos=vec3f(x*(1.41+2.41*s.x)+.23*cos(y),-.04+rise*(s.y*.72+.091*sin(2.*y)),.78-3.65*s.z+.21*sin(y));
  tint=mix(vec3f(.28,.93,.61),vec3f(1.,.684,.095),j.x);
  energy=rise*(.018+.69*flash)*sw(11.,7.,a);
  size=1.33+1.11*flash;
 }
 let clip=project(pos);
 let z=clip.w;
 if(z<.08||abs(clip.x)>z*1.15||abs(clip.y)>z*1.2){
  dustOut[index]=Speck(vec4f(4.,4.,1.,0.),vec4f(0.));return;
 }
 let scale=f.view.y/900.;
 let defocus=select(min(28.,abs(1./z-1./max(.5,f.motion.x))*10.*f.motion.y),.66,index<4200u&&time<46.);
 let radius=max(.94,(size+defocus)*scale);
 let a=energy*dim*(1.+.43*beat)*f.motion.z*scale*scale/(radius*radius)*min(4.,8./z);
 dustOut[index]=Speck(vec4f(clip.xyz/z,radius),vec4f(tint*a,defocus));
}
struct DustV{@builtin(position) p:vec4f,@location(0) delta:vec2f,@location(1) tint:vec4f}
@vertex fn dustV(@builtin(vertex_index) i:u32,@builtin(instance_index) n:u32)->DustV{
 let sp=dustIn[n];let corner=vec2f(f32(i&1u),f32(i>>1u))*2.-1.;
 var v=corner*sp.point.w;
 if(f.clock.x>=160.&&f.clock.x<164.&&n>=4200u){
  let p=sp.point.xy*vec2f(f.view.z,1.);
  let dir=p/max(.0001,length(p));
  let extent=length(p)*f.view.y*.033;
  v=dir*corner.x*(extent+sp.point.w)+vec2f(-dir.y,dir.x)*corner.y*sp.point.w;
 }
 return DustV(vec4f(sp.point.xy+v*2./f.view.xy,sp.point.z,1.),corner,sp.radiance);
}
@fragment fn dustF(i:DustV)->@location(0) vec4f{
 let r=dot(i.delta,i.delta);let rim=1.-sw(.78,1.,r);
 let v=mix(3.7*exp(-4.72*r),.86+.38*r*r,sw(1.,6.,i.tint.w));
 return vec4f(i.tint.rgb*v*rim,0.);
}
