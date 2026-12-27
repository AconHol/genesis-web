@vertex fn stator(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{
 let b=parts[id];
 let a=b.pos.x;
 let mech=b.mark.w;
 let t=f.clock.x-132.;
 let pinch=sw(0.,3.96,t);
 let theta=a+select(.057*t*sign(b.pos.z),0.,mech>.5);
 let c=corner(v,b.dims.xyz*.5);
 let travel=mech*(.14+.072*f.clock.y-.52*pinch);
 let p=rz(c.p+vec3f(b.pos.w,b.pos.y+travel,b.pos.z),theta);
 return Surface(project(p),p,c.uv,rz(c.normal,theta),rz(c.tan,theta),c.wh,vec4f(b.mark.x,b.dims.w,b.mark.y,mech));
}
@fragment fn winding(i:Surface)->@location(0) vec4f{
 let n=bevel(i,.018);let v=normalize(f.eye.xyz-i.world);
 let seed=i.code.x;let k=i.code.y;
 let copper=vec3f(.96,.433,.15);
 let a=sw(132.,135.92,f.clock.x);
 let albedo=select(vec3f(.094,.136,.155),copper,k==2.);
 let power=pow(sat(cos(PI*f.clock.x-1.6*abs(i.world.z)+seed*.54)),6.);
 let hot=mix(ice,vec3f(1.,.054,.004),a);
 let edge=sw(.022,.005,min(min(i.uv.x,1.-i.uv.x)*i.wh.x,min(i.uv.y,1.-i.uv.y)*i.wh.y));
 let light=sat(dot(-normalize(i.world),n));
 var c=chrome(n,v,albedo,1.)*(.081+.59*i.code.w+edge*.22);
 c+=albedo*light*warm*(.21+.58*edge)*(.66+f.clock.y);
 c+=hot*(edge*.054+power*.44)*light*i.code.w;
 let face=i.uv*i.wh;
 let d=min(i.uv,1.-i.uv)*i.wh;
 let thread=sw(.66,.94,cos(face.y*188.+.21*sin(18.*face.x)));
 let vent=sw(.42,.11,abs(fract(face.x*7.5)-.5))*sw(.051,.11,d.y);
 let filigree=sw(.006,.001,abs(min(d.x,d.y)-.049));
 let lock=sw(.022,.014,length(d-.056));
 c*=.56+.32*thread+.14*(1.-vent);
 c+=copper*(.37*filigree+.33*lock+.17*thread)*light;
 c+=ice*filigree*.26*power;
 if(k>2.5){c=hot*(.24+power*1.83+i.code.w*1.13)*select(1.,.22,k>3.5);}
 return vec4f(c*exp(-.18*abs(i.world.z)),1.);
}
fn vista(p:vec3f)->vec4f{
 let q=p-select(vec3f(0.,9.,63.),vec3f(0.,1.47,0.),f.clock.x>160.);
 let x=normalize(cross(vec3f(0.,1.,0.),f.sun.xyz));
 let y=cross(f.sun.xyz,x);
 if(f.clock.x>160.){return vec4f(dot(q,x)*.31,dot(q,y)*.39,.5-dot(q,f.sun.xyz)*.087,1.);}
 return vec4f(dot(q,x)/76.,dot(q,y)/46.,.5-dot(q,f.sun.xyz)/286.,1.);
}
@fragment fn depthOnly()->@location(0) vec4f{return vec4f(0.);}
@vertex fn tower(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{return build(v,id);}
@vertex fn shadeMap(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->@builtin(position) vec4f{return vista(build(v,id).world);}
@group(1) @binding(11) var sunZ:texture_depth_2d;
@group(1) @binding(12) var sunSampler:sampler_comparison;
fn visibility(w:vec3f)->f32{
 let q=vista(w);
 let uv=.5+vec2f(.5,-.5)*q.xy;
 let a=vec2f(.00034,.00012);let b=vec2f(-a.y,a.x);let z=q.z-.00017;
 let s=textureSampleCompareLevel(sunZ,sunSampler,uv-a,z)+textureSampleCompareLevel(sunZ,sunSampler,uv+a,z)
      +textureSampleCompareLevel(sunZ,sunSampler,uv-b,z)+textureSampleCompareLevel(sunZ,sunSampler,uv+b,z);
 return mix(.25*s,1.,sw(.93,1.,max(abs(q.x),abs(q.y))));
}
fn build(v:u32,id:u32)->Surface{
 let b=parts[id];let seed=b.mark.x;
 let t=f.clock.x;
 let h=b.dims.y;let base=b.pos.y;
 let lane=b.mark.z;
 let form=i32(b.dims.w);
 var center=b.pos.xyz;
 if(form>=18){
  let distant=length(center.xz-vec2f(0.,76.));
  let grow=sw(72.+.021*distant,81.+.025*distant,t)*(1.-sw(146.,160.,t)*.96);
  let a=corner(v,b.dims.xyz*vec3f(.5,.5*max(.0001,grow),.5));
  let p=center*vec3f(1.,grow,1.)+ry(a.p,lane);
  return Surface(project(p),p,a.uv,ry(a.normal,lane),ry(a.tan,lane),a.wh,vec4f(seed,b.dims.w,b.mark.y,grow));
 }
 let distance=length((center.xz-vec2f(0.,68.))*vec2f(1.33,.65));
 let birth=sw(74.9+distance*.098+seed*3.4,80.+distance*.131+seed*4.,t);
 let death=sw(144.+seed*8.,160.,t);
 let surge=.09*pow(sin(9.*birth),2.)*sin(PI*birth);
 let rise=(birth+surge)*(1.-death*.62);
 var scale=vec3f(1.,max(.0001,rise),1.);
 center.y=base*rise;
 var tilt=b.pos.w;
 let dissolve=death*death;
 if(form>=13){
  let dt=t-100.;
  let j=b.mark.z;
  let loc=vec3f(j*9.7,32.+2.*abs(j)+.64*sin(dt+j)+21.*sw(104.,117.,t),33.+dt*6.56+12.*abs(j));
  let bank=.14*sin(.93*dt+1.43*j);
  center=loc+rz(center,bank);
  tilt=bank;scale=vec3f(sw(87.,91.,t));
 }else if(form==5){
  let delta=sign(lane);
  center.z=fract(seed+t*(.081+.003*b.mark.w)*delta)*169.-40.;
  center.y+=.14*sin(t*2.+lane);
  scale.y=1.;
 }else if(form!=7){
  center.x+=dissolve*(seed-.5)*39.;
  center.z+=dissolve*9.*sin(seed*315.+idF(id));
  center.y+=dissolve*(13.+seed*57.);
  tilt+=dissolve*6.3*sin(seed*871.+idF(id));
  scale*=1.-dissolve*.80;
 }else{scale=vec3f(1.);center=b.pos.xyz;}
 let c=corner(v,scale*b.dims.xyz*.5);
 let p=center+rz(c.p,tilt);
 return Surface(project(p),p,c.uv,rz(c.normal,tilt),rz(c.tan,tilt),c.wh,vec4f(seed,b.dims.w,b.mark.y,b.mark.w));
}
fn idF(k:u32)->f32{return f32(k&15);}
fn streets(i:Surface,lit:f32)->vec4f{
 let v=f.eye.xyz-i.world;let dist=length(v);let view=v/dist;
 let n=bevel(i,min(.041,.003*dist));
 let r=reflect(-view,n);let p=i.world;
 let seed=i.code.x;let form=i32(i.code.y);
 let sun=f.sun.xyz;
 let amber=vec3f(1.,.414,.124);
 let t=f.clock.x;
 let heat=sw(132.,146.,t)*sw(159.,149.,t);
 let surge=sw(80.,82.,t-.09*distance(p,f.heart.xyz));
 let alarm=vec3f(1.,.044,.005);
 let lamp=mix(mix(ice,amber,sw(.23,.52,i.code.z)),alarm,heat*.96);
 let toward=softbox(r,sun,32.)*1.3+softbox(r,sun,220.)*2.;
 var color=vec3f(.008,.012,.021);
 let scale=mix(1.,1.68,seed);
 let wall=abs(i.normal.y)<.6;
 let x=select(p.x,p.z,abs(i.normal.x)>.5);
 let floorIndex=vec2f(x*6.4,p.y*5.15)*scale;
 let cell=floor(floorIndex);
 let pixel=fract(floorIndex);
 let block=hash2(cell+seed*57.);
 let grid=hash2(floor(cell*vec2f(.167,.5))+seed*13.3);
 let strip=hash2(vec2f(seed,floor(cell.x*.2)));
 let cone=max(0.,dot(n,sun));
 let env=air(r);
 let edge=min(i.uv,1.-i.uv)*i.wh;
 let frame=min(edge.x,edge.y);
 let fog=1.-exp(-max(0.,dist-2.)*f.fog.w);
 let sm=max(.005,fwidth(frame));
 let wear=noise(p*.56).y-.5;
 let core=f.heart.xyz-p;
 let beam=dot(normalize(core),n);
 let lumen=(.76+.48*f.clock.y+.73*f.light.y)/(1.+dot(core,core)*.008);
 let local=mix(warm,alarm,heat)*lumen;
 let brass=vec3f(.73,.35,.14);
 let border=1.-sw(.014,.028+sm,frame);
 let frost=sw(.72,.1,seed);
 let paint=mix(vec3f(.035,.052,.083),vec3f(.28,.225,.185),frost);
 let lod=sw(.26,1.25,length(fwidth(floorIndex)));
 let horiz=sw(.091,.20,pixel.x)*(1.-sw(.69,.82,pixel.x));
 let vert=sw(.23,.34,pixel.y)*(1.-sw(.56,.64,pixel.y));
 let window=mix(vert*horiz,.21,lod);
 let ribs=mix(.25+.64*sw(.07,.19,pixel.x),.79,lod);
 let speed=fract(f.clock.x*.21+seed);
 let anim=sw(.83,.999,cos(p.y*1.5+speed*TAU));
 let envSpec=pow(sat(1.-dot(view,n)),3.);
 color+=paint*(.063+cone*lit*1.42*f.sun.w)*(.21+.79*sw(0.,18.,p.y))*(1.+wear*.27);
 color+=(.044+envSpec*.24)*env*(.2+.8*lit)+f.tone.rgb*toward*.63*lit;
 color+=local*(.23*sat(beam)+2.88*softbox(r,normalize(core),46.));
 color+=brass*border*(.067+lit*cone*.71)*(.3+.7*seed);
 let off=color;
 if(wall && form==0){
  let line=fract(floorIndex.y*.125);
  color*=ribs*(.38+.48*strip+.24*grid);
  let panel=sw(.82,.96,grid*.6+.4*strip);
  let enabled=sw(.69,.95,block*.45+grid*.37+strip*.29);
  // Trace a short ray through the glass to an interior wall or ceiling.
  let uvRoom=vec2f(pixel.x-.4,pixel.y-.43);
  let viewXY=vec2f(select(view.x,view.z,abs(i.normal.x)>.5),view.y);
  let slope=-viewXY/max(.18,abs(dot(i.normal,view)));
  let roomSize=vec2f(.32,.188);
  let span=(roomSize-sign(slope)*uvRoom)/(abs(slope)+.0001);
  let backWall=.214+.113*strip;
  let depth=max(0.,min(backWall,min(span.x,span.y)));
  let contact=uvRoom+depth*slope;
  let ceiling=sw(.11,.18,contact.y);
  let blind=sw(.3,.42,fract(contact.y*18.+.82));
  let screen=sw(.106,.051,abs(contact.x+.134))*sw(.062,.021,abs(contact.y-.013));
  let indirect=mix(vec3f(.29,.32,.34),vec3f(.84,.86,.94),sw(.0,backWall,depth));
  let room=mix(indirect*(.86+.28*blind)+ceiling*.37+screen*.43,vec3f(.937),lod);
  color+=lamp*window*enabled*(.32+2.4*grid)*(.3+.7*sw(-.5,6.,p.y))*room;
  let recess=sw(.145,.193,abs(contact.y))+.37*sw(.24,.316,abs(contact.x));
  let walkway=sw(.029,.007,abs(line-.28));
  let mullion=sw(.029,.006,abs(fract(floorIndex.x*.19)-.5));
  let spire=sw(.23,.31,grid)*sw(.51,.46,grid);
  let stencil=sw(.76,.99,cos(p.y*2.7+seed*91.))*sw(.51,.91,strip);
  let nearby=1.-lod;
  color*=1.-nearby*(.37*recess*window+.36*walkway);
  color+=lamp*(.28+.54*grid)*stencil*mullion*(.51+.72*anim);
  color+=nearby*brass*lit*(mullion*.28+walkway*.16);
  color+=spire*lamp*nearby*walkway*(.3+.57*grid)*sw(.61,.87,pixel.x);
  let central=sw(.022+sm,.006,abs(uvRoom.x));
  color*=1.-central*window*.51*(1.-lod);
  color+=env*envSpec*window*.37*(.4+.6*lit);
  let drain=sw(.481,.499,abs(line-.5))*(1.-lod);
  color=mix(color,paint*(.029+.39*lit*cone),drain*.81);
  color+=amber*.52*panel*sw(.85,.92,line);
  color+=f.tone.rgb*border*(.022+.12*seed);
  let neon=sw(.78,.98,strip)*sw(.94,.985,fract(x*1.27+seed));
  color+=ice*neon*anim;
  let wave=sw(.86,.998,cos(p.y*.37+.069*p.z-f.clock.x*3.14159));
  color+=wave*mix(ice,alarm,heat)*(.21+.51*f.light.y)*window*(.33+.7*block);
  let current=abs(fract((x+seed)*.86)-.5);
  let seam=sw(.017+sm,.002,current)*(1.-lod);
  color+=seam*brass*(.11+.7*toward*lit+.23*anim);
  color=mix(off*.56,color,surge);
  color+=ice*surge*(1.-surge)*window*9.;
 }else if(form>=13){
  let jet=mix(ice,vec3f(.22,.66,1.),seed);
  let base=select(vec3f(.18,.23,.28),vec3f(.47,.39,.31),form==15);
  color=chrome(n,view,base,1.35)*(.29+.58*lit);
  color+=brass*(border*.23+lit*cone*.67);
  let face=i.uv*i.wh;
  let seams=abs(fract(face*vec2f(5.1,3.5))-.5);
  let joint=sw(.414,.496,max(seams.x,seams.y));
  let rivet=sw(.047,.016,length(edge-.092));
  let oil=cloud(vec3f(face*vec2f(11.,1.78),seed*3.7));
  color*=1.-(1.-lod)*(.46*joint+.22*oil);
  color+=brass*(rivet*.42+.16*border)*lit;
  let bands=sw(.89,.99,cos((face.x-face.y)*56.))*sw(.036,.002,abs(edge.y-.089));
  color+=amber*bands*.36*(1.-lod);
  if(form==14){color*=.21;}
  if(form==16){color=jet*3.54;}
  if(form==17){color=jet*(.16+sw(0.,.17,i.wh.x+i.wh.y-.27)*.36+.093*sin(42.*t));}
 }else if(form==8){
  let dial=sw(.96,.997,cos(i.uv.y*TAU*6.))*(1.-lod);
  color=chrome(n,view,mix(brass,vec3f(.047,.067,.079),sw(.11,.16,i.code.z)),1.45)*.47;
  color+=brass*(.13+.2*lit)*border+ice*dial*.086;
  color+=lamp*.11*sw(.98,.996,cos(i.uv.x*TAU*3.));
 }else if(form==9){
  let run=pow(sat(cos(i.code.w*PI/24.-PI*t+seed*7.)),13.);
  color=mix(ice,amber,sw(.4,.62,seed))*(.38+.65*f.clock.y+run*4.);
 }else if(form==10){
  let dash=pow(sat(cos(p.y*.9+p.z*.35-PI*t+seed*17.)),5.);
  color=lamp*surge*(.084+.47*seed+dash*(1.32+1.3*f.light.y));
 }else if(form==11){
  color*=.66+.2*grid;
  color+=brass*(.21*border+.86*lit*toward);
  color+=ice*.027*sw(.71,.79,fract(p.y*4.));
 }else if(form==12){
  color=vec3f(1.,.044,.018)*(.25+12.*pow(sat(cos(PI*t+seed*6.)),33.));
 }else if(form==3||form==5){
  color=lamp*(.84+seed*1.86+f.clock.z*.46);
  if(form==5){color=mix(ice,warm,i.code.w*.079)*(.46+1.78*square(square(sat(i.uv.y)))+f.light.x*.72);}
 }else if(form==2){
  color*=.23+.68*strip;
  color+=warm*sw(.974,.99,fract(floorIndex.y*.077+seed*19.))*.63;
 }else if(form==7){
  // Black glass of the central channel. The solar reflection elongates toward the camera.
  let xy=p.xz;
  let uv=fract(xy*.25);
  let crack=min(.5-abs(uv.x-.5),.5-abs(uv.y-.5));
  let n2=noise(vec3f(xy*vec2f(2.,10.),f.clock.x*.33)).x;
  let w=reflect(-view,normalize(vec3f(.045*(n2-.5),1.,.034*(n2-.5))));
  let reflected=air(w);
  color=reflected*(.1+.25*n2)+ice*.017;
  color+=amber*(.004+.092*pow(sat(dot(w,sun)),25.))*sw(.027,.005,crack);
  color+=amber*sw(.041,.008,abs(abs(p.x)-3.13))*1.9;
 }else{
  color*=.52+.48*grid;
  if(!wall){color+=paint*.24*grid+color*border;}
 }
 let plume=sw(16.,-3.,p.y);
 let cutOff=sw(146.4,147.2,t-length(p-f.heart.xyz)*.048-seed*.43);
 color*=1.-cutOff*(.978-.17*f.clock.y);
 let veil=sat(fog+plume*fog*.46);
 let light=air(-view)*(.33+.49*pow(sat(dot(-view,sun)),5.));
 color=mix(color,light*(.42+.58*lit),veil);
 color+=ice*.016*plume*plume;
 return vec4f(clamp(color,vec3f(0.),vec3f(28.)),1.);
}
@group(1) @binding(10) var mirror:texture_2d<f32>;
@fragment fn district(i:Surface)->@location(0) vec4f{
 let delta=i.world-f.eye.xyz;
 let d=length(delta);
 let v=delta/d;
 let n=i.normal;
 let t=f.clock.x;
 let a=i.code.x;
 let w=i.uv*i.wh*vec2f(3.89,3.26);
 let lod=sw(.51,1.62,length(fwidth(w)));
 let lit=sat(dot(n,f.sun.xyz));
 let side=.5+.5*sat(dot(n,vec3f(.33,.16,-.63)));
 var c=vec3f(.028,.059,.083)*(.23+.43*side+.33*noise(i.world*.15).r);
 c+=f.tone.rgb*f.sun.w*(.17*lit+.29*pow(sat(dot(f.sun.xyz,reflect(v,n))),18.));
 let frame=fract(w);
 let cell=hash2(floor(w*vec2f(.17,.28))+a*46.);
 let panel=hash2(vec2f(floor(w.x*.25),a*344.));
 let edge=min(i.uv,1.-i.uv)*i.wh;
 let gild=sw(.105,.018,min(edge.x,edge.y));
 let light=mix(sw(.58,.83,hash2(floor(w)+a))*sw(.38,.13,abs(frame.y-.5))*sw(.46,.24,abs(frame.x-.5)),.102,lod);
 c*=.32+.32*panel+.31*cell+.22*sw(.12,.27,frame.x)*(1.-lod);
 let gold=vec3f(1.,.347,.057);
 let sideLamp=light*sw(.28,.84,cell)*(.29+panel)*sat(1.-abs(n.y));
 var lamps=mix(gold,ice,sw(.42,.85,i.code.z))*(sideLamp+.015*gild);
 lamps+=gold*gild*(.042+.104*panel);
 if(i.code.y==20.){
  let u=a+(.5-i.uv.x)/144.;
  lamps=gold*(1.41+2.46*pow(sat(cos(u*TAU*9.+t*3.)),18.));
 }
 if(i.code.y==19.||i.code.y==21.){c*=.43;lamps=gold*.094*gild;}
 c+=lamps*sw(150.,146.,t)*i.code.w;
 let mist=1.-exp(-d*(.0039+.19*f.fog.w));
 let haze=air(v)*(.54+.29*sat(n.y))+.032*f.fog.rgb;
 return vec4f(mix(c,haze,mist),1.);
}
@fragment fn reflected(i:Surface)->@location(0) vec4f{
 return streets(i,.57);
}
// Depth-limited aerial perspective. Integrate sun visibility along the
// eye ray rather than adding a constant haze to both sides of the canyon.
fn aerial(p:vec3f,pixel:vec2f)->vec3f{
 let v=p-f.eye.xyz;
 let d=min(84.,length(v));
 let r=normalize(v);
 let lit=sat(dot(r,f.sun.xyz));
 if(d<2.||f.sun.w<.04||lit<.17){return vec3f(0.);}
 let eye=vista(f.eye.xyz);
 let delta=(vista(f.eye.xyz+r*d)-eye)/8.;
 var samplePt=eye+delta*hash2(pixel);
 var light=0.;
 for(var j=0;j<8;j++){
  let q=samplePt.xy*vec2f(.5,-.5)+.5;
  let visible=textureSampleCompareLevel(sunZ,sunSampler,q,samplePt.z-.00014);
  light+=visible;
  samplePt+=delta;
 }
 let phase=.026+.053/(1.06-.99*lit);
 let mist=1.-exp(-d*.026);
 return f.sun.w*f.tone.rgb*phase*mist*light*.099;
}
@fragment fn facade(i:Surface)->@location(0) vec4f{
 let sunlit=visibility(i.world+i.normal*.04);var color=streets(i,sunlit).rgb;
 let v=normalize(f.eye.xyz-i.world);
 let spec=micro(bevel(i,.024),v,f.sun.xyz,vec3f(.071,.064,.059),.244+i.code.x*.21);
 color+=sunlit*spec*f.sun.w*f.tone.rgb*.53;
 color+=aerial(i.world,i.p.xy);
 if(i.code.y==7.){
  let p=i.world.xz;
  let dx=noise(vec3f(p*vec2f(8.,46.),f.clock.x*.58)).xy-.5;
  let uv=clamp(i.p.xy/f.view.xy+dx*vec2f(.003,.016),vec2f(0.),vec2f(1.));
  let glow=textureSampleLevel(mirror,linearS,uv,0.).rgb;
  let r=abs(p.x);
  let rail=abs(r-3.305);
  let stripe=sw(.05,.013,rail);
  let lights=sw(.82,.93,fract(p.y*1.38+r*.057));
  let rivet=length(vec2f(abs(fract(p.y*3.28)-.5)*.28,rail-.107));
  let stud=sw(.025,.0,rivet);
  let gold=vec3f(.97,.40,.089);
  color=mix(color,glow*.73,.69)*(1.-.30*sw(3.04,3.2,r))+.18*color;
  let film=cloud(vec3f(p*.69,f.clock.x*.064));
  let wet=sw(-.127,.141,film);
  let glaze=textureSampleLevel(mirror,linearS,uv+dx*.010,0.).rgb;
  color=mix(color,glaze*vec3f(.46,.61,.72),wet*.31);
  let panes=fract(p*vec2f(.84,.57))-.5;
  let slab=sw(.467,.503,max(abs(panes.x),abs(panes.y)));
  let grit=noise(vec3f(p*vec2f(19.,76.),9.)).x;
  let wear=sw(.79,.99,grit);
  let surface=sw(32.,8.,distance(f.eye.xyz,i.world));
  color*=1.-(.117*grit+.42*slab)*surface*(1.-.79*wet);
  let lampLine=exp(-17.*abs(abs(p.x)-2.13));
  let rush=pow(sat(cos(p.y*.57+sign(p.x)*f.clock.x*PI*3.)),11.);
  color+=mix(ice,gold,sat(.5+p.x))*lampLine*(.146+.78*rush);
  color+=gold*surface*wear*.16;
  color+=gold*.28*stud;
  color+=gold*stripe*(.13+lights*2.1)+ice*sw(.059,.028,abs(r-2.81))*(.06+.46*sw(.87,.97,fract(p.y*.45)));
  let horizon=sw(58.,135.,length(i.world-f.eye.xyz));
  color=mix(color,air(normalize(i.world-f.eye.xyz))*.73,horizon);
  let dash=sw(.94,.965,fract(p.y*.5))*sw(.18,.027,abs(r-.6));
  color+=gold*dash*.48;
  let impulse=distance(p,vec2f(0.,99.))-max(0.,f.clock.x-79.)*9.6;
  let circuit=sw(.028,.004,min(abs(fract(p.x*.47)-.5),abs(fract(p.y*.48)-.5)));
  let road=abs(fract(p/13.+vec2f(.5,.27))-.5);
  let turn=sw(.038,.002,min(road.x,road.y));
  color+=mix(ice,gold,sw(.4,.74,hash2(floor(p/13.))))*turn*(.093+.18*lights)*sw(6.,49.,r);
  color+=ice*(.086+2.8*circuit)*exp(-.17*abs(impulse))*sw(93.,89.,f.clock.x);
 }
 return vec4f(color,1.);
}
