struct Film {
 clock:vec4f, score:vec4f, view:vec4f,
 eye:vec4f, right:vec4f, up:vec4f, front:vec4f,
 heart:vec4f, sun:vec4f, act:vec4f, tone:vec4f, fog:vec4f,
 motion:vec4f, flair:vec4f, grade:vec4f, light:vec4f
}
@group(0) @binding(0) var<uniform> f:Film;
@group(0) @binding(1) var noise3:texture_3d<f32>;
@group(0) @binding(2) var repeatS:sampler;
const PI=3.14159265359;const TAU=6.28318530718;
const warm=vec3f(1.,.386,.095);
const ice=vec3f(.108,.62,1.);
fn sat(x:f32)->f32{return clamp(x,0.,1.);}
fn sw(a:f32,b:f32,x:f32)->f32{let v=sat((x-a)/(b-a));return v*v*(3.-2.*v);}
fn square(x:f32)->f32{return x*x;}
fn hsh(u:u32)->u32{var v=u;v^=v>>16u;v*=0x7feb352du;v^=v>>15u;v*=0x846ca68bu;return v^(v>>16u);}
fn rand(x:u32)->f32{return f32(hsh(x))*(1./4294967296.);}
fn hash2(p:vec2f)->f32{let x=fract(vec3f(p.xyx)*vec3f(.1031,.1030,.0973));let y=x+dot(x,x.yzx+33.33);return fract((y.x+y.y)*y.z);}
fn R(p:vec2f,z:f32)->vec2f{return p*cos(z)+vec2f(-p.y,p.x)*sin(z);}
fn rx(p:vec3f,z:f32)->vec3f{return vec3f(p.x,R(p.yz,z));}
fn ry(p:vec3f,z:f32)->vec3f{let a=R(p.xz,z);return vec3f(a.x,p.y,a.y);}
fn rz(p:vec3f,z:f32)->vec3f{return vec3f(R(p.xy,z),p.z);}
fn ray(uv:vec2f)->vec3f{
 let a=(uv-.5)*vec2f(f.view.z,-1.)*2.*f.view.w;
 return normalize(f.front.xyz+f.right.xyz*a.x+f.up.xyz*a.y);
}
fn project(p:vec3f)->vec4f{
 let v=p-f.eye.xyz;let z=dot(f.front.xyz,v);
 return vec4f(dot(v,f.right.xyz)/(f.view.w*f.view.z),dot(v,f.up.xyz)/f.view.w,z*1.00002-.035,z);
}
fn noise(p:vec3f)->vec4f{return textureSampleLevel(noise3,repeatS,p*(1./96.),0.);}
fn cloud(p:vec3f)->f32{
 let a=noise(p);let b=noise(p*2.013+a.bgr*.36);
 let c=noise(p*4.027+b.gbr*.72);
 return dot(vec3f(a.x,b.y,c.z)-.5,vec3f(.56,.28,.16));
}
struct Screen{@builtin(position) p:vec4f,@location(0) uv:vec2f}
@vertex fn fullscreen(@builtin(vertex_index) id:u32)->Screen{
 let uv=vec2f(f32((id<<1)&2),f32(id&2));
 return Screen(vec4f(uv*vec2f(2.,-2.)+vec2f(-1.,1.),.999999,1.),uv);
}
fn air(r:vec3f)->vec3f{
 let z=max(0.,dot(r,f.sun.xyz));
 let a=pow(z,10.);let h=exp(-2.9*abs(r.y+.034));
 let base=mix(vec3f(.003,.010,.020),f.fog.rgb,h*.89);
 return base+(a*.42+pow(z,85.)*1.7+pow(z,990.)*6.)*f.tone.rgb*f.sun.w;
}
@group(1) @binding(3) var volume:texture_storage_3d<rgba8unorm,write>;
@compute @workgroup_size(4,4,4) fn makeNoise(@builtin(global_invocation_id) p:vec3u){
 let i=(p.x+p.y*96+p.z*9216)*4;
 textureStore(volume,p,vec4f(rand(i),rand(i+1),rand(i+2),rand(i+3)));
}
