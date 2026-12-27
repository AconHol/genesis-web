@group(1) @binding(2) var bloomA:texture_2d<f32>;
@group(1) @binding(7) var bloomB:texture_2d<f32>;
@group(1) @binding(8) var bloomC:texture_2d<f32>;
@group(1) @binding(9) var bloomD:texture_2d<f32>;
fn readMain(uv:vec2f)->vec3f{return textureSampleLevel(sceneTex,linearS,uv,0.).rgb;}
@fragment fn halve(i:Screen)->@location(0) vec4f{
 let p=i.uv;let a=1./vec2f(textureDimensions(sceneTex));let b=vec2f(a.x,-a.y);
 var c=readMain(p)*.28;
 c+=(readMain(p+a)+readMain(p-a)+readMain(p+b)+readMain(p-b))*.105;
 let x=vec2f(1.85*a.x,0.);let y=vec2f(0.,1.85*a.y);
 c+=(readMain(p+x)+readMain(p-x)+readMain(p+y)+readMain(p-y))*.075;
 return vec4f(c,1.);
}
fn rgbFit(v:vec3f)->vec3f{
 let a=v*(2.51*v+.03);let b=v*(2.43*v+.59)+.14;
 return clamp(a/b,vec3f(0.),vec3f(1.));
}
fn glare(p:vec2f,tint:vec3f,strength:f32,r:f32)->vec3f{
 let x=length(p);let b=square(x)+.000081*r;
 let inner=.00047*r/b;
 let halo=.108*r/(1.+x*6.);
 let flare=exp(-abs(p.y)*124.)*exp(-abs(p.x)*2.9)*.31;
 let beam=.15*exp(-abs(p.y)*714.)*exp(-abs(p.x)*1.33);
 let angle=atan2(p.y,p.x+.00001);
 let spoke=pow(abs(cos(4.*angle+.23)),36.)*exp(-x*31.)*.36;
 let arc=.048*exp(-abs(x-.15*.5*r)*97.);
 return strength*(tint*(inner+halo+flare+arc+spoke+beam)+vec3f(.95,.68,.27)*square(inner)*.27);
}
fn luma(c:vec3f)->f32{
 let x=dot(c,vec3f(.262,.661,.077));
 return x/(1.+x);
}
// HDR edge search after resolving MSAA. Preserve the single pixel glints.
fn refine(p:vec2f,col:vec3f)->vec3f{
 let u=1./f.view.xy;
 let a=luma(readMain(p-u));
 let b=luma(readMain(p+vec2f(u.x,-u.y)));
 let c=luma(readMain(p+vec2f(-u.x,u.y)));
 let d=luma(readMain(p+u));
 let y=luma(col);
 let lo=min(y,min(min(a,b),min(c,d)));
 let hi=max(y,max(max(a,b),max(c,d)));
 if(hi-lo<max(.028,.098*hi)){return col;}
 let axis=vec2f(c+d-a-b,a+c-b-d);
 let dir=clamp(axis/(min(abs(axis.x),abs(axis.y))+.024+.027*(a+b+c+d)),vec2f(-5.),vec2f(5.))*u;
 let mid=.5*(readMain(p+dir*.1667)+readMain(p-dir*.1667));
 let full=.5*mid+.25*(readMain(p+dir*.5)+readMain(p-dir*.5));
 let w=luma(full);
 let aa=select(full,mid,w<lo||w>hi);
 return mix(col,aa,.83*sw(.028,.154,hi-lo));
}
fn lensEcho(p:vec2f,pos:vec2f)->vec3f{
 let r=length(p+pos*.58);
 let flare=exp(-abs(r-.111)*329.)+.2*sw(.11,.0,r);
 let uv=(p+pos*.27)*vec2f(.96,1.);
 let hex=max(abs(uv.x),dot(abs(uv),vec2f(.5,.866)));
 let haze=sw(.062,.048,hex)*.54+exp(-48.*length(p-pos*.43));
 let pupil=length(p+pos*1.16);
 let rainbow=exp(-abs(pupil-.31)*61.)*(.5+.5*cos(161.*pupil+vec3f(0.,2.,4.)));
 return ice*flare*.016+vec3f(1.,.24,.047)*haze*.089+rainbow*.017;
}
fn scatterLight(p:vec2f,uv:vec2f,t:f32)->vec3f{
 let q=vec2f(f.eye.w,f.right.w);
 let sun=vec2f(.5)+q*vec2f(1./f.view.z,-1.);
 let src=textureSampleLevel(bloomB,linearS,sun,0.).rgb;
 let visibility=sw(.37,3.2,src.x)*sw(.51,.47,abs(sun.x-.5))*sw(.51,.47,abs(sun.y-.5));

 let optical=glare(p-q,f.tone.rgb,.26,.67)+lensEcho(p,q)*2.1;
 return (optical*visibility)*f.front.w;
}
// Merge two contemporaneous render passes in scene-linear light.
@fragment fn edit(i:Screen)->@location(0) vec4f{
 let s=sat((f.up.w-.038)/.922);
 let style=i32(f.tone.w);
 let p=i.uv-.5;
 let w=vec2f(f.view.z,1.);
 let d=length(p*w);
 let travel=4.*s*(1.-s);
 if(s<=0.){return vec4f(readMain(i.uv),1.);}
 if(s>=1.){return textureSampleLevel(mirror,linearS,i.uv,0.);}

 var e=s;
 var speed=p*.036;
 if(style==1){
  let src=readMain(i.uv);let dst=textureSampleLevel(mirror,linearS,i.uv,0.).rgb;
  e=sw(.14*d,.72+.14*d,s+.039*travel*(dst.r-src.r));
  speed*=.24;
 }else if(style==2){
  speed=p*.142;
  e=sw(.51*d,.46+.51*d,s*1.1);
 }else if(style==3){
  let fog=cloud(vec3f(p*2.5,1.+s));
  let v=sat(.51-p.y*.72-p.x*.12+fog*.63);
  e=sw(.61*v,.37+.61*v,s);
  speed=vec2f(.003,.027);
 }else{
  speed=vec2f(-.079,.012);
  e=sw(.33+.49*p.x,.67+.49*p.x,s);
 }
 let warp=speed*.52*pow(travel,4.);
 var c=vec3f(0.);
 let jitter=hash2(i.p.xy);
 let span=length(warp*f.view.xy);
 let samples=min(select(4,10,style!=1&&travel>.78),1+i32(span*.91));
 for(var k=0;k<samples;k++){
  let z=((f32(k)+jitter)/f32(samples)-.5);
  if(e<1.){c+=readMain(i.uv-warp*(s+z))*(1.-e);}
  if(e>0.){c+=textureSampleLevel(mirror,linearS,i.uv+warp*(1.-s-z),0.).rgb*e;}
 }
 return vec4f(c/f32(samples),1.);
}
// Gather wide-angle light off the bloom buffers at their native scale.
// Direct glints, the solar aperture and hard edges remain at display resolution.
@group(1) @binding(16) var optics:texture_2d<f32>;
@fragment fn streak(i:Screen)->@location(0) vec4f{
 let uv=i.uv;let bend=uv;
 let p=(uv-.5)*vec2f(f.view.z,-1.);
 let t=f.clock.x;
 var shafts=vec3f(0.);
 for(var k=-6;k<=6;k++){
  let sp=f32(k);let px=vec2f(sp*abs(sp)*.004,.0);
  let v=textureSampleLevel(bloomB,linearS,bend+px,0.).rgb;
  shafts+=max(v-.37,vec3f(0.))*.040*(1.-abs(sp)*.15);
 }
 var hdr=shafts*vec3f(.72,.84,1.);
 if(f.act.w>.5&&f.front.w>.005){
 let q=vec2f(f.eye.w,f.right.w);
 let sun=vec2f(.5)+q*vec2f(1./f.view.z,-1.);
 let rayDelta=(sun-uv)*.048;
 var sum=vec3f(0.);
 let jitter=hash2(floor(uv*f.view.xy));
 for(var j=0;j<12;j++){
  let z=f32(j)+jitter;
  let x=textureSampleLevel(bloomB,linearS,uv+rayDelta*z,0.).rgb;
  sum+=max(x-.66,vec3f(0.))*(1.-.053*z);
 }
 hdr+=sum*.029*exp(-2.8*length(q-p))*f.front.w;
 }
 if(f.clock.x>168.&&f.clock.x<176.){
  let sun=sunPosition();
  let coord=vec2f(.5)+sun*vec2f(1./f.view.z,-1.);
  var sum=vec3f(0.);
  let amount=sw(168.,171.6,f.clock.x)*sw(176.,173.8,f.clock.x);
  let offset=hash2(i.p.xy);
  for(var h=0;h<23;h++){
   let st=(f32(h)+offset)/23.;
   let ins=textureSampleLevel(bloomA,linearS,mix(uv,coord,st*.83),0.).rgb;
   sum+=max(vec3f(0.),ins-.19)*(1.-st);
  }
  hdr+=sum*.016*amount*exp(-1.94*length(p-sun))*vec3f(1.,.87,.69);
 }
 return vec4f(hdr,1.);
}
@fragment fn finish(i:Screen)->@location(0) vec4f{
 let uv=i.uv;
 let p=(uv-.5)*vec2f(f.view.z,-1.);
 let rr=dot(p,p);
 let bend=(uv-.5)*(1.+rr*.002)+.5;
 let fringe=(uv-.5)*(.00036+rr*.00084+f.grade.z*.004);
 var hdr=vec3f(readMain(bend+fringe).r,readMain(bend).g,readMain(bend-fringe).b);
 if(f.clock.x<10.||f.clock.x>34.){hdr=refine(bend,hdr);}
 let a=textureSampleLevel(bloomA,linearS,bend,0.).rgb;
 let b=textureSampleLevel(bloomB,linearS,bend,0.).rgb;
 let c=textureSampleLevel(bloomC,linearS,bend,0.).rgb;
 let d=textureSampleLevel(bloomD,linearS,bend,0.).rgb;
 let shield=.78*sw(9.,5.,f.clock.x)+sw(152.,157.,f.clock.x)*sw(166.9,165.18,f.clock.x)*sw(.19,.03,length(p-f.flair.xy));
 hdr+=(1.-.69*shield)*f.grade.x*(a*.25+b*.24+c*.27+d*.31)+textureSampleLevel(optics,linearS,bend,0.).rgb;
 let t=f.clock.x;
 if(t<8.){
  var rays=vec3f(0.);
  for(var j=0;j<9;j++){
   let st=(f32(j)+hash2(i.p.xy))*.046;
   let v=textureSampleLevel(bloomB,linearS,mix(uv,vec2f(.5),st),0.).rgb;
   rays+=max(v-.54,vec3f(0.));
  }
  hdr+=rays*.068*sw(8.,4.6,t)*sw(.8,.21,length(p));
 }
 if(t>163.&&t<167.3){
  let line=.5+(f.eye.y+.161)/(2.*f.view.w*length(f.eye.xz));
  let depth=uv.y-line;
  if(depth>0.&&abs(p.x)<.245){
   let n=noise(vec3f(p*vec2f(29.,416.),t*.92)).xy-.5;
   let reflected=vec2f(uv.x,line-depth)+n*vec2f(.016,.045)*(.35+depth*3.);
   let fall=sw(163.,164.4,t)*sw(167.3,166.1,t)*sw(.245,.109,abs(p.x));
   hdr+=max(vec3f(0.),readMain(reflected)-.083)*fall*.37*exp(-depth*3.);
  }
 }
 let q=f.flair.xy;
 let delta=p-q;
 let hue=mix(vec3f(1.,.429,.121),vec3f(.13,.68,1.),f.light.a);
 let cover=sw(151.,154.,f.clock.x)*sw(167.,166.,f.clock.x);
 hdr+=glare(delta,hue,f.flair.w*(1.-cover*.955),1.+.23*f.clock.y);
 if(f.act.w>.5&&f.front.w>.005){hdr+=scatterLight(p,bend,f.clock.x);}
 hdr+=lensEcho(p,q)*f.flair.w*.72;
 let eyeF=length(p+q*.68);
 hdr+=ice*f.flair.w*.011*(sw(.066,.06,eyeF)+.6*exp(-abs(eyeF-.264)*186.));
 hdr+=f.grade.z*mix(vec3f(1.,.66,.36),vec3f(.4,.63,1.),f.light.w)*exp(-rr*3.);
 if(t>162.73){
  let br=textureSampleLevel(basin,linearS,bend,0.);
  let st=vec2f(1.56,1.56)/f.view.xy;
  let diag=vec2f(-st.x,st.y);
  let n=textureSampleLevel(basin,linearS,bend+st,0.).xy+textureSampleLevel(basin,linearS,bend-st,0.).xy+
        textureSampleLevel(basin,linearS,bend+diag,0.).xy+textureSampleLevel(basin,linearS,bend-diag,0.).xy;
  let y=br.x*.43+n.x*.1425;
  let scatter=(br.y*.47+.1325*n.y)*solar()*vec3f(1.,.89,.59);
  let shadow=1.-mix(.0,.57,y)*sw(162.82,164.56,t);
  hdr=hdr*shadow+scatter;
  let luminance=dot(hdr,vec3f(.26,.65,.09));
  let mids=sw(.01,.19,luminance)*sw(1.43,.44,luminance);
  hdr*=mix(vec3f(.83,.87,.98),vec3f(1.12,1.01,.88),sw(.059,.72,luminance));
  hdr+=vec3f(.017,.006,.002)*mids;
 }
 let local=(.85+.15*exp(-3.*rr))*(1.-.43*sw(.13,1.59,rr));
 hdr*=local*f.grade.y;
 let grain=hash2(i.p.xy+fract(f.clock.x*.787)*714.)-.5;
 let col=pow(rgbFit(max(hdr,vec3f(0.))),vec3f(.452));
 let lum=dot(col,vec3f(.27,.63,.10));
 let toe=sw(.26,.017,lum);
 let mixcol=mix(vec3f(lum),col,.976)+vec3f(.001,.005,.012)*toe-vec3f(.0,.005,.014)*lum*lum;
 return vec4f((mixcol+grain*(.013+.008*lum))*f.grade.w,1.);
}
