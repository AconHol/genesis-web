struct Part{pos:vec4f, dims:vec4f, mark:vec4f}
@group(1) @binding(6) var<storage,read> parts:array<Part>;
struct Surface{
 @invariant @builtin(position) p:vec4f,
 @location(0) @interpolate(perspective,centroid) world:vec3f,
 @location(1) @interpolate(perspective,centroid) uv:vec2f,
 @location(2) normal:vec3f,
 @location(3) tangent:vec3f,
 @location(4) wh:vec2f,
 @location(5) @interpolate(flat) code:vec4f
}
struct BoxVertex{p:vec3f,normal:vec3f,tan:vec3f,uv:vec2f,wh:vec2f}
fn corner(v:u32,h:vec3f)->BoxVertex{
 let face=v/4;let axis=face/2;
 let norm=array<vec3f,3>(vec3f(1,0,0),vec3f(0,1,0),vec3f(0,0,1));
 let n=norm[axis]*select(1.,-1.,(face&1)!=0);
 let x=norm[(axis+1)%3];let y=cross(n,x);
 let uv=vec2f(f32(v&1),f32((v>>1)&1));
 return BoxVertex((n+x*(2.*uv.x-1.)+y*(2.*uv.y-1.))*h,n,x,uv,vec2f(dot(h,x),dot(h,abs(y)))*2.);
}
fn fres(n:vec3f,v:vec3f)->f32{return pow(1.-sat(dot(n,v)),4.);}
fn bevel(i:Surface,k:f32)->vec3f{
 let border=(.5-abs(i.uv-.5))*i.wh;
 let b=sign(i.uv-.5)*max(vec2f(0.),1.-border/k);
 return normalize(i.normal+b.x*i.tangent+b.y*cross(i.normal,i.tangent));
}
fn softbox(r:vec3f,l:vec3f,a:f32)->f32{return pow(max(.00001,dot(r,l)),a);}
// Trowbridge-Reitz distribution, Schlick Fresnel, height-correlated masking.
fn micro(n:vec3f,v:vec3f,l:vec3f,f0:vec3f,rough:f32)->vec3f{
 let h=normalize(v+l);
 let a=square(square(rough));
 let o=sat(dot(n,v));let i=sat(dot(n,l));let z=sat(dot(n,h));
 let D=a/(PI*square(1.-z*z*(1.-a)));
 let G=.5/(o*sqrt(i*i*(1.-a)+a)+i*sqrt(o*o*(1.-a)+a)+.0001);
 let F=f0+(1.-f0)*pow(1.-sat(dot(v,h)),5.);
 return min(vec3f(12.),F*D*G*i);
}
fn chrome(n:vec3f,v:vec3f,albedo:vec3f,rough:f32)->vec3f{
 let r=reflect(-v,n);
 let hemi=.5+.5*r.y;
 let rim=fres(n,v);
 let l=normalize(vec3f(-.66,.74,-.34));
 let l2=normalize(vec3f(.92,.22,.35));
 let l3=normalize(vec3f(.26,-.4,-.87));
 let reflection=vec3f(.012,.021,.035)+vec3f(.23,.35,.54)*hemi*hemi*hemi+
  vec3f(.62,.85,1.)*sw(.94,.997,r.y)*1.4+
  warm*(.12+.8*sw(.955,.997,1.-abs(r.y+.096)))*sw(.3,-.4,r.x)+
  vec3f(.82,.94,1.)*softbox(r,l,110.*rough)*4.1+
  vec3f(1.,.73,.42)*softbox(r,l2,41.*rough)*4.+
  ice*.83*softbox(r,l3,28.*rough);
 let nl=.08+.41*sat(dot(l,n))+.31*sat(dot(l2,n));
 return albedo*nl*.33+reflection*mix(albedo,vec3f(.9),rim*.65);
}
@vertex fn engine(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{
 let box=parts[id];let k=box.pos.w;
 let t=f.clock.x;
 let rings=k>=3.;
 let u=sw(50.,56.,t);
 let seed=box.mark.x;
 let delay=seed*.37;
 let born=sw(delay,delay+.59,u);
 let spin=f.act.y;let heart=f.heart;
 let open=f.motion.w;
 let angle=box.pos.x+spin*box.mark.y;
 var pitch=box.pos.y;
 var dist=box.pos.z;
 var twist=0.;
 var rot=.0;
 if(!rings){
  pitch+=.067*open*sin(7.*angle+k*2.);
  dist+=open*(.16+.32*seed)+.016*f.clock.y;
  rot=.13*sin(.62*t+k)+k*.35;
  twist=.25*sin(.3*t+k);
 }else{
  twist=box.mark.z+spin*box.mark.w;
  rot=.48*cos(.17*t+k)+.46*k;
  dist+=.059*f.clock.y+f.light.y*.092*sin(k*2.);
 }
 let explode=sw(146.,160.,t);
 dist+=explode*explode*(seed*15.+3.);
 twist+=explode*(.5+3.*seed);
 let c=corner(v,box.dims.xyz*max(.00001,born)*.5);
 let lat=pitch+explode*seed;
 let x=rz(rx(vec3f(-sin(angle),0.,cos(angle)),twist),rot);
 let y=rz(rx(vec3f(-sin(lat)*cos(angle),cos(lat),-sin(lat)*sin(angle)),twist),rot);
 let z=rz(rx(vec3f(cos(lat)*cos(angle),sin(lat),cos(lat)*sin(angle)),twist),rot);
 let m=mat3x3f(x,y,z);
 var local=z*dist*born+m*c.p;
 if(!rings){local+=vec3f(0.,sin(k*2.+seed*93.+t),0.)*open*.021;}
 let p=heart.xyz+local*heart.w;
 return Surface(project(p),p,c.uv,m*c.normal,m*c.tan,c.wh,vec4f(seed,box.dims.w,k,box.mark.z));
}
@fragment fn metal(i:Surface)->@location(0) vec4f{
 let n=bevel(i,.004);
 let v=normalize(f.eye.xyz-i.world);
 let seed=i.code.x;let style=i32(i.code.y);
 let rim=min(i.uv,1.-i.uv)*i.wh;
 let edge=min(rim.x,rim.y);
 let fw=max(.0002,fwidth(edge));
 let uv=i.uv*i.wh;
 let stripes=.8+.2*cos(uv.y*1620.)*sw(.005,.001,fwidth(uv.y));
 let line=1.-sw(.0007,.0016+fw,abs(edge-.009));
 let groove=1.-sw(.0008,.0017+fw,abs(edge-.016));
 let gold=vec3f(1.,.55,.184);
 let dark=vec3f(.057,.085,.114);
 let pale=vec3f(.53,.59,.62);
 let paints=array<vec3f,6>(dark,gold,pale,vec3f(.028,.034,.046),gold,vec3f(.068,.165,.197));
 var base=paints[style]*(.6+.6*seed);
 let lathe=sin(uv.y*1900.+sin(uv.x*18.+seed*21.))*cos(uv.y*437.);
 let scratches=(noise(vec3f(uv*vec2f(23.,349.),seed*8.)).g-.5);
 let grain=lathe*.088*sw(.005,.0009,fwidth(uv.y))+.29*scratches;
 base*=.92+grain;
 if(style==0||style==2||style==3){base=mix(base,gold,line*.58);base*=1.-.68*groove;}
 let dist=length(i.world-f.heart.xyz)/f.heart.w;
 let r=normalize(i.world-f.heart.xyz);
 let outward=dot(n,r);
 let gloss=clamp(.286+.126*seed+.24*grain,.18,.61);
 let brushing=normalize(n+i.tangent*(grain*.086));
 var col=chrome(brushing,v,base,1.+grain*.54)*(.37+.53*abs(outward));
 col+=micro(brushing,v,normalize(vec3f(-.67,.84,-.22)),base,gloss)*vec3f(.64,.74,.92);
 col+=micro(brushing,v,normalize(vec3f(.83,.316,.71)),base,gloss+.067)*gold;
 // Thin oil film and engraved recesses in the armour.
 let panel=(i.uv-.5)*i.wh;
 let bevelEdge=length(rim-.018);
 let socket=sw(.008+fw,.004,bevelEdge);
 let screw=sw(.005+fw,.002,bevelEdge)*sw(.001,.003,abs(rim.x-rim.y));
 let flank=sw(.013,.018,edge)*sw(.021,.006,fw);
 let port=sw(.021,.014,abs(panel.y))*sw(.068,.051,abs(panel.x));
 let vent=sw(.37,.19,abs(fract(panel.x*86.)-.5));
 let channel=sw(.0018+fw,.0004,abs(abs(panel.y)-.038-max(0.,abs(panel.x)-.036)*.61));
 let marks=flank*mix(.34*channel,vent*port,sw(.35,.48,seed));
 let shine=pow(1.-sat(dot(n,v)),3.);
 let oxide=.5+.5*cos(15.*scratches+shine*13.+vec3f(0.,2.,4.2));
 col*=1.-.83*marks-.74*socket*flank;
 col+=flank*(screw*gold*.41+channel*ice*.062);
 col+=oxide*shine*sw(.094,.2,seed)*.086;
 col*=.61+.39*sw(.76,1.26,dist);
 let amber=vec3f(1.,.311,.049);
 let power=.79+.27*f.clock.y+.21*f.clock.z;
 let angle=atan2(r.z,r.x);
 let heat=.63+.37*sin(5.*angle+f.act.y*6.+r.y*4.);
 col+=amber*pow(sat(-outward),2.)*.94*heat;
 if(style==4 || style==5){
  col+=select(amber,ice,style==5)*power*(.85+2.1*heat);
 }else{
  col+=vec3f(.97,.57,.16)*(.4+.6*heat)*line*select(.03,.48,seed>.79);
 }
 if(i.code.z>=3.){
  let strike=exp(-4.*abs(i.code.z-3.-6.*f.light.z));
  col+=strike*f.light.x*(.19+2.7*line+.34*fres(n,v))*vec3f(.18,.85,1.);
 }
 if(i.code.z<1.){
  col+=amber*power*(.51+1.08*heat)*(1.+.46*stripes);
 }
 let melt=sw(132.,148.,f.clock.x);
 col=mix(col,col*vec3f(1.45,.36,.06)+amber*melt*.24,melt);
 col*=1.-sw(146.,150.,f.clock.x)*.93;
 if(f.act.w>.0){
  let fog=1.-exp(-length(i.world-f.eye.xyz)*f.fog.a*.6);
  col=mix(col,air(-v),fog);
 }
 return vec4f(clamp(col,vec3f(0.),vec3f(34.)),1.);
}
// A shared 36-index strip topology forms six tapered trunk facets or two
// folded halves of a leaf. The same geometry is viewed in the lake.
@vertex fn sprout(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{return wood(v,id);}
@vertex fn shadeTree(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->@builtin(position) vec4f{return vista(wood(v,id).world);}
// Bending wave shared by the tree, attached flowers and reflections.
fn bent(p:vec3f)->vec3f{
 let y=p.y;
 let t=f.clock.x;
 var w=p;
 let curl=sw(166.2,167.31,t)*sw(170.9,167.47,t)*sw(.02,.79,y);
 let phase=y*4.1-(t-167.5)*2.5;
 w.x+=.016*y*y*breeze(w)+.103*curl*sin(phase);
 w.z+=.008*y*y*cos(t*.87+w.x)+.064*curl*cos(phase);
 return w;
}
fn wood(v:u32,id:u32)->Surface{
 let fine=v>=24u;
 let b=parts[select(id,id*2u,fine)];let t=f.clock.x;
 let k=b.dims.w;let kind=b.mark.y;let sd=b.mark.x;
 let age=select(sw(165.87,173.22,t)*11.-k-kind*.81-select(0.,sd*.41,kind>.5),(t-166.86)*1.43,kind>2.5);
 let size=sw(0.,select(select(.3333,.1666,k<3.),.96,kind>.5),age);
 var p=b.pos.xyz;let delta=b.dims.xyz-p;
 let axis=normalize(delta);
 let x=normalize(cross(axis,vec3f(.09,.14,1.)));
 let z=cross(x,axis);
 let row=f32(v/2u);let side=f32(v&1u);
 var u=(row-select(0.,1.,row>3.))/6.;var h=side;
 let a=u*TAU;
 var n=x*cos(a)+z*sin(a);
 let rad=b.pos.w*sqrt(size)*select(.19+.81*sw(166.64,169.63,t),1.,kind>.5);
 var local=delta*mix(-.06,1.02,h)*size+n*rad*(1.-h*b.mark.w)*(1.-h*.76*sw(.46,.08,age))+axis*rad*mix(-.39,.26,h);
 let wind=breeze(p);
 if(fine){
  let slope=parts[id*2u+1u];
  let st=v-24u;
  u=f32(st%25u)/24.;
  h=f32(st/25u)/12.;
  let progress=h*size;
  let s=progress;
  let len=length(delta);
  let lead=slope.pos.xyz;
  let end=slope.dims.xyz;
  let arc=delta*s*s*(3.-2.*s)+len*s*(s-1.)*(lead*(s-1.)+end*s);
  let dir=normalize(mix(lead,end,s)*.72+axis*.28);
  let right=normalize(cross(dir,vec3f(.047,.061,1.)));
  let fw=cross(right,dir);
  let twist=TAU*u;
  let ph=(p.y+arc.y)*5.71+.6*(p.x+arc.x);
  let flute=sin(twist*7.+ph)+.49*sin(twist*11.-ph);
  let ribs=.064*flute+.13*cos(3.*twist-ph*.57);
  let wide=mix(slope.pos.w,slope.dims.w,s)/b.pos.w;
  let tip=1.-pow(h,3.)*.984*sw(.35,.094,age);
  let rr=rad*wide*tip*(1.+ribs);
  let radial=cos(twist)*right+sin(twist)*fw;
  let lat=-sin(twist)*right+cos(twist)*fw;
  local=arc+radial*rr+dir*rad*mix(-.22,.16,h);
  n=normalize(radial-.25*lat*cos(twist*7.+ph));
  if(b.mark.w>.32){
   let at=p+arc;
   let r=sw(.146,.73,length(at.xz));
   let floorY=earth(at.xz)+.34*rr;
   local.y+=r*(floorY-at.y);
   local.y+=.026*sin(PI*h)*r;
  }
  if(kind>2.5){
   let sign=select(-1.,1.,b.mark.z>.5);
   let s=u;
   let grow=sw(166.98,168.27,t);
   let wither=sw(170.04,168.52,t);
   let angle=.11+grow*1.295+.061*wind+.139*sin(5.*grow);
   let length=.57*size*wither;
   u=h*2.-1.;h=s;
   let y=sin(s*PI);
   let width=.31*pow(sat(y),.88)*sw(0.,.32,s);
   let lateral=width*u;
   let roll=(1.-grow)*2.42;
   let arch=s*s*(1.-grow);
   let blade=vec3f(s-.57*arch*arch,.19*y-.078*s*s+.089*y*abs(u)+lateral*.31+.42*arch+abs(lateral)*sin(roll),-lateral*(.23+.77*grow));
   local=length*rz(blade,1.44-angle);
   local.x*=sign;
   local.y+=.028*sin(3.1*t+sign)*s*size*wither;
   n=normalize(vec3f(sign*(.81*s-.43),.52,-.86-.56*u));
  }
 }else if(kind>.5){
  if(kind==2.){
   p.y=earth(p.xz)-.009;
  }
  let wing=select(-1.,1.,row>3.);
  h=(row-select(0.,4.,row>3.))/3.;
  u=side*wing;
  let twist=b.mark.z+.41*wind;
  let wide=x*cos(twist)+z*sin(twist);
  let spine=cross(wide,axis);
  let shape=select(sin(PI*h),1.-h,kind>1.5);
  n=normalize(spine-.47*wing*wide+.57*axis*(.5-h));
  let opening=sw(.08,1.43,age);
  let split=mix(.06,1.,opening);
  let fold=(1.-opening)*1.41;
  local=delta*h*size+rad*(wide*u*shape*split+spine*((.47+fold)*side*shape+(.8*wind-.62)*h*h));
  if(kind==1.){
   local+=vec3f(.0,1.,.26)*h*h*length(delta)*fold*size*.48;
   local-=delta*size*h*h*.44*fold;
   n=normalize(n+wide*wing*fold);
  }else{
   let flow=swell(p.xz);
   let push=normalize(p.xz+vec2f(.001))*flow;
   local+=vec3f(.022*wind+.063*push.x,-.027*flow,.058*push.y)*h*h*size;
  }
 }
 var w=bent(p+local);
 if(size<.001){w=vec3f(0.,42.,0.);}
 let localAge=age-h*select(.319,.162,k<3.);
 return Surface(project(w),w,vec2f(u,h),n,x,vec2f(rad,localAge),vec4f(sd,kind,age,b.mark.z));
}
@fragment fn sap(i:Surface)->@location(0) vec4f{
 let p=i.world;let eye=normalize(f.eye.xyz-p);
 let l=f.sun.xyz;
 let sd=i.code.x;let age=select(i.code.z,i.wh.y,i.code.y==0.);let t=f.clock.x;
 let n=normalize(i.normal);let rim=1.-abs(dot(n,eye));
 let glow=sw(.72,.009,age);let vis=visibility(p+l*.004);
 let emergence=sw(166.,172.,t);
 let fire=vec3f(1.,.37,.045);let gold=vec3f(1.,.64,.176);
 let uv=i.uv;
 var c=vec3f(0.);
 if(p.y<-.161){discard;}
 if(i.code.y<.5){
  let coords=p*vec3f(71.,7.,71.);
  let knot=noise(coords+noise(coords*.19).yzw*1.71);
  let r=normalize(n+(knot.yzw-.5)*.55);
  let grain=square(knot.x);
  let bark=mix(vec3f(.008,.006,.011),vec3f(.181,.086,.027),grain);
  let warp=uv.x*TAU+1.82*p.y+.12*cloud(p*6.);
  let groove=sw(.52,.998,cos(warp*13.+knot.g*2.));
  let fiber=sw(.22,.93,knot.z+.081*fluteTint(p));
  let raised=normalize(r+.21*i.tangent*sin(13.*warp+knot.b));
  let moss=sw(.09,.34,cloud(p*7.)+.24*n.y-.11*p.y);
  c=mix(bark,vec3f(.033,.14,.067),moss)*(.39+sat(dot(raised,l))*.76+fiber*.29)*(1.-.64*groove);
  c+=vec3f(.084,.045,.018)*(1.-groove)*(.14+.47*pow(sat(dot(raised,eye)),3.));
  c+=ice*.02*sat(n.y);
  c+=gold*(.36+.64*grain)*pow(rim,3.)*sat(.28+dot(r,l))*.84;
  let veins=sw(.83,.985,sin(uv.x*TAU*3.+p.y*5.+knot.b));
  c+=vec3f(.017,1.,.68)*(.12+veins)*exp(-5.*abs(p.y-(t-166.13)*.65))*sw(169.,167.,t);
  c+=fire*veins*(glow*1.23+.15*pow(sat(cos(5.*p.y-t*3.14)),6.));
  let goldLine=sw(.89,.99,cos(5.*warp+.76*knot.y+3.*sin(4.*p.y+sd*.19)));
  let sapPulse=sw(167.3,169.4,t)*sw(3.1,.4,p.y)*(.34+.26*sin(7.*p.y-t*3.2)+.29*f.light.x);
  c+=gold*goldLine*sapPulse*sw(.014,.047,i.wh.x);
  c*=sw(-.16,.27,p.y)*.64+.36;
 }else{
  let light=abs(dot(n,l));let v=abs(uv.x);
  let seam=sw(.067,.0,v)+.54*sw(.82,1.,v);
  let sun=sat((p.y+.91-.62*p.x)*.28);
  let hues=cloud(p*1.81)+.267*sd;
  let flush=sw(.76,1.95,age);
  let spring=mix(vec3f(.015,.117,.045),vec3f(.206,.326,.049),sw(-.13,.31,hues));
  let tint=mix(spring,vec3f(.882,.287,.015),sw(.114,.428,hues+.049*p.y)*(.68+.32*flush));
  let glint=pow(sat(abs(dot(n,normalize(l+eye)))),39.);
  let vein=pow(sat(cos(uv.y*46.-v*5.3)),15.);
  let thin=sw(.49,.98,dot(-l,eye));
  let filtered=mix(vec3f(.21,.56,.143),gold,sw(.01,.32,hues));
  let through=filtered*thin*(.32+.74*light)*(.36+.65*sun);
  c=tint*(.11+.58*light+seam*.19+.12*vein)*(.24+.78*sun);
  c+=through*.23;
  c+=gold*(glint*.62+.12*pow(1.-light,5.)+.21*seam)*sun;
  c+=ice*rim*.047*(1.-sd);
  if(i.code.y>1.5){c*=.19;c+=vec3f(.014,.069,.054)*uv.y;}
  c+=gold*pow(sd,32.)*(.23+.88*square(sin(t*1.66+i.code.w)));
 }
 if(i.code.y>2.5){
  let lateral=abs(uv.x);
  let ribs=uv.y*52.-lateral*3.62-lateral*lateral*1.6;
  let vein=sw(.026,.0,lateral);
  let side=sw(.91,.998,cos(ribs))*(1.-lateral);
  let lace=sw(.78,.96,cos(lateral*55.+sin(ribs)*1.53));
  let dye=noise(p*32.).r;
  c=mix(vec3f(.013,.086,.059),vec3f(.092,.47,.058),.31+.46*dye+.23*uv.x);
  c+=gold*(.41*side+vein*.84+.027*lace+.41*sw(.89,1.,lateral));
  c+=vec3f(.54,.84,.11)*pow(rim,3.)*.26;
 }
 let lit=mix(vec3f(.17,.262,.352),vec3f(1.22,1.11,.87),vis);
 c*=lit*(.54+.54*emergence);
 let back=pow(sat(dot(-eye,l)),9.);
 if(i.code.y==1.){
  let occ=visibility(p+l*.112);
  let translucency=mix(vec3f(.22,.61,.071),gold,sw(.32,.91,sd));
  let air=sw(.15,.87,abs(n.y));
  let shade=sw(1.17,2.66,p.y+.13*sd);
  c*=.51+.14*air+.33*shade;
  c+=translucency*back*(.008+.11*occ)*(.29+.71*vis);
 }
 c+=fire*.17*pow(sd,21.)*pow(sat(sin(i.code.w+t*3.)),4.);
 let tint=mix(fire,gold,sd);
 if(i.code.y<.5){
  let tips=sw(.42,.01,age);
  let rough=noise(p*vec3f(131.,31.,147.)).g;
  let bud=sw(.6,.0,age);
  let amber=sw(166.33,167.71,t)*sw(172.3,169.2,t);
  let wave=pow(sat(cos(p.y*6.9+length(p.xz)*4.2-TAU*(t-166.))),4.);
  c+=mix(vec3f(.13,.92,.57),gold,uv.y)*(.76*bud+.21*wave)*amber*(.37+.71*rim);
  c+=gold*glow*(.083+.184*rough)*(.6+rim);
  c+=vec3f(1.,.711,.32)*tips*.21*(.88+.37*f.light.y);
 }else{
  c+=tint*glow*(.21+.47*sd)*(1.+.48*f.light.y);
  if(i.code.y==2.){
   c+=vec3f(.34,.62,.14)*swell(p.xz)*uv.y*uv.y*(.34+.48*sd);
  }
 }
 return vec4f(c*.89+lakeMist(c,p)*.11,1.);
}

// Twenty open-faced triangular plates, each with a return lip and a
// separate inner wall. The same parts assemble into six smaller sentinels.
fn bearing(a:f32)->vec2f{return vec2f(cos(a),sin(a));}
fn chassis(p:vec3f,a:f32,t:f32,b:f32)->vec3f{
 return rz(ry(rx(p,a),t),b);
}
fn satellite(light:f32,s:f32)->vec3f{
 let rad=1.945+.20*sin(s*1.53+light*3.)+.036*sin(PI*s);
 return rz(rx(vec3f(rad*bearing(light+.37*s),.33*sin(light*3.+s)),.39+.18*sin(s)),-.25);
}
// Each pair of combs unfolds from the spindle. The long axis follows
// the precession of the carrier, not its independent rolling motion.
@vertex fn relay(@builtin(vertex_index) v:u32,@builtin(instance_index) j:u32)->Surface{
 let t=f.clock.x;
 let s=t-161.;
 let a=f32(j/48u)*TAU/6.;
 let k=j%4u;
 let signum=select(1.,-1.,j%48u>=24u);
 let z=f32(j/4u%6u);
 let path=satellite(a,s);
 let dt=sw(165.,166.57,t);
 let open=sw(152.+z*.39,157.+z*.41,t)*(1.-dt);
 let axis=normalize(rz(normalize(path),1.25+.27*sin(.97*s+a*3.)));
 let y=normalize(cross(axis,vec3f(0.,0.,-1.)));
 let r=mat3x3f(axis,y,cross(axis,y));
 let angle=signum*(.47*sin(s*1.6+a+z*.42)+.74*dt);
 let x0=.153+(.047+.081*z)*open;
 let r0=.121*(1.-z*.131)*open;
 var dims=vec3f(.078,r0*1.68,.027);
 var p=vec3f(0.);
 if(k==1u){dims=vec3f(.084,.018,.034);p.y=.054-.009*z;}
 if(k==2u){dims=vec3f(.027,r0*.84,.041);p.y=-r0*.21;}
 if(k==3u){dims=vec3f(.008,r0*2.,.033);p.x=.035;}
 let b=corner(v,dims*.5);
 let tilt=.172*signum*z;
 let q=path*(1.+.86*dt)+r*(rz(rx(p+b.p,angle),tilt)*open+vec3f(signum*x0,.007*z*z*open,0.)*(1.-dt));
 return Surface(heartClip(q,t),q,b.uv,r*rz(rx(b.normal,angle),tilt),r*rz(rx(b.tan,angle),tilt),b.wh,vec4f(z,9.,f32(k),a));
}
@vertex fn prism(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{
 let t=f.clock.x;
 let tail=t>151.;
 let unitId=f32(id/20u);
 let j=id%20u;
 let phase=rand(id*39u+5u);
 let side=select(1.,-1.,j>=10u);
 let angle=TAU*.2*(f32(j%5u)+select(0.,.5,j>=10u));
 let a=vec3f(.894427*bearing(angle),.447214*side);
 let b=rz(a,TAU*.2);
 let c=select(vec3f(.894427*bearing(angle+TAU*.1),-.447214*side),vec3f(0.,0.,side),j%10u<5u);
 let tri=array<vec3f,3>(a,b,c);
 let e=(v/6u)%3u;
 let mode=v/18u;
 let cornerId=array<u32,6>(0,1,2,2,1,3)[v%6u];
 let uv=vec2f(f32(cornerId&1u),f32(cornerId>>1u));
 let wall=mode==1u||mode==2u;
 let u=tri[e];
 let v1=tri[(e+1u)%3u];
 let cen=(a+b+c)/3.;
 let axis=normalize(cen);
 let mid=normalize((u+v1)*.5-cen);
 let along=normalize(v1-u);
 let born=sw(.4+phase,4.1+phase,t);
 let split=sw(4.6+phase*1.1,9.86,t)*sw(27.,14.,t);
 let depart=sw(165.,166.57,t);
 let gate=select(.213+born*.297,.245+.055*cos(t*3.+phase),tail);
 let span=select(mix(1.,gate,uv.y),select(1.,gate,mode==1u),wall);
 let thick=select(select(1.,-1.,mode==3u),2.*uv.y-1.,wall);
 let q=mix(u,v1,uv.x)-cen;
 let shrink=select(.971-.21*born-.23*split,.904,tail);
 let local=(q*span+axis*thick*.045)*shrink;
 let hinge=split*(2.5+phase*2.)+.117*born*sin(phase*TAU+t*.75);
 let spin=select(hinge,.067*sin(phase*TAU+2.*t)+depart*3.,tail);
 let bx=normalize(b-a);
 let turn=mat3x3f(bx,cross(axis,bx),axis);
 let m=turn*rx(transpose(turn)*local,spin);
 let lift=select(.795+.12*born+split*(1.41+1.94*phase),.86+depart*(.2+phase),tail);
 var p=axis*(lift+.31*breath(t))+m;
 let s=t-161.;
 let light=unitId*TAU/6.;
 let pitch=select(.32+.23*t,.62*s+light,tail);
 let yaw=select(.28*t+.49+.59*split,s*.97+2.*light,tail);
 let bank=select(.13*t,light-s*.51,tail);
 p=chassis(p,pitch,yaw,bank);
 var n=select(axis*thick,select(mid,-mid,mode==1u),wall);
 n=chassis(turn*rx(transpose(turn)*n,spin),pitch,yaw,bank);
 let tan=chassis(turn*rx(transpose(turn)*along,spin),pitch,yaw,bank);
 let path=satellite(light,s);
 if(tail){
  let radius=.219+.016*cos(light*3.+s);
  let ext=1.+.72*sw(-.53,.82,cos(light*3.));
  let shape=vec3f(.939,ext,.91);
  let dir=light+.37*s+1.21;
  p=rz(shape*p,dir)*radius*(1.-depart)+path*(1.+.86*depart);
  n=normalize(rz(n/shape,dir));
 }else if(t<11.){
  p-=chassis(m,pitch,yaw,bank)*sw(7.1+phase,9.94,t);
 }
 return Surface(heartClip(p,t),p,uv,n,tan,vec2f(span,gate),vec4f(phase,f32(mode),f32(e),unitId));
}
@fragment fn alloy(i:Surface)->@location(0) vec4f{
 let t=f.clock.x;
 let q=i.uv;
 let x=(q.x-.5)*i.wh.x;
 let y=q.y;
 let side=i.code.y==1.||i.code.y==2.;
 let d=select(min(y,1.-y)*.21,min(y,1.-y)*.09,side);
 let fw=max(.001,fwidth(d));
 let slope=(1.-sw(.001,.018,d))*sign(y-.5);
 let v=normalize(vec3f(0.,0.,-1./(2.*f.view.w*max(.001,heartSize(t))))-i.world);
 var n=normalize(i.normal+cross(i.tangent,i.normal)*slope*.73);
 n*=sign(dot(n,v));
 let silver=vec3f(.47,.61,.72);
 let gold=vec3f(1.,.51,.142);
 let hue=mix(ice,vec3f(.07,1.,.73),i.code.x);
 let panel=hash2(vec2f(floor(x*17.),i.code.x));
 let cut=sw(.003+fw,.001,abs(d-.025));
 let px=fwidth(x);
 let teeth=sw(.036,.009,px);
 let ticks=sw(.41,.92,cos(TAU*x*33.))*sw(.20,.113,y)*teeth;
 let stria=noise(vec3f(x*22.,y*146.,i.code.x*33.)).y;
 let insulate=sw(.29,.32,y)*sw(.71,.67,y);
 let etch=abs(fract(13.*abs(x)+.81*max(0.,y-.42))-.5);
 let vein=sw(.108+fw*7.,.041,etch)*insulate*teeth;
 let seam=sw(.013,.003,abs(abs(x)-.207));
 let rivet=length(vec2f(abs(x)-.19,(y-.47)*.168));
 let pin=sw(.016+fw,.006,rivet)*teeth;
 let glass=sw(.19,.16,abs(x))*insulate;
 let lane=sw(.02+fw,.008,abs(y-.64))*sw(.27,.21,abs(x));
 let border=sw(.013+fw,.0,d);
 let tone=mix(vec3f(.042,.067,.096),silver*.83,panel*sw(.22,.3,y));
 var paint=mix(tone,gold,max(border,cut*.86));
 paint*=.75+.35*stria;
 paint=mix(paint,vec3f(.012,.032,.046),max(glass*.84,seam));
 paint=mix(paint,gold,.23*vein+pin);
 let l=normalize(vec3f(-.65,.87,-.62));
 let metal=chrome(n,v,paint,1.);
 let pulse=pow(sat(cos(x*TAU-PI*t+i.code.z*2.094+i.code.w)),7.);
 var c=metal*.71+micro(n,v,l,paint,.29)*.45;
 c+=hue*(lane*(.22+1.78*pulse)+ticks*.83+vein*pulse*2.4+pin*.7);
 c*=.36+.64*sat(dot(n,l)+.17);
 c+=warm*.21*sat(dot(n,-normalize(i.world)));
 c+=gold*(.08+.13*f.light.y)*border;
 if(side){
  let core=i.code.y==1.;
  c=metal*.25+mix(gold,hue,i.code.x)*sw(.21,.04,abs(y-.5))*select(.23,1.31,core)*(1.+pulse+.65*f.light.x);
 }
 if(i.code.y==9.){
  let h=bevel(i,.008);
  let sun=sat(dot(h,l));
  let wave=pow(sat(cos(i.code.x*.72+i.code.w-PI*t)),5.);
  c=chrome(h,v,mix(silver,gold,sw(.5,1.,i.code.z)),1.)*.23;
  if(i.code.z==2.){c=ice*(.094+1.77*wave+.28*f.light.x)+silver*.023;}
  return vec4f(c+gold*sun*.08,1.);
 }
 if(t>151.){
  c*=.29+.14*pulse+.16*f.light.y;
  c+=ice*.072*cut;
 }
 return vec4f(c,1.);
}

// The heart, an armillary and eight unfurling rays. Cross sections are
// swept in 3D. Surface coordinates on the heart travel with the plasma.
fn breath(t:f32)->f32{
 return .048*sin(PI*t)+.029*sin(2.*PI*t-.51)+.051*f.light.y;
}
fn aureole(uv:vec2f,k:f32,t:f32)->vec3f{
 let a=uv.x*TAU;
 let b=TAU*uv.y;
 let s=t-161.;
 let dt=sw(165.43,166.86,t);
 let pulse=breath(t);
 if(k<.5){
  let lat=(uv.y-.5)*PI;
  let p=vec3f(cos(a)*cos(lat),sin(lat),sin(a)*cos(lat));
  return p*(.497+pulse+.019*sin(5.*a+t)*square(cos(lat))*cos(7.*lat-s*2.));
 }
 if(k<4.5){
  let side=select(-1.,1.,k<3.);
  let hoop=k<2.5;
  let r=select(.99,.67,hoop)+.065*side+dt*.64+.38*pulse;
  let w=select(.010,.016,hoop)*(1.+.43*pow(sat(cos(a*12.)),6.));
  let p=vec3f((r+w*cos(b))*vec2f(cos(a),sin(a)),w*sin(b));
  let tilt=select(.21+.19*sin(s*.93+k),.99+.21*cos(s*1.31),hoop);
  return rx(rz(rx(p,side*tilt),s*.52*side+side*.54),dt*1.42);
 }
 let j=k-5.;
 let arc=j*PI*.25+.14*sin(s*.83)-.22*s;
 let petal=cos(j*PI);
 let r=.54+.034*pulse+dt*.74+(.69+.146*petal+.17*dt)*uv.x;
 let width=pow(max(0.,sin(uv.x*PI)),.68)*(.102-.041*uv.x);
 let curve=.19*sin(uv.x*4.34+.33*sin(s*2.))-.13*uv.x+.04*pulse;
 let p=vec3f(r,petal*curve+width*cos(b),.25*cos(uv.x*4.7+.81*s)*petal+.39*width*sin(b));
 return rx(rz(ry(p,.27*sin(.81*s+arc*3.)),arc),.18*sin(s)+dt*1.07);
}
@vertex fn oracle(@builtin(vertex_index) v:u32,@builtin(instance_index) j:u32)->Surface{
 let id=v/6u;
 let k=array<u32,6>(0,1,2,2,1,3)[v%6u];
 let uv=vec2f(f32(id%96u+(k&1u))/96.,f32(id/96u+(k>>1u))/16.);
 let t=f.clock.x;
 let m=f32(j);
 let p=aureole(uv,m,t);
 let a=aureole(uv+vec2f(.001,0.),m,t)-p;
 let b=aureole(uv+vec2f(0.,.001),m,t)-p;
 let n=normalize(cross(b,a)+vec3f(0.,.000000001,0.));
 return Surface(heartClip(p,t),p,uv,n,vec3f(0.),vec2f(0.),vec4f(m,0.,0.,0.));
}
fn heartSize(t:f32)->f32{
 if(t<50.){
  if(t>=36.&&t<46.){return .058+.025*sin(PI*(t-36.)*.10);}
  return (.293+.116*sw(4.3,.1,t)-.233*sw(3.23,10.,t)-.026*sw(13.,23.,t)+.048*sw(41.,49.,t))*sw(50.,49.,t);
 }
 return sw(151.,154.,t)*(.05+.133*sw(154.,160.8,t)-.119*sw(162.,166.1,t))*sw(167.21,166.03,t);
}
fn heartClip(p:vec3f,t:f32)->vec4f{
 let h=heartSize(t);
 let c=f.flair.xy+vec2f(0.,h*.31*sw(163.3,166.,t));
 let z=1.+p.z*h*2.*f.view.w;
 return vec4f((c+h*p.xy)*vec2f(2./f.view.z,2.),1.00002*z-.035/1.36,z);
}
@fragment fn ichor(i:Surface)->@location(0) vec4f{
 let uv=i.uv;
 let t=f.clock.x;
 let v=vec3f(0.,0.,-1.);
 let l=normalize(vec3f(-.86,.72,-.68));
 let n=normalize(i.normal)*select(1.,-1.,i.normal.z>0.);
 let gold=vec3f(1.,.522,.136);
 let jade=vec3f(.009,.76,.72);
 let rim=pow(sat(1.+n.z),2.);
 if(i.code.x<.5){
  let p=normalize(i.world);
  let q=ry(p,t*.63);
  let flow=cloud(q*3.1+noise(5.*q+vec3f(0.,t*.86,t*.25)).xyz*2.1);
  let x=abs(flow+.089*sin(p.y*14.+t*2.7));
  let vein=exp(-x*39.)+.38*exp(-abs(x-.047)*89.);
  let r=length(p.xy+vec2f(.087*sin(t*3.),.123*cos(t*1.4)));
  let flame=exp(-r*(6.6-breath(t)*5.)+.93*flow);
  var c=mix(vec3f(.003,.014,.061),jade,(.017+.93*vein*vein)*(.41+.39*p.y));
  c+=jade*(.38*rim+.25*vein+flame*2.6)+gold*(rim*.67+flame*1.28);
  c+=vec3f(.84,1.,.97)*pow(flame,2.)*3.;
  let view=refract(-v,n,.71);
  let caustic=ry(p+view*.74,t*.38);
  let inner=cloud(5.1*caustic+vec3f(.0,.419*t,.0));
  let strand=exp(-77.*abs(inner+.081*sin(t*4.+caustic.x*11.)));
  let hot=sw(.29,.73,abs(p.y));
  c+=mix(gold,jade,hot)*strand*(.64+.83*breath(t))*(.63+.37*rim);
  c+=ice*pow(sat(dot(n,normalize(v+l))),78.)*4.;
  c+=micro(n,v,l,vec3f(.049,.105,.107),.29);
  return vec4f(c,1.);
 }
 let etched=sw(.84,.996,cos(uv.x*TAU*32.+sin(uv.y*TAU)*4.));
 let edge=pow(abs(cos(uv.y*TAU)),5.);
 let pulse=pow(sat(cos(uv.x*TAU*4.-PI*t+i.code.x)),13.);
 let mark=select(.023,.38,i.code.x<4.5);
 var c=gold*(.024+sat(dot(n,l))*.12+edge*.36+etched*.098+mark*(.21+pulse*2.));
 c+=micro(n,v,l,vec3f(.78,.413,.13),.29+.058*etched);
 c+=jade*(.19+.14*f.light.y)*sat(dot(n,-normalize(i.world)))+.12*gold*rim;
 let channel=abs(fract(uv.x*13.)-.5);
 let cell=sw(.21,.12,channel)*sw(.24,.31,uv.y)*sw(.67,.57,uv.y);
 let arcing=pow(sat(cos(uv.x*27.-TAU*t+i.code.x)),7.);
 c=mix(c,jade*(.11+arcing*.98),cell*.58);
 c+=gold*pow(sat(uv.x),14.)*select(.0,1.3,i.code.x>4.5);
 return vec4f(c,1.);
}
