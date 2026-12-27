// A single light direction in world space for the sky, shadows, scatter,
// reflected sunlight and the flare in the lens. Water level is y = -.161.
// Light and pressure travel away from the tree along the same wave front.
fn swell(x:vec2f)->f32{
 let r=length(x);
 let v=(f.clock.x-166.25)*1.41-r;
 let a=v-.083*sin(5.*x.y+3.*x.x);
 return sw(-.1,.29,a)*sw(1.21,.32,a)+.74*sw(4.55,5.12,a)*sw(6.23,5.14,a);
}
fn breeze(p:vec3f)->f32{
 let t=f.clock.x;
 let gust=sw(169.54,171.62,t-.23*p.x)*sw(173.13,171.7,t-.23*p.x);
 return sin(t*1.53+p.z*1.12+p.x*.88)+.39*cos(3.*t+p.y*4.7+p.x*.77)+gust*.88;
}
fn fluteTint(p:vec3f)->f32{return sin(p.x*271.+p.z*241.+sin(p.y*17.));}
@group(1) @binding(15) var bankMap:texture_depth_2d;
fn exposureMap(p:vec3f)->vec4f{
 let q=p-vec3f(-1.,1.62,4.8);
 let s=f.sun.xyz;
 let x=normalize(cross(vec3f(0.,1.,0.),s));
 let y=cross(s,x);
 return vec4f(dot(q,x)/18.3,dot(q,y)/5.74,.5-dot(q,s)/58.,1.);
}
fn valleyLight(p:vec3f)->f32{
 let q=exposureMap(p);
 let uv=vec2f(.5)+vec2f(.5,-.5)*q.xy;
 let a=vec2f(.00069,.00029);let b=vec2f(-a.y,a.x);
 let z=q.z-.00041;
 let k=textureSampleCompareLevel(bankMap,sunSampler,uv-a,z)+textureSampleCompareLevel(bankMap,sunSampler,uv+a,z)
 +textureSampleCompareLevel(bankMap,sunSampler,uv-b,z)+textureSampleCompareLevel(bankMap,sunSampler,uv+b,z);
 return mix(.25*k,1.,sw(.91,1.,max(abs(q.x),abs(q.y))));
}
fn sunPosition()->vec2f{
 let s=f.sun.xyz;
 return vec2f(dot(s,f.right.xyz),dot(s,f.up.xyz))/(2.*f.view.w*dot(s,f.front.xyz));
}
fn morning()->f32{return sw(164.85,173.45,f.clock.x);}
fn solar()->vec3f{return mix(vec3f(1.,.235,.063),vec3f(1.,.636,.284),morning());}
fn atmosphere(v:vec3f)->vec3f{
 let day=morning();
 let h=exp(-5.2*abs(v.y));
 let c=mix(vec3f(.024,.093,.12),vec3f(.061,.163,.236),day);
 let red=mix(vec3f(.052,.063,.142),vec3f(.241,.169,.121),day);
 let d=max(0.,1.-dot(v,f.sun.xyz));
 let aureole=exp(-d*6.)+.66*exp(-d*66.);
 return mix(c,red,h)+solar()*aureole*(.012+.245*day);
}
fn lakeMist(c:vec3f,p:vec3f)->vec3f{
 let r=distance(p,f.eye.xyz);
 let rd=normalize(p-f.eye.xyz);
 let day=morning();
 let fog=atmosphere(rd);
 let glow=pow(sat(dot(f.sun.xyz,rd)),24.);
 let mist=cloud(vec3f(p.x*.32-f.clock.x*.19,p.y*1.82,p.z*.38));
 let low=exp(-max(.0,p.y+.1+mist*.91)*1.51)*sw(3.,16.,r);
 let mass=.0077*max(0.,r-2.1)+(.156+max(0.,mist*.69))*low+.091*sw(7.,19.,r)*exp(-square(p.y*.68));
 let backscatter=solar()*day*glow*low*(.22+.27*mist);
 let sunset=mix(fog*.35+ice*.013,fog,day);
 return mix(c,sunset+backscatter,1.-exp(-mass));
}
fn crossing(uv:vec2f)->f32{
 let q=vec3f(uv*vec2f(4.,12.),f.clock.x*.29);
 let veil=max(0.,cloud(q)*.36+.31*uv.y);
 return sw(162.76+veil,163.79+veil*.66,f.clock.x);
}
fn valleyFade(c:vec3f,p:vec3f)->vec3f{
 let fogged=lakeMist(c,p);
 if(f.clock.x>=164.18||f.eye.y<0.){return fogged;}
 let clip=project(p);
 let uv=vec2f(.5)+clip.xy/clip.w*vec2f(.5,-.5);
 let dim=vec2i(textureDimensions(sceneTex));
 let spaceColor=textureLoad(sceneTex,clamp(vec2i(uv*vec2f(dim)),vec2i(0),dim-1),0);
 return mix(spaceColor.rgb,fogged,crossing(uv));
}
fn horizon(rd:vec3f,t:f32)->vec3f{
 let a=morning();
 let q=vec2f(atan2(rd.x,rd.z),asin(rd.y));
 let sun=f.sun.xyz;
 let r=distance(rd,sun);
 let glow=solar();
 let zenith=mix(vec3f(.001,.007,.028),vec3f(.017,.094,.18),a);
 let haze=exp(-4.8*abs(rd.y));
 var c=mix(zenith,atmosphere(rd)*(.41+.74*a),haze);
 c+=glow*(.035+.72*a)*exp(-5.1*r);
 let axis=normalize(vec3f(.386,.271,1.));
 let ex=normalize(cross(vec3f(0.,1.,0.),axis));
 let off=vec2f(dot(rd,ex),dot(rd,cross(axis,ex)));
 let moon=length(off);
 let arc=R(off,-.287);
 let orbit=length(arc*vec2f(1.,5.83));
 let ring=sw(.137,.158,orbit)*sw(.263,.195,orbit)*sw(.003,.004,abs(orbit-.198));
 let band=(.48+.21*cos(orbit*278.)+.17*sin(orbit*531.))*ring;
 let rim=vec3f(.33,.72,.96)*(.061+.099*sat(-arc.x*5.));
 let sweep=q.x+.113*q.y+.062*sin(t*.37+q.x*4.+q.y*2.);
 let strand=cloud(vec3f(sweep*3.+t*.11,q.y*.67,t*.13));
 let aurora=sw(.2,.0,abs(q.y-.339-.34*strand+.13*q.x))*sw(.18,.38,q.y);
 let ripple=noise(vec3f(sweep*63.,strand*4.,t*.33)).y;
 c+=mix(ice,vec3f(.07,1.,.61),sw(-.17,.11,strand))*aurora*sw(173.,166.,t)*(.009+.081*ripple*ripple);
 let streak=R(q,.58);
 let layer=floor(streak.y*16.);
 let rnd=hash2(vec2f(layer,83.));
 let age=(t-162.3-rnd*3.7)*(.68+.53*rnd);
 let behind=.94-1.43*rnd-.47*age-streak.x;
 let ortho=abs(streak.y-(layer+.34+.32*rnd)/16.);
 let tail=sw(-.004,.001,behind)*exp(-max(behind,0.)*14.);
 let thread=exp(-ortho*640.)+.08*exp(-ortho*103.);
 let ember=thread*tail*sw(.0,.36,age)*sw(1.,.62,age)*sw(.024,.21,q.y);
 c+=mix(ice,vec3f(1.,.65,.31),rnd)*ember*(.14+.53*rnd);
 c+=ice*.019*exp(-moon*4.);
 if(moon<.114){
  let n=normalize(vec3f(off,sqrt(.012996-moon*moon)));
  let m=cloud(n*5.)+.37*cloud(n*29.);
  let dir=normalize(vec3f(dot(sun,ex),sun.y-.31,-.62));
  c=c*.52+vec3f(.39,.61,.83)*sat(dot(n,dir))*(.27+.22*m)+ice*.051*pow(moon/.114,23.);
 }
 c+=rim*band*select(1.,sw(.0,-.004,arc.y),moon<.114);
 // Wisps on a horizontal cloud deck, illuminated on their sunward side.
 let v=vec3f(rd.x,.087,rd.z)*2.15/max(.069,rd.y+.131)+vec3f(t*.075,t*.009,4.);
 let vapor=noise(v*.81).rgb;
 let veil=cloud(v+vapor*1.15)+.45*cloud(v*3.1);
 let opacity=sw(-.036,.264,veil)*sw(.019,.17,rd.y);
 let edge=cloud(v+vapor*1.15+sun*.52);
 let gleam=sw(-.09,.27,veil-edge);
 let shade=mix(vec3f(.019,.046,.074),vec3f(.116,.143,.211),a);
 let cloudColor=shade+glow*(.08+gleam*.56)*a*(.63+1.7*exp(-r*3.));
 c=mix(c,cloudColor,opacity*.63);
 c+=glow*(.16+a)*(.019/(.009+r*1.44)+sw(.038,.034,r)*5.1*sw(-.028,.009,sun.y))*(.99-opacity*.77);
 return c;
}
fn islandLevel(xz:vec2f)->f32{
 let d=length(xz*vec2f(.587,.81));
 let p=vec3f(xz*3.7,1.);
 let rough=cloud(p)*.21+.046*cloud(p*5.);
 return -.024-.084*d*d-.361*sw(.81,1.28,d+rough*1.94+.059*sin(7.*xz.y)+.047*sin(11.*xz.x))+rough;
}
fn earth(p:vec2f)->f32{
 let r=length(p*vec2f(.3937,.5376));
 return mix(-.19,islandLevel(p),sw(166.05+r*1.91,166.99+r*2.31,f.clock.x));
}
fn terrace(theta:f32,q:f32)->vec3f{
 let a=vec3f(theta*6.1,2.1*q,46.);
 let ridge=cloud(a)+.36*cloud(a*3.);
 let key=sw(.04,.48,abs(theta+.426));
 let d=12.5+q*8.2+.82*ridge;
 let high=.177+key*(1.37+ridge*2.64+.57*sin(theta*7.7+q*3.12))+.16*sin(7.*theta);
 let y=sw(0.,.58,q)*high+.17*ridge;
 return vec3f(d*sin(theta),y-.166,d*cos(theta));
}
// Four folded ranges and an eroded island. Faces are lit in world space.
// Their reflection is rendered with the same triangles seen from below.
@vertex fn terrain(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{
 let uv=vec2f(f32(v%257u)/256.,f32(v/257u)/32.);
 var p=vec3f(0.);
 let k=f32(id);
 let birth=1.;
 var al=0.;
 if(id==0u){
  let a=TAU*uv.x;
  let xz=uv.y*vec2f(2.54*cos(a),1.86*sin(a));
  p=vec3f(xz.x,earth(xz),xz.y);
 }else{
  if(id==5u){
   p=terrace((uv.x-.52)*2.79,uv.y);p.y=(p.y+.181)*birth-.181;
   return Surface(project(p),p,uv,vec3f(0.),vec3f(0.),vec2f(0.),vec4f(k,0.,0.,0.));
  }
  let theta=(uv.x-.5)*2.97-.064;
  let flank=uv.y;
  let d=13.+6.*k+k*k*1.89;
  let valley=sw(.037,.43,abs(theta+.514)+.034*sin(17.*theta));
  let v=vec3f((theta+.21*k)*4.6,k*18.,flank*1.32);
  let wear=cloud(v*3.)+.31*cloud(v*11.);
  let shape=.49-abs(cloud(v+vec3f(0.,0.,wear*.27)));
  let outcrop=cloud(v*.79+vec3f(2.,.5,3.));
  let ridge=.063+.18*shape+.29*outcrop+wear*.138;
  let rise=(.23+k*.239)*max(.037,ridge)*(.23+.94*valley);
  al=pow(sin(PI*flank),1.44)*rise;
  let distance=d*(.72+flank*.51+.054*wear);
  let xz=distance*vec2f(sin(theta),cos(theta));
  p=vec3f(xz.x,-.201+(d*al+.085)*birth,xz.y);
 }
 return Surface(project(p),p,uv,vec3f(0.),vec3f(0.),vec2f(0.),vec4f(k,al,0.,0.));
}
@fragment fn geology(i:Surface)->@location(0) vec4f{
 let p=i.world;
 let dp=cross(dpdx(p),dpdy(p));
 let n=normalize(dp+vec3f(0.,1e-10,0.))*select(1.,-1.,dp.y<0.);
 let k=i.code.x;
 if(p.y<-.161){discard;}
 let day=morning();
 let sun=f.sun.xyz;
 let v=normalize(f.eye.xyz-p);
 var c=vec3f(0.);
 if(k==0.){
  let seed=noise(p*64.);
  let bank=cloud(p*12.)+seed.y*.28;
  let l=normalize(n+(seed.xyz-.5)*.61);
  let turf=sw(-.126,-.033,p.y+.065*bank);
  let b=mix(vec3f(.012,.016,.014),vec3f(.109,.057,.024),seed.g);
  let moss=mix(vec3f(.016,.079,.034),vec3f(.14,.227,.046),sw(-.17,.36,bank));
  let ao=sw(.0,.76,length(p.xz));
  let sky=.36+.64*l.y;
  let shadeFactor=visibility(p+.007*l);
  c=mix(b,moss,turf)*(.13+.28*sky+shadeFactor*sat(dot(l,sun))*1.4)*(.35+.65*ao);
  c+=vec3f(.18,.132,.064)*pow(sat(dot(l,normalize(v+sun))),21.)*shadeFactor*(1.-turf);
  c*=.25+.81*day;
  let dist=length(p.xz);
  let roots=atan2(p.z,p.x+.0001);
  let radial=roots*13.+sin(roots*5.+dist*4.)+5.2*cloud(p*5.)+1.3*bank;
  let capillary=pow(sat(cos(radial)),13.)+.37*pow(sat(cos(2.53*radial+sin(dist*11.))),9.);
  let flow=exp(-square((dist-(f.clock.x-166.64)*1.07)*3.4));
  let front=swell(p.xz);
  c+=mix(vec3f(.076,.98,.62),solar(),seed.x)*(.009+capillary)*(.22*front+.37*flow)*sw(1.64,.11,dist)*(.13+.71*seed.z);
  c+=vec3f(.023,.17,.038)*front*bank;
  c+=solar()*.18*pow(seed.z,11.)*shadeFactor*day;
 }else{
  let q=p*vec3f(.93,.32,.93);
  let block=cloud(q*.61+noise(q*.27).xyz);
  let mineral=cloud(q*2.3)+cloud(q*11.)*.27;
  let bed=noise(q*1.23).rgb;
  let norm=normalize(n+(bed-.5)*.97);
  let slope=sat(norm.y);
  let snow=sw(7.1,12.4,p.y+block*4.+mineral*5.+slope*2.8)*sw(.23,.82,slope+mineral);
  let strata=sw(.08,.46,cos(p.y*6.+block*17.));
  let crag=vec3f(.14,.123,.115)*(.69+.29*strata+.32*block);
  let forest=mix(vec3f(.016,.039,.05),vec3f(.081,.156,.112),sat(.47+mineral+block));
  let paint=mix(mix(crag,forest,sw(.19,.69,slope)*sw(8.,2.,p.y)),vec3f(.86,.89,.95),snow);
  let l=sat(dot(sun,norm));
  let cold=vec3f(.087,.184,.278)*(.57+.43*slope);
  let bounce=sat(dot(norm,normalize(vec3f(.68,.43,-.61))));
  c=paint*(cold+solar()*(l*1.82+.28*bounce)*day)*(.58+day);
  if(k==5.){
   c=forest*(.067+sat(n.y)*.29+.17*mineral)*(.27+day);
  }
  c+=ice*.018*pow(1.-abs(dot(norm,v)),4.);
  c*=mix(vec3f(.23,.34,.48),vec3f(1.),day);
 }
 if(k==0.||k==5.){
  let shade=valleyLight(p+.019*n);
  c*=.32+.72*shade;
 }
 return vec4f(valleyFade(c,p),1.);
}
// A falling blossom and its contact wave share a position and an audio tick.
fn landing(j:f32)->vec3f{
 let a=3.74+2.18*fract(.381966*j+.22);
 let r=1.89+.89*fract(.683*j);
 return vec3f(r*cos(a),172.375+j*.25,r*sin(a));
}
fn waterLight(rd:vec3f,uv:vec2f,sky:vec3f)->vec3f{
 let t=f.clock.x;
 let day=morning();
 let sun=f.sun.xyz;
 let path=-(f.eye.y+.161)/min(-.0001,rd.y);
 let p=f.eye.xyz+rd*path;
 let d=length(p.xz);
 let pathFade=sw(24.,5.,path);
 let wind=vec2f(.056,-.179)*t;
 let a=vec3f(p.xz*vec2f(1.91,6.82)+wind*2.,.11*t);
 let b=vec3f(p.xz*vec2f(6.,22.)-wind*2.8,.4*t);
 let normal=noise(a).xy-.5+(noise(b).xy-.5)*.41;
 let capillary=(noise(b*2.53).xy-.5)*pathFade;
 let impact=d-(t-165.91)*1.32+.24*cloud(a*.49)+.098*cloud(a*1.13);
 let wake=exp(-abs(impact)*3.41)*sw(166.,166.37,t)*sw(169.92,167.,t);
 let crest=sin(impact*21.+normal.y*.76);
 let outward=p.xz/max(d,.001);
 // Secondary wave fronts from the scattered gold motes. Each drop
 // touches the surface on a separate sixteenth of the musical bar.
 var tip=outward*.019*crest*wake;
 var ring=0.;
 if(t>166.&&t<172.3&&d<6.){
  let grid=p.xz*.76;
  let cell=floor(grid);
  let random=hash2(cell);
  let center=.22+.56*vec2f(random,hash2(cell+.271));
  let v=fract(grid)-center;
  let r=length(v);
  let dt=t-(166.625+.125*floor(29.*random));
  let delta=r-dt*.41;
  let pulse=sw(.0,.14,dt)*sw(1.27,.51,dt)*sw(.234,.108,r)*exp(-abs(delta)*23.);
  tip+=.045*pulse*v/max(.01,r)*sin(147.*delta);
  ring=pulse*pow(.5+.5*cos(147.*delta),3.);
 }
 if(t>=172.375&&p.z< -.51&&d<3.91){
  let first=floor((t-172.375)*4.);
  for(var j=0.;j<5.;j+=1.){
   let id=first-j;
   if(id<0.||id>=12.){continue;}
   let hit=landing(id);
   let q=p.xz-hit.xz;
   let age=t-hit.y;
   let r=length(q);
   let x=39.*(r-.466*age);
   let envelope=sw(1.23,.14,age)*exp(-.46*abs(x));
   tip+=.047*q/max(.012,r)*sin(2.2*x)*envelope;
   ring+=envelope*(.31+.29*cos(2.2*x));
  }
 }
 let tilt=tip+(normal+capillary*.16)*vec2f(.021,.046)*(.33+.86*pathFade);
 let n=normalize(vec3f(tilt.x,1.,tilt.y));
 let glint=reflect(rd,n);
 let fresnel=pow(sat(1.+dot(rd,n)),4.);
 let jitter=(tilt.y*f.front.z+tilt.x*f.front.x);
 let shift=vec2f(dot(tilt,f.right.xz)*.57,jitter)*(.47+.86*abs(rd.y));
 let refUV=clamp(uv+shift,vec2f(.001),vec2f(.999));
 let refl=textureSampleLevel(mirror,linearS,refUV,0.);
 let dSun=max(0.,1.-dot(glint,sun));
 let reflSky=horizon(glint,t);
 let reflected=refl.rgb+reflSky*(1.-refl.a);
 let local=sw(2.4,1.5,length(p.xz*vec2f(1.,1.35)));
 let sway=vec3f(normal.x,0.,normal.y)*.31;
 let h=vec3f(.096,0.,-.034);
 let localLight=valleyLight(p+sway)*.51+.24*valleyLight(p+h)+.25*valleyLight(p-h);
 let shadeFactor=mix(1.,visibility(p+sway*.33),sw(6.2,3.4,d)*.63)*(.59+.41*localLight);
 let depth=sat((-islandLevel(clamp(p.xz,vec2f(-4.),vec2f(4.)))-.163)*3.);
 let shoal=local*(1.-depth)*sw(166.2,168.64,t);
 let base=mix(vec3f(.002,.031,.044),vec3f(.031,.124,.089),shoal);
 var c=base*(.21+.66*day)*(.34+.66*shadeFactor);
 c*=.61+.39*shadeFactor;
 c+=reflected*(.29+.51*fresnel)*(.91+.09*shadeFactor)*mix(vec3f(.46,.74,.86),vec3f(.98),fresnel);
 c+=solar()*day*shadeFactor*(exp(-dSun*183.)*.168+exp(-dSun*1608.)*.96);
 let bankDist=abs(islandLevel(clamp(p.xz,vec2f(-4.),vec2f(4.)))+.161);
 let foam=sw(.084,.0,bankDist+normal.x*.067)*local*sw(166.5,168.8,t);
 c+=foam*(.23+.56*normal.y)*vec3f(.23,.33,.26)*(.11+.72*day);
 c*=1.-.46*foam;
 c+=solar()*(.016+.094*day)*shoal*sw(.27,.62,normal.y)*shadeFactor;
 c+=mix(ice,solar(),sat(.51+.62*crest))*wake*(.011+.16*sw(.73,1.,crest))*(.61+.44*normal.y);
 c+=warm*(exp(-6.*d-2.81*abs(t-166.))*.82+ring*.28);
 let caustic=noise(vec3f(p.xz*12.+tilt*5.,t*.39));
 let lace=exp(-48.*abs(caustic.g-caustic.b));
 c+=vec3f(.093,.25,.17)*shoal*shadeFactor*day*lace;
 c+=solar()*day*.21*ring;
 let horizonMist=sw(7.5,25.,path);
 let dawnTint=atmosphere(normalize(vec3f(rd.x,0.,rd.z)))*(.23+.59*day);
 let swirls=cloud(vec3f(p.xz*.38-t*.057,.075*t));
 c=mix(c,dawnTint,horizonMist*(.47+.46*swirls));
 let rain=sw(162.73,163.45,t);
 return mix(sky,c,rain*sw(.0,-.008,rd.y));
}

@group(1) @binding(13) var depthSamples:texture_depth_multisampled_2d;
@group(1) @binding(14) var basin:texture_2d<f32>;
// Resolve linear camera space depth including the analytic water plane.
fn eyeDepth(px:vec2i)->f32{
 let ij=clamp(px,vec2i(0),vec2i(f.view.xy)-1);
 let z=textureLoad(depthSamples,ij,0);
 let scene=.035/(1.00002-z);
 let v=(f32(ij.y)+.5)/f.view.y-.5;
 let water=(f.eye.y+.161)/(2.*f.view.w*max(.001,v));
 return min(scene,water);
}
fn relief(px:vec2i,z:f32,width:f32)->f32{
 let dz=z-eyeDepth(px);
 return clamp(dz/width,-1.,1.)*sw(.86,.12,abs(dz));
}
@fragment fn illumination(i:Screen)->@location(0) vec4f{
 let px=vec2i(i.uv*f.view.xy);
 let z=eyeDepth(px);
 let m=hash2(i.p.xy);
 let w=z*2.*f.view.w/f.view.y;
 var occlusion=0.;
 var axis=bearing(m*PI);
 for(var j=0;j<8;j++){
  let x=(f32(j)+m)*.122;
  let size=2.+min(.18/w,28.)*x*x;
  let d=vec2i(round(size*axis));
  let r=size*w*1.24;
  let step=relief(px+d,z,r)+relief(px-d,z,r);
  occlusion+=max(step-.09,0.);
  axis=R(axis,2.39996);
 }
 let rd=ray(i.uv);
 let rayLength=z/dot(rd,f.front.xyz);
 let focus=dot(f.sun.xyz,rd);
 let power=sw(166.94,171.42,f.clock.x)*sw(.72,.982,focus);
 var scatter=0.;
 if(power>.002){
  let len=length(f.eye.xz);
  let start=max(.0,len-5.7);
  let end=max(start,min(rayLength,len+2.1));
  let a=(end-start)/19.;
  let step=rd*a;
  let source=f.eye.xyz+rd*start+step*m;
  let v=vista(source);
  let dv=vista(source+step)-v;
  for(var j=0;j<19;j++){
   let q=v+dv*f32(j);
   let uv=.5+vec2f(.5,-.5)*q.xy;
   let lit=textureSampleCompareLevel(sunZ,sunSampler,uv,q.z-.00009);
   let d=sw(.5,.364,max(abs(uv.x-.5),abs(uv.y-.5)));
   let fog=exp(-.52*abs(source.y-.7+step.y*f32(j)));
   scatter+=lit*d*a*fog;
  }
  scatter*=power*(.009+.019*pow(sat(focus),67.));
 }
 return vec4f(sat(occlusion*.106)*sw(28.,11.,z),scatter,0.,1.);
}
