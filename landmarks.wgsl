fn viewPart(p:vec3f,o:vec2f,z:f32)->vec4f{
 let q=z*(f.front.xyz*(1.+2.*f.view.w*p.z)+2.*f.view.w*((o.x+p.x)*f.right.xyz+(o.y+p.y)*f.up.xyz));
 return project(f.eye.xyz+q);
}
// One plate generator handles the observatory, the city and the remains of
// the elevated track on the lakeshore. All three sets use camera depth.
@vertex fn prop(@builtin(vertex_index) v:u32,@builtin(instance_index) j:u32)->Surface{return casting(v,j);}
@vertex fn shadowProp(@builtin(vertex_index) v:u32,@builtin(instance_index) j:u32)->@builtin(position) vec4f{return vista(casting(v,j).world);}
fn casting(v:u32,j:u32)->Surface{
 let b=parts[j];
 let t=f.clock.x;
 let c=corner(v,b.dims.xyz*.5);
 let m=b.dims.w;
 let u=b.mark;
 let a=b.pos.w;
 var p=b.pos.xyz+rz(c.p,a);
 var n=rz(c.normal,a);
 var tangent=rz(c.tan,a);
 var clip=project(p);
 if(t<80.){
  let s=t-67.;
  let spin=s*.26*u.x;
  let tilt=-.67+.096*s;
  let bank=-.55+.035*s;
  p=chassis(rz(p,spin),.31,tilt,bank);
  n=chassis(rz(n,spin),.31,tilt,bank);
  tangent=chassis(rz(tangent,spin),.31,tilt,bank);
  let k=sw(67.,76.,t);
  let center=vec2f(1.56-1.01*k,.208-.125*k);
  let scale=(.161-.043*k)*sw(80.,79.29,t);
  clip=viewPart(p*scale,center,9.+.9*s);
 }else if(t<160.){
  let on=sw(80.,86.,t);
  let off=sw(146.,156.,t);
  let activeTime=min(146.,t)+3.*sw(146.,152.,t);
  if(u.x==1.){
   p.x+=fract(.047+(activeTime-106.)*.169-u.y*.067+u.z*.021)*20.4-10.2;
  }
  if(u.x==2.){
   let theta=activeTime*select(.119,-.116,u.z==87.)+u.z-.013-u.y*3.22/u.z;
   let yaw=theta+1.570796;
   p=ry(p,yaw)+vec3f(u.z*cos(theta),0.,76.+u.z*sin(theta));
   n=ry(n,yaw);tangent=ry(tangent,yaw);
  }
  if(u.x>=4.){
   // Gondola, rigging and the rotating propellers of the airships.
   if(u.x==5.){
    let turn=activeTime*9.6+u.z;
    p=b.pos.xyz+rx(c.p+vec3f(0.,.47,0.),turn);
    n=rx(n,turn);tangent=rx(tangent,turn);
   }
   let dir=select(-1.,1.,u.y==0.);
   p=ry(p,dir*.21)+airship(u.y,activeTime);
   n=ry(n,dir*.21);tangent=ry(tangent,dir*.21);
  }
  if(u.x==3.){
   let yaw=a+activeTime*(.73+.11*sin(u.z))+u.z*2.1;
   let d=c.p+vec3f(0.,u.y,0.);
   p=b.pos.xyz+rz(d,yaw);
   n=rz(c.normal,yaw);tangent=rz(c.tan,yaw);
  }
  p.y*=on*(1.-off);
  p.y-=off*1.8;
  clip=project(p);
 }else{

  if(m==3.){p.x+=.037*sin(1.6*t+p.y*2.3+p.x);}
  clip=project(p);
 }
 return Surface(clip,p,c.uv,n,tangent,c.wh,vec4f(m,rand(j+11u),u.x,u.y));
}
@vertex fn shadeStone(@builtin(vertex_index) v:u32,@builtin(instance_index) j:u32)->@builtin(position) vec4f{
 return exposureMap(casting(v,j).world);
}
@fragment fn weathered(i:Surface)->@location(0) vec4f{
 let amount=valleyLight(i.world+.017*i.normal);
 return vec4f(valleyFade(finishPart(i,amount).rgb,i.world),1.);
}
@fragment fn patina(i:Surface)->@location(0) vec4f{return finishPart(i,1.);}
fn finishPart(i:Surface,lit:f32)->vec4f{
 let t=f.clock.x;
 let m=i.code.x;
 let p=i.world;
 let uv=i.uv;
 let sn=i.code.y;
 let n=bevel(i,min(.017,min(i.wh.x,i.wh.y)*.21));
 let v=normalize(select(f.eye.xyz-p,vec3f(.21,-.07,-1.)-.12*p,t<80.));
 let l=select(f.sun.xyz,normalize(vec3f(-.61,.77,-.23)),t<80.);
 let soft=sat(dot(n,l));
 let r=fres(n,v);
 let brass=vec3f(.85,.39,.074);
 let tint=select(vec3f(.52,.56,.59),brass,m==1.);
 var c=chrome(n,v,tint,.9)*(.26+.38*sn)+micro(n,v,l,tint,.31)*.67;
 c+=tint*(soft*.41+r*.14);
 if(m==3.){c*=.12;}
 if(m==2.){c=ice*(1.42+f.light.x)+.34;}
 if(m==4.){
  let q=uv*vec2f(6.,11.);
  let grid=abs(fract(q)-.5);
  let line=sw(.39,.493,max(grid.x,grid.y));
  c=vec3f(.021,.068,.198)*(.26+.58*hash2(floor(q)))+c*(.075+.34*line);
  c+=ice*(.69*pow(r,2.)+line*.123);
  let cell=fract(q)-.5;
  let vias=sw(.072,.023,abs(cell.y));
  let interconnect=sw(.89,.994,cos(cell.x*47.));
  let peacock=.086+.044*sin(dot(n,v)*52.+uv.x*3.+sn*3.);
  c+=ice*(vias*.135+interconnect*.044)+vec3f(.17,.196,.81)*peacock;
  c+=vec3f(1.,.78,.51)*pow(sat(dot(reflect(-v,n),l)),32.)*.87;
 }
 if(t<80.){
  c*=.51;
  if(m==4.){c+=ice*.021;}
 }else if(t<160.){
  let delta=p-f.eye.xyz;
  let rig=sw(146.,150.,t);
  let dist=length(delta);
  let buried=sw(0.,9.,p.y);
  if(m==5.){c=vec3f(1.,.021,.004)*(.46+1.7*square(cos(5.7*t)));}
  if(m==2.){c=mix(vec3f(1.,.32,.066),ice,sw(.12,.79,sn))*(1.49+.54*f.light.y);}
  if(i.code.z==3.&&m==0.){c=vec3f(.51,.64,.69)*(.17+.77*soft);}
  let mist=1.-exp(-dist*(.0031+.62*f.fog.w));
  c*=.74*buried*(1.-rig*.91);
  c=mix(c,air(normalize(delta))*.52,mist);
 }else{
  if(p.y<-.165){discard;}
  let grit=cloud(p*vec3f(14.,27.,14.));
  let day=sw(165.,173.,t);
  let fissure=sw(.028,.0,abs(grit-.063));
  let patina=sw(.09,.31,cloud(p*3.)+grit*.36+.21*n.y);
  let sand=mix(vec3f(.115,.113,.104),vec3f(.19,.148,.101),m);
  let moss=vec3f(.028,.109,.055);
  c=mix(sand,moss,patina)*(.73+grit-.31*fissure);
  if(m==3.){c=moss*(.41+.57*sn);}
  c*=.19+day*(.27+1.3*soft);
  c+=warm*pow(r,3.)*(.04+.33*day)*soft;
  if(m==2.){c=mix(c,vec3f(.023,.53,.47),sw(166.7,168.41,t)*(.21+.14*cos(3.*t)));}
  let chips=cloud(p*59.);
  let ao=.78+.22*sw(.016,.096,min(min(uv.x,1.-uv.x)*i.wh.x,min(uv.y,1.-uv.y)*i.wh.y));
  c*=ao*(.79+chips*.42)*(.45+.66*lit);
  c+=solar()*day*pow(r,3.)*(.081+.062*chips)*lit;
  let cut=abs(fract(p.xy*vec2f(.89,3.7)+grit*.06)-.5);
  let joint=sw(.478,.498,max(cut.x,cut.y));
  c*=1.-.49*joint;
  let life=sw(167.46,170.71,t-.156*length(p.xz));
  let wet=sw(-.006,.21,grit+.23*chips+.094*(.46-p.y));
  c=mix(c,c*vec3f(.64,1.71,.51),wet*life);
  c+=solar()*day*sw(.99,.79,abs(sin(p.y*15.+grit)))*wet*lit*exp(-2.8*abs(p.y+.161))*.16;

 }
 return vec4f(c,1.);
}

// A rounded cube subdivided on six charts with continuous 3D displacement.
// The noise field is sampled in object space, independent of camera motion.
@vertex fn boulder(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{
 let j=id*13u+721u;
 let a=rand(j);let b=rand(j+1u);let c=rand(j+2u);
 let h=rand(j+3u);
 let t=f.clock.x;
 let uv=vec2f(f32(v%7u),f32((v/7u)%7u))/6.;
 let face=corner((v/49u)*4u,vec3f(1.));
 let n=normalize(face.normal+(2.*uv.x-1.)*face.tan+(2.*uv.y-1.)*cross(face.normal,face.tan));
 let seed=vec3f(a,b,c)*61.;
 let height=cloud(n*1.92+seed)+.29*cloud(n*6.+seed);
 let local=n*(.93+height*.73)*vec3f(.55+.77*b,1.,.67+.41*c);
 let rot=t*(a-.5)*.91;
 let body=chassis(local,rot,h*TAU,t*.143+h);
 let normal=chassis(n,rot,h*TAU,t*.143+h);
 let near=t<50.;
 let s=select(t-52.,t-36.,near);
 let lane=select(-1.,1.,a>.5);
 let wide=select(.22,.16,near);
 let depth=1.3+pow(h,1.25)*13.;
 let size=(.032+.36*pow(b,9.))/depth;
 let x=fract(c+s*(.009+.236/depth))*3.1-1.55;
 let y=lane*(wide+.32*rand(j+5u));
 var center=R(vec2f(x,y),-.41+.013*s);
 var scale=size*sw(52.,57.,t)*sw(78.,71.,t);
 if(near){
  center=R(vec2f(x,y*1.08),-.44+.058*s);
  scale=size;
 }
 let pos=body*scale;
 let clip=viewPart(pos,center,depth);
 return Surface(clip,local,uv,normal,seed,vec2f(0.),vec4f(a,h,b,c));
}
@fragment fn basalt(i:Surface)->@location(0) vec4f{
 let q=i.world;
 let v=vec3f(0.,0.,-1.);
 let l=normalize(vec3f(-.83,.51,.23));
 let u=cross(dpdx(i.normal),dpdy(i.normal));
 let plane=normalize(u+vec3f(0.,.000001,0.));
 let grain=noise(q*14.+i.tangent);
 let flake=cloud(q*8.+i.tangent)+.37*cloud(q*47.);
 let dust=noise(q*53.+i.tangent);
 let vein=sw(.048,.003,abs(dust.x-.68+.29*flake));
 let grit=.44*(dust.rgb-.5);
 let crater=cloud(q*5.+3.*grain.yzw);
 let n=normalize(i.normal+(grain.rgb-.5)*.71+plane*.21+grit);
 let key=sat(dot(l,n));
 let rim=pow(sat(1.+n.z),2.);
 let stone=mix(vec3f(.068,.048,.045),vec3f(.47,.31,.19),sat(.47+flake*1.5));
 var c=stone*(.021+key*.81)*(.64+grain.b);
 c+=ice*.16*sat(n.x-.27)*(.34+grain.x)+vec3f(.62,.81,1.)*rim*key*.43;
 let crack=sw(.026,.002,abs(flake))*sw(.42,.73,grain.g)*sw(.49,.9,i.code.x);
 c*=.86+crater*.61+.19*vein;
 c+=warm*crack*(.22+f.clock.y*.23);
 c+=vec3f(.34,.27,.15)*pow(sat(dot(n,normalize(l+v))),36.)*vein;
 return vec4f(c,1.);
}

// Each mesh has 12 longitudinal strips, 8 rows. The shore and the reflection
// are generated from the same positions and wind phase.
@vertex fn shadeNature(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->@builtin(position) vec4f{
 return exposureMap(garden(v,id).world);
}
@vertex fn nature(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{return garden(v,id);}
fn frond(s:f32,g:f32)->vec3f{
 let z=sw(.0,1.,s);
 let bend=mix(5.6,.94,g);
 let a=s*bend;
 return vec3f((1.-cos(a))/bend,sin(a)/bend+.24*z,0.)*g;
}
fn garden(v:u32,id:u32)->Surface{
 let b=parts[id];
 let uv=vec2f(f32(v%13u)/12.,f32(v/13u)/8.);
 let t=f.clock.x;
 let f0=b.dims.w;
 let seed=b.mark.x;
 let a=uv.x*TAU;
 let y=uv.y;
 let s=sin(a);let c=cos(a);
 let angle=b.pos.w;
 let wind=sin(2.1*t+seed*4.+b.pos.x*2.);

 var pos=b.pos.xyz;
 var size=b.dims.xyz;
 var p=vec3f(0.);
 var n=vec3f(0.,1.,0.);
 let evergreen=f0==1.||f0==8.;
 if(f0==8.){
  pos=terrace(pos.x,pos.z);
  pos.y-=.18;
  size*=.64+sw(-.13,.37,pos.y)*.47;
 }
 if(f0>=9.&&f0<12.){
  let r=length(pos.xz*vec2f(.587,.81));
  pos.y=earth(pos.xz);
  let lift=sw(166.19+r*1.26,166.74+r*1.69,t);
  pos.y=mix(-.24,pos.y,lift);
  size*=lift;
 }
 if(f0==0.||f0==9.){
  let u=select(1.570796*y,2.24*y-.67,f0==9.);
  let d=vec3f(c*cos(u),sin(u),s*cos(u));
  let h=1.+.68*cloud(d*2.32+seed*43.);
  p=d*h;
  n=d;
  pos.y-=select(.066,.037,f0==9.);
 }else if(evergreen){
  let tier=floor(y*8.);
  let branch=tier%2.==1.;
  let width=select(.235,1.05,branch)*pow(1.-y,.651);
  let jitter=rand(u32(b.mark.w)*74u+u32(uv.x*12.+.1)%12u*10u+u32(tier));
  let w=width*(.73+.72*jitter);
  let center=select(y+.16*sw(.0,.22,y)*sw(1.,.8,y),.82*y-.055,branch);
  p=vec3f(c*w,center+.14*width*(jitter-.57),s*w);
  p.x+=.111*wind*y*y+.21*(seed-.5)*y;
  n=vec3f(c,.4,s);
 }
 if(f0>=2.&&f0<5.){
  let len=length(pos.xz);
  let age=sw(166.12+len*.692,167.7+len*.692,t);
  let wobble=.006*sin(2.31*t+pos.x*4.33+pos.z*3.);
  size*=age;
  let front=swell(pos.xz);
  pos.y+=wobble+.033*front;
  let roll=front*.19*cos(len*5.1-4.*t);
  if(f0==2.){
   let gap=.26+.035*seed;
   let a=gap*.5+uv.x*(TAU-gap);
   let r=y*(.96+.048*sin(7.*a+seed));
   p=vec3f(r*cos(a),.56*r*r+.24*sin(4.*a)*r+roll*4.*r*cos(a),r*sin(a));
   n=normalize(vec3f(-.27*p.x,1.,-.27*p.z));
  }else if(f0==3.){
   let age=sw(b.mark.y,b.mark.y+1.62,t);
   let w=sin(y*PI);
   let u=uv.x*2.-1.;
   let tilt=1.44-age*(1.38-b.mark.z)+roll*cos(angle);
   p=rz(vec3f(y*1.57,.26*u*u*w+.33*y*y,u*w*.91),tilt);
   n=rz(normalize(vec3f(-.42*y,1.,-.56*u)),tilt);
   size*=sw(b.mark.y-.45,b.mark.y+.33,t);
  }else{
   let u=uv.x*2.-1.;
   let w=sin(y*PI);
   p=vec3f(y*y*(.74+.21*wind+.36*front),y*(1.-.19*y),u*w);
   n=normalize(vec3f(1.,-1.3*y,.72*u));
  }
 }else if(f0==17.){
  let tick=b.mark.z;
  let g=sw(b.mark.y,b.mark.y+1.8,t);
  let d=select(tick*.103,y*g,tick==0.);
  let u=uv.x*2.-1.;
  let sway=.083*sin(14.*d+angle)+.049*d*cos(d+t*2.);
  let root=vec3f(sway,-d*size.y,-.049-.037*sin(angle+9.*d));
  let l=sw(d-.113,d+.083,g);
  if(tick==0.){
   p=root+vec3f(c,0.,s)*.013;
  }else{
   let side=select(1.,-1.,tick%2.==1.);
   let tip=vec3f(y*side*.149,-y*y*.137,-.061*y);
   p=root+(tip+vec3f(.059*side,.099,.026)*sin(y*PI)*u)*l;
   n=normalize(vec3f(u,.46,-1.));
  }
  p=ry(p,-angle);
  size=vec3f(1.);
 }else if(f0==16.){
  let id=b.mark.z;
  let age=max(0.,t-b.mark.y);
  let r=1.03+age*.247+.21*sin(2.4*age+angle);
  let phase=angle+age*.914+.23*sin(2.1*age)+1.61;
  let motion=sw(.0,1.74,age);
  let orbit=vec3f(r*cos(phase),.11+age*.413+.16*cos(3.57*age+angle),r*sin(phase));
  pos.y=earth(pos.xz)+.12;
  pos=mix(pos,orbit,motion);
  let beat=cos(age*42.+4.*sin(age*2.)+angle);
  let u=uv.x*2.-1.;
  let sign=select(1.,-1.,id>2.);
  let main=id==1.||id==3.;
  if(id==0.){
   p=vec3f(c*.086,s*.092,(y-.5)*.96);
  }else{
   let w=sin(PI*y)*select(.43,.492,main);
   let sweep=select(-.349,.58,main);
   let wing=vec3f(y*select(.8,1.11,main)+u*w*.11,.14*w*(u*u-.42),y*sweep+u*w);
   p=rz(wing,.47+1.015*beat-.31*y*y);
   p.x*=sign;
  }
  let yaw=phase-angle;
  p=ry(rx(p,.36*sin(age*2.)),yaw);
  n=vec3f(beat,.7,sign);
  size*=sw(0.,.48,age);
 }else if(f0==15.){
  let h=b.mark.z;
  let g=sw(b.mark.y,b.mark.y+1.54,t);
  pos.y=earth(pos.xz)-.014;
  let u=uv.x*2.-1.;
  let k=.31+.11*floor((h-1.)/2.);
  let rooted=select(k,y,h==0.);
  let stalk=frond(rooted,g);
  if(h==0.){
   p=stalk+.017*g*vec3f(c,0.,s);
  }else{
   let l=sw(.02,.48,g-.62*k);
   let leaf=vec3f(u*sin(y*PI)*.114,.162*y+.052*u*u*sin(PI*y),y*.38*select(-1.,1.,h%2.==0.));
   p=stalk+leaf*(1.22-.72*k)*l;
  }
  p.x+=.118*breeze(pos)*p.y*p.y;
  p*=size.y;
  n=normalize(vec3f(-.51*u,1.,-.39*y));
  size=vec3f(1.);
 }else if(f0>=12.){
  // Branch tips and flower stalks sample the same sway in world space.
  let start=b.mark.y;
  let grow=sw(start,start+1.19,t);
  let h=select(size.z,y,f0==12.);
  let still=pos;
  pos=bent(still);
  let breezeHere=sin(t*2.11+angle+h*2.);
  let stalk=grow*size.y*h*vec3f(.221*breeze(still)+.063*breezeHere*h,-1.,.111*cos(angle+t*1.61));
  let age=sw(start+.36*h,start+.43*h+.82,t);
  if(f0==12.){
   p=ry(stalk,-angle)+vec3f(c,0.,s)*size.x*grow;
   n=vec3f(c,0.,s);
  }else if(f0==13.){
   let phi=fract(h*5.43+angle)*TAU;
   let open=sw(.19,.96,age);
   let petal=.67+.33*cos(5.*a);
   let w=(.28*sin(PI*y)+.95*open*y)*(.54+.46*petal);
   let cup=vec3f(c*w,-(1.22-.26*open)*y*(.9+.32*petal),s*w);
   let bend=.81+.22*sin(phi+t);
   let node=ry(rz(cup,bend),phi);
   p=ry(stalk,-angle)+size.x*node*age;
   n=normalize(ry(rz(vec3f(c,-.55,s),bend),phi));
  }else{
   let dt=max(0.,t-start);
   let phase=angle+dt*3.8;
   let slide=min(dt,3.);
   let lift=still.y+.136-slide*(.57+.32*seed)+.11*sin(phase);

   let r=vec3f(.35*dt+.32*(sin(phase)-sin(angle)),0.,.24*(cos(phase)-cos(angle))-.36*dt);
   pos+=r;
   pos.y=max(-.148+.006*sin(phase),lift);
   if(b.mark.z>=132.){
    let hit=landing(b.mark.z-132.);
    let x=sat(dt/1.75);
    let drift=dt-1.75;
    pos=mix(bent(still),vec3f(hit.x,-.15,hit.z),x);
    pos+=sin(x*PI)*vec3f(.34*sin(phase*1.71),.12+.18*cos(phase),.27*cos(phase*1.9));
    pos+=max(0.,drift)*vec3f(.056,.002,-.024);
   }
   let u=2.*uv.x-1.;
   let petal=vec3f(y*1.68,.37*y*y+.26*u*u,u*sin(PI*y));
   p=rx(petal,.99*cos(phase)*sw(-.144,.019,pos.y))*size*sw(0.,.31,dt);
   n=normalize(vec3f(-.41*y,1.,-.22*u));
  }
  size=vec3f(1.);
 }else if(f0>=10.){
  let scale=sw(b.mark.y-.91,b.mark.y+.24,t);
  let unfurl=sw(b.mark.y,b.mark.y+.72,t);
  let height=size.y*scale;
  let tip=vec3f((.23*breeze(pos)+.34*swell(pos.xz))*height,height,.18*height);
  var micro=vec3f(0.);
  if(f0==10.){
   micro=tip*vec3f(y*y,y,y*y)+vec3f( .0027*c,0.,.0027*s)*scale;
  }else{
   let u=uv.x*2.-1.;
   let w=sin(PI*y);
   let petal=vec3f(y*.042,w*u*u*.009+y*y*.008,u*w*.021);
   micro=tip+ry(rz(petal,1.52-1.28*unfurl),angle)*scale;
   n=normalize(vec3f(-.21*y,1.,-.34*u));
  }
  p=ry(micro,-angle);
  size=vec3f(1.);
 }else if(f0>4.5&&f0<8.){
  let bird=b.mark.y;
  let second=b.mark.z;
  let dt=t-169.;
  let born=sw(166.58+.13*bird,168.04+.13*bird,t);
  let osc=sin(1.74*dt+bird*.08);
  let beat=dt*(6.7+.046*bird)+bird*2.3;
  let sweep=sin(beat);
  let lift=sw(166.82+.079*bird,172.75+.036*bird,t);
  pos.x+=4.68-dt*(2.41+second*.52);
  pos.y=1.01+pos.y*.51+lift*(3.43+second*1.24)+.28*osc+.041*sin(beat-.75);
  pos.z+=1.24*sin(.89*dt)+.38*dt;
  size*=born;
  if(f0==5.){
   let tail=cos(y*PI);let rad=sin(y*PI)*.112;
   p=vec3f(.49*tail,rad*c-.021*tail,rad*s*1.21);
  }else if(f0==6.){
   let side=2.*uv.x-1.;
   let span=abs(side);
   let bend=sweep*.66*span+.29*sin(beat-1.17)*sw(.41,1.,span);
   let chord=pow(sat(1.-span*span),.62);
   p=vec3f((y-.48)*.42*chord+.37*span*span-.06,bend+.18*sin(3.92*span)+.026*sin(PI*y),side*(1.-.11*abs(sweep)));
  }else{
   let u=uv.x*2.-1.;
   p=vec3f(.21+y*(.48+.12*abs(u)),.051*y,.22*y*u);
  }
  p=ry(rx(p,.35*osc),.53+.29*sin(dt*.69));
  n=vec3f(0.,1.,0.);
 }
 let point=pos+ry(p*size,angle);
 var world=point;

 return Surface(project(world),world,uv,ry(n,angle),p,vec2f(0.),vec4f(f0,seed,b.mark.y,b.mark.z));
}
@fragment fn habitat(i:Surface)->@location(0) vec4f{
 let p=i.world;let uv=i.uv;
 let v=normalize(f.eye.xyz-p);
 let n=normalize(i.normal);
 let kind=i.code.x;
 let k=i.code.y;
 let day=sw(165.,173.,f.clock.x);
 let l=sat(dot(n,f.sun.xyz));
 let rim=1.-abs(dot(v,n));
 let q=normalize(cross(dpdx(p),dpdy(p))+vec3f(0.,.00000001,0.));
 if(p.y<-.166){discard;}
 var c=vec3f(.008,.025,.041);
 if(kind<.5||kind==9.){
  let rough=cloud(19.*p+3.*noise(p*5.3).rgb);
  let wet=sw(-.051,-.156,p.y);
  let chips=cloud(p*67.);
  let moss=sw(.09,.31,rough+.49*n.y-.109+chips*.21-.091*wet);
  let vein=sw(.87,.996,cos(p.y*23.+3.7*rough));
  let rock=mix(vec3f(.096,.075,.073),vec3f(.023,.157,.064),moss);
  c=rock*(.51+rough+.21*vein)*(.16+day*(.31+1.23*l));
  c+=vec3f(.32,.198,.093)*pow(rim,4.)*l*day;
  c*=1.-.44*wet+.48*chips;
  let bounce=sw(.026,.008,abs(rough+chips*.23));
  c+=vec3f(.048,.081,.065)*bounce*moss*day;
  c+=vec3f(.057,.094,.093)*sw(-.133,-.16,p.y+rough*.052)*day;
 }else if(kind<1.5||kind==8.){
  let needle=noise(p*vec3f(56.,83.,56.)).y;
  let border=length(i.tangent.xz)/(.04+pow(1.-uv.y,.65));
  if(border>.18+needle*.96){discard;}
  c=mix(vec3f(.002,.014,.016),vec3f(.062,.125,.078),uv.y)*(.31+.65*k)*(.43+.62*needle)*(.31+day*l);
  c+=warm*day*pow(uv.y,2.)*.118*sat(dot(q,f.sun.xyz))*(.4+needle);
 }
 if(kind==2.){
  let veins=uv.x*TAU*11.+.71*sin(uv.y*4.91);
  let rib=pow(sat(cos(veins)),14.);
  let lace=pow(sat(cos(uv.y*104.+abs(sin(.5*veins))*4.62)),8.);
  let mottling=cloud(p*23.);
  c=vec3f(.014,.114,.07)*(.36+uv.y*.31+k*.45+rib*.186+.42*mottling+.051*lace);
  c*=.63+.31*sw(-.148,-.116,p.y);
  c+=vec3f(.27,.31,.083)*sw(.88,.99,uv.y)*.48;
  c+=vec3f(1.,.71,.34)*pow(sat(dot(n,normalize(v+f.sun.xyz))),31.)*day;
  c*=.1+.87*day;
 }else if(kind==3.){
  let edge=sw(.13,.0,min(uv.x,1.-uv.x));
  let vein=pow(sat(cos(uv.x*39.+1.32*sin(uv.y*3.))),6.);
  let orange=vec3f(.94,.283,.033);
  c=mix(orange,vec3f(1.,.85,.68),uv.y)*(.14+.31*l+.36*edge+.19*k+.062*vein);
  c*=mix(vec3f(1.03,.77,.84),vec3f(.983,.96,1.11),i.code.w);
  c+=orange*pow(1.-uv.y,4.)*(1.4+.6*f.light.x);
 }else if(kind==4.){
  c=mix(vec3f(.007,.021,.009),vec3f(.21,.277,.042),uv.y)*(.11+day*(.38+.62*l));
  c*=.66+.27*sw(.0,.27,p.y)+.16*pow(sat(cos(uv.x*34.)),6.);
  c+=warm*.115*day*sw(.64,1.,uv.y);
 }else if(kind==12.){
  c=vec3f(.071,.105,.031)*(.23+.91*uv.y);
 }else if(kind==13.){
  let bright=sw(.31,1.,uv.y);
  let tone=mix(vec3f(.81,.134,.041),vec3f(.96,.477,.264),k);
  let amber=mix(tone,vec3f(1.,.847,.563),bright);
  let shine=sw(.81,1.,cos(uv.x*TAU*5.));
  c=amber*(.41+l*.48+.29*shine+.25*bright);
  c+=vec3f(1.,.43,.11)*i.code.w*pow(sat(1.-uv.y),3.)*(.62+.43*f.light.x);
 }else if(kind==15.){
  let green=mix(vec3f(.019,.094,.029),vec3f(.31,.52,.036),uv.y);
  let vein=sw(.079,.004,abs(uv.x-.5));
  c=green*(.37+.81*l+.44*vein);
  c+=solar()*.139*pow(sat(1.-abs(dot(q,v))),3.);
 }else if(kind==17.){
  let tip=pow(uv.y,2.);
  let moss=mix(vec3f(.016,.069,.021),vec3f(.21,.373,.068),k);
  c=moss*(.53+.82*l+.21*sin(uv.y*46.))+.091*tip*solar();
 }else if(kind==16.){
  let bright=sw(.55,.95,uv.y);
  let rib=pow(sat(cos(uv.x*27.+uv.y*3.)),14.);
  let rim=sw(.38,.48,abs(uv.x-.5));
  let spots=sw(.8,.96,sin(uv.x*29.))*sw(.133,.01,abs(uv.y-.69));
  c=mix(vec3f(1.,.344,.039),vec3f(.087,.694,.892),sw(.12,.88,sin(i.code.z*3.)));
  c*=1.71-.77*rib-.83*max(bright,rim);
  c+=vec3f(1.,.94,.73)*spots;
  if(i.code.w==0.){c*=.078;}
 }else if(kind==14.){
  c=mix(vec3f(.92,.231,.092),vec3f(1.,.79,.44),uv.y)*(.54+.73*k);
 }else if(kind==10.){
  c=vec3f(.031,.106,.015)*(.27+.73*day);
 }else if(kind==11.){
  let hue=i.code.w;
  let color=mix(vec3f(1.,.32,.078),vec3f(.92,.73,.87),sw(.1,.48,hue));
  c=mix(vec3f(1.,.529,.016),color,sw(.11,.48,uv.y))*(.29+.68*day);
  c+=vec3f(.47,.25,.071)*sw(.9,.1,uv.y);
 }else if(kind>4.5&&kind<8.){
  c=mix(vec3f(.003,.009,.018),vec3f(.121,.074,.051),.21*abs(q.y));
  c+=warm*day*sw(.162,.0,uv.y)*.089;
 }
 if(kind==8.){
  c*=.59+.28*uv.y;
  c+=solar()*sw(.68,.98,uv.y)*day*.095*sw(.16,.96,k);
 }
 if(kind==9.){
  c*=.27+.54*visibility(p+.006*n);
  c+=vec3f(.026,.029,.017)*sw(-.147,-.06,p.y);
 }
 if((kind>=2.&&kind<5.)||kind>=10.){
  let shade=visibility(p+f.sun.xyz*.009);
  c*=.51+.49*shade;
 }
 let slope=valleyLight(p+.012*n);
 c*=mix(vec3f(.46,.52,.66),vec3f(1.14,1.07,.99),slope);
 return vec4f(valleyFade(c,p),1.);
}

// A school of luminous rays. The leading edge drives a travelling wave
// which lags towards both the wing tips and the trailing edge.
struct Veil{ @builtin(position) clip:vec4f,@location(0) coords:vec4f,@location(1) point:vec3f }
@vertex fn wing(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Veil{
 let j=id/5u;
 let k=id%5u;
 let a=f32(j);
 let t=f.clock.x;
 let u=f32(v%49u)/24.-1.;
 let y=f32(v/49u)/36.;
 let r=abs(u);
 let leader=j==0u;
 let sign1=select(-1.,1.,j%2u==1u);
 let start=t-12.-a*.79;
 let glide=sw(7.,18.,t);
 let direction=.22+.28*sin(start*.62+.42*a);
 let wave=1.83*t-2.9*r-1.21*y+a*.91;
 let flap=.61*pow(r,1.38)*sin(wave);
 let hull=exp(-r*r*52.);
 let nose=.46-.49*r-.49*r*r+.082*hull;
 let chord=.87*pow(1.-r,.65)+hull*.35;
 var p=vec3f(nose-chord*y,u,-flap-.09*hull*sin(PI*y)-.091*sin(PI*y)+.14*r);
 if(k==1u){
  let phi=u*PI;
  let w=pow(1.-y,1.41)*.02+.0042;
  p=vec3f(-.64-y*2.19,w*cos(phi)+.20*y*sin(2.51*t-y*6.24+a),w*sin(phi)+.193*y*cos(2.*t-y*8.11+a));
 }else if(k==2u||k==3u){
  let side=select(-1.,1.,k==2u);
  let phi=PI*u;
  let w=.017+.036*(1.-y);
  p=vec3f(.36+.354*y-.067*y*y,side*(.134+.081*y-.102*y*y)+w*cos(phi),-.036+w*sin(phi)-.076*sin(y*PI));
 }else if(k==4u){
  let w=.157*pow(sat(sin(y*PI)),.73);
  p=vec3f(.527-y*1.31,w*sin(u*PI),w*.89*cos(u*PI)-.064);
 }
 let scale=select(.093-.008*a,.214,leader)*(.74+.29*sin(start*.69+.56));
 let o=vec2f(-.457+start*.207-.033*a,-.343+.023*a+.137*sin(start*.59+.15*a)+select(sign1*.161,0.,leader));
 let bank=-.68+.46*sin(.87*start-.31*a);
 p=rz(ry(rx(p,bank),-.58+glide*.93),direction);
 let clip=viewPart(p*scale,o,select(4.1+.62*a,2.91,leader));
 let dim=sw(7.,10.5,t)*sw(21.,17.9,t)*select(.61,1.,leader);
 return Veil(clip,vec4f(u,y,f32(k),dim),p);
}
@fragment fn plankton(i:Veil)->@location(0) vec4f{
 let r=abs(i.coords.x);
 let y=i.coords.y;
 let k=i.coords.z;
 let w=i.coords.w;
 let t=f.clock.x;
 let n=normalize(cross(dpdx(i.point),dpdy(i.point))+vec3f(0.,0.,1e-10));
 let rim=pow(1.-abs(n.z),3.);
 let blue=vec3f(.017,.47,.68);
 let opal=vec3f(.47,1.,.97);
 let amber=vec3f(1.,.467,.135);
 let spark=.48+.29*sin(t*2.4+8.*y-5.*r)+.48*f.light.x;
 var c=vec3f(0.);
 if(k==0.){
  let bend=r+.148*sin(y*3.)*pow(1.-r,2.)+.09*y;
  let lobe=abs(fract(bend*16.)-.5);
  let rib=sw(.15,.007,lobe);
  let edge=sw(.049,.0,y)+sw(.879,1.,y)*.37;
  let pattern=vec3f(r*17.,y*7.,.26*t);
  let fleck=cloud(pattern);
  let dust=sw(.27,.41,cloud(pattern*4.));
  let vein=sw(.013,.0,abs(fleck));
  c=blue*(.07+.39*fleck+.059*vein+.115*rib+.25*rim);
  let curl=r*12.+.51*sin(5.*y+2.6*r)+.17*fleck;
  let fork=abs(fract(curl)-.5);
  let pulse=pow(sat(cos(TAU*(y*2.-r*1.43+.51*t))),5.);
  let trace=exp(-fork*46.);
  let contour=pow(sat(cos(72.*y+curl*4.)),11.);
  c+=mix(opal,amber,pulse)*(.39*trace+.11*contour*sw(.32,.046,fork))*(.24+spark+1.12*pulse);
  c+=opal*(.56*edge+.19*rim+.31*sw(.69,1.,r))*spark;
  c+=amber*(dust*1.82+rib*pow(sat(cos(y*31.+r*7.)),21.)*.48);
 }else if(k==1.){
  c=mix(opal,amber,y)*(.27+.57*rim+.28*sin(31.*y+t*3.))*(1.-y);
 }else if(k<4.){
  c=mix(blue,amber,y*y)*(.38+rim);
 }else{
  let side=sw(.29,.48,r)*sw(.74,.48,r);
  c=blue*(.089+rim*.71)+opal*pow(rim,4.)*.57;
  c+=amber*side*(sw(.08,.013,abs(y-.15))*1.7+.63*sw(.0,.49,y)*pow(sat(cos(39.*y)),8.));
 }
 return vec4f(c*w,0.);
}

fn airship(j:f32,t:f32)->vec3f{
 let side=select(-1.,1.,j==0.);
 let dt=t-86.;
 return vec3f(side*(-13.4+4.91*sin(.151*dt)),mix(34.2-2.4*j,28.55,sw(91.,97.,t)*sw(113.,107.,t))+.38*sin(.58*dt+j),46.+24.3*j+1.9*sin(.15*dt));
}
@vertex fn hull(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->Surface{return balloon(v,id);}
@vertex fn shadowHull(@builtin(vertex_index) v:u32,@builtin(instance_index) id:u32)->@builtin(position) vec4f{return vista(balloon(v,id).world);}
fn balloon(v:u32,id:u32)->Surface{
 let t=f.clock.x;
 let j=f32(id/5u);
 let k=id%5u;
 let side=select(-1.,1.,j==0.);
 let uv=vec2f(f32(v%49u)/48.,f32(v/49u)/36.);
 let a=TAU*uv.x;
 let x=-cos(uv.y*PI);
 let r=sin(uv.y*PI);
 let d=vec3f(0.,cos(a),sin(a));
 let taper=1.58+.327*x*side;
 var p=d*r*taper+vec3f(x*6.1,0.,0.);
 var n=normalize(d*r+vec3f((x*taper-r*r*.327*side)/6.1,0.,0.));
 if(k>0u){
  let z=1.570796*f32(k);
  let h=uv.y;
  p=rx(vec3f(side*(-4.59-.76*h+(uv.x-.51)*(2.49-1.39*h)),.31+h*1.61,0.),z);
  n=rx(vec3f(0.,0.,1.),z);
 }
 let angle=side*.21;
 p=ry(p,angle)+airship(j,min(t,146.)+3.*sw(146.,152.,t));
 let off=sw(146.,156.,t);
 p.y=p.y*sw(80.,86.,t)*(1.-off)-off*1.8;
 return Surface(project(p),p,uv,ry(n,angle),d,vec2f(0.),vec4f(f32(k),x,j,side));
}
@fragment fn enamel(i:Surface)->@location(0) vec4f{
 let t=f.clock.x;
 let uv=i.uv;
 let x=-cos(PI*uv.y)*i.code.w;
 let v=normalize(f.eye.xyz-i.world);
 let n=normalize(i.normal);
 let r=fres(n,v);
 let sun=sat(dot(n,f.sun.xyz));
 let gold=vec3f(.79,.32,.057);
 let panel=abs(fract(uv*vec2f(24.,18.))-.5);
 let h=sw(.367,.49,panel.x);
 let ribs=sw(.424,.5,panel.y);
 let brass=sw(.048,.039,abs(abs(x)-.64));
 let eyelet=sw(.087,.021,length(panel-vec2f(.39,.432)));
 let weave=cloud(vec3f(uv*vec2f(178.,132.),4.3));
 let window=sw(.108,.07,abs(i.tangent.y))*sw(.65,.61,abs(x));
 var shell=mix(vec3f(.32,.28,.23),vec3f(.056,.045,.04),sw(.51,.67,-i.tangent.y));
 shell=mix(shell,gold,brass);
 var c=(chrome(n,v,shell,1.)*.33+shell*(.21+.72*sun)+micro(n,v,f.sun.xyz,shell,.35))*(1.-.34*h-.27*ribs);
 c+=gold*r*.18+gold*eyelet*(.26+sun);
 c*=1.+.31*weave;
 c+=gold*.58*sw(.006,.0,abs(abs(x)-.84));
 c+=window*mix(gold*.026,ice*(.58+.23*f.light.x),sw(.41,.26,panel.y));
 c+=ice*sw(.01,.002,abs(abs(x)-.692))*.89;
 if(i.code.x>0.){
  c=vec3f(.028,.056,.076)+gold*sw(.79,.82,uv.y)+ice*sw(.036,.0,uv.x)*.74;
 }
 c*=1.-.961*sw(146.,149.,t);
 let fog=1.-exp(-distance(f.eye.xyz,i.world)*(.002+.72*f.fog.w));
 return vec4f(mix(c,air(-v)*.54,fog),1.);
}
