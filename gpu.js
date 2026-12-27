async function renderer(canvas,progress=()=>{}){
 if(!navigator.gpu)throw Error('请使用支持 WebGPU 的浏览器，开启硬件加速后再试。');
 const adapter=await navigator.gpu.requestAdapter({powerPreference:'high-performance'});
 if(!adapter)throw Error('找不到 WebGPU 设备，请启用硬件加速。');
 const gpu=await adapter.requestDevice(),queue=gpu.queue,ctx=canvas.getContext('webgpu'),format=navigator.gpu.getPreferredCanvasFormat();
 ctx.configure({device:gpu,format,alphaMode:'opaque'});
 gpu.onuncapturederror=e=>failure(e.error);
 gpu.lost.then(()=>failure(Error('显卡连接已中断，请重新打开作品。')));
 const mod=gpu.createShaderModule({code:WGSL});
 let errors=(await mod.getCompilationInfo()).messages.filter(m=>m.type==='error');
 if(errors.length)throw Error(errors.map(m=>m.lineNum+' '+m.message).join('\n'));
 progress(158);
 const vs=GPUShaderStage.VERTEX,fs=GPUShaderStage.FRAGMENT,cs=GPUShaderStage.COMPUTE;
 const U=GPUBufferUsage,T=GPUTextureUsage;
 const layout=(...entries)=>gpu.createBindGroupLayout({entries});
 const group=(layout,items)=>gpu.createBindGroup({layout,entries:items.map(([binding,resource])=>({binding,resource}))});
 const volume=gpu.createTexture({size:[96,96,96],dimension:'3d',format:'rgba8unorm',usage:T.STORAGE_BINDING|T.TEXTURE_BINDING});
 const sample=o=>gpu.createSampler({minFilter:'linear',magFilter:'linear',addressModeU:o,addressModeV:o,addressModeW:o});
 const clamp=sample('clamp-to-edge'),repeat=sample('repeat');
 const mainLayout=layout({binding:0,visibility:vs|fs|cs,buffer:{type:'uniform'}},{binding:1,visibility:vs|fs|cs,texture:{viewDimension:'3d'}},{binding:2,visibility:vs|fs|cs,sampler:{}});
 function shot(){
  const make=()=>gpu.createBuffer({size:256,usage:U.UNIFORM|U.COPY_DST});
  const bind=buffer=>group(mainLayout,[[0,{buffer}],[1,volume.createView()],[2,repeat]]);
  const uniform=make(),reflectUniform=make();
  return {uniform,reflectUniform,shared:bind(uniform),virtual:bind(reflectUniform)}
 }
 const left=shot(),right=shot(),post=shot();
 const noiseLayout=layout({binding:3,visibility:cs,storageTexture:{format:'rgba8unorm',access:'write-only',viewDimension:'3d'}});
 const compLayout=layout({binding:4,visibility:cs,buffer:{type:'storage'}},{binding:6,visibility:cs,buffer:{type:'read-only-storage'}});
 const dustLayout=layout({binding:5,visibility:vs,buffer:{type:'read-only-storage'}});
 const partsLayout=layout({binding:6,visibility:vs,buffer:{type:'read-only-storage'}});
 const cityL=layout({binding:6,visibility:vs,buffer:{type:'read-only-storage'}},{binding:1,visibility:fs,sampler:{}},{binding:10,visibility:fs,texture:{}},{binding:11,visibility:fs,texture:{sampleType:'depth'}},{binding:12,visibility:fs,sampler:{type:'comparison'}});
 const textureGroup=ids=>layout(...ids.map(binding=>({binding,visibility:fs,texture:{}})),{binding:1,visibility:fs,sampler:{}});
 const skyL=textureGroup([0,10]),texL=textureGroup([0]),flareL=textureGroup([2,7]),finalL=textureGroup([0,2,7,8,9,14,16]);
 const shadowEntries=[{binding:11,visibility:fs,texture:{sampleType:'depth'}},{binding:12,visibility:fs,sampler:{type:'comparison'}}];
 const lightingL=layout({binding:13,visibility:fs,texture:{sampleType:'depth',multisampled:true}},...shadowEntries);
 const wide={binding:15,visibility:fs,texture:{sampleType:"depth"}};
 const waterL=layout(wide,{binding:0,visibility:fs,texture:{}},{binding:1,visibility:fs,sampler:{}},{binding:10,visibility:fs,texture:{}},...shadowEntries);
 const fadeIn={binding:0,visibility:fs,texture:{}};
 const landL=layout(fadeIn,wide,...shadowEntries),floraL=layout({binding:6,visibility:vs,buffer:{type:"read-only-storage"}},fadeIn,wide,...shadowEntries);
 const blank=layout();
 const compute=(entryPoint,L,base=mainLayout)=>gpu.createComputePipelineAsync({layout:gpu.createPipelineLayout({bindGroupLayouts:[base,L]}),compute:{module:mod,entryPoint}});
 const hdr='rgba16float',depthFormat='depth24plus';
 const picture=(v,p,L,ms=1,useZ=false,fmt=hdr)=>{
  let add={srcFactor:'one',dstFactor:'one',operation:'add'};
  return gpu.createRenderPipelineAsync({layout:gpu.createPipelineLayout({bindGroupLayouts:[mainLayout,L]}),
   vertex:{module:mod,entryPoint:v},fragment:{module:mod,entryPoint:p,targets:[{format:fmt,writeMask:p==='depthOnly'?0:15,blend:v==='dustV'||v==='wing'? {color:add,alpha:add}:undefined}]},
   primitive:{topology:v==='dustV'?'triangle-strip':'triangle-list',cullMode:v==='tower'?(p==='reflected'?'back':'front'):v==='engine'?(ms===1?'front':'back'):'none'},
   multisample:{count:ms},depthStencil:useZ?{format:depthFormat,depthWriteEnabled:v!=='wing'&&v!=='dustV'&&v!=='fullscreen',depthCompare:p==='facade'||p==='district'?'equal':v==='fullscreen'?'less-equal':'less'}:undefined
  })
 };
 const ms=4;
 const shadow=gpu.createTexture({size:[2560,2560],format:depthFormat,usage:T.TEXTURE_BINDING|T.RENDER_ATTACHMENT}).createView();
 const foothills=gpu.createTexture({size:[2048,2048],format:depthFormat,usage:T.TEXTURE_BINDING|T.RENDER_ATTACHMENT}).createView();
 const pcf=gpu.createSampler({compare:'less-equal',magFilter:'linear',minFilter:'linear'});
 const sunDepth=(entryPoint='shadeMap')=>gpu.createRenderPipelineAsync({layout:gpu.createPipelineLayout({bindGroupLayouts:[mainLayout,partsLayout]}),vertex:{module:mod,entryPoint},depthStencil:{format:depthFormat,depthCompare:'less',depthWriteEnabled:true,depthBias:3,depthBiasSlopeScale:1.41}});
 const [npipe,sim,back,sky,body,blocks,dust,half,finish,reflections,orbReflection,shade,plant,inside,waterTree,boughs,merge,kernel,outer,firstZ,prism,relay,prop,propsR,rocks,nature,waterPlants,rays,ships,shipReflection,shadowProp,shadowHull,land,landR,lighting,timber,masonry,ruins,ruinsR,lens]=await Promise.all([
  compute('makeNoise',noiseLayout,blank),compute('particles',compLayout),
  picture('fullscreen','space',blank),picture('fullscreen','heavens',waterL,ms,true),
  picture('engine','metal',partsLayout,ms,true),picture('tower','facade',cityL,ms,true),
  picture('dustV','dustF',dustLayout,ms,true),picture('fullscreen','halve',texL),picture('fullscreen','finish',finalL,1,false,format),picture('tower','reflected',partsLayout,1,true),picture('engine','metal',partsLayout,1,true),sunDepth(),picture("sprout","sap",cityL,ms,true),picture('stator','winding',partsLayout,ms,true),picture('sprout','sap',cityL,1,true),sunDepth('shadeTree'),picture('fullscreen','edit',skyL),picture('oracle','ichor',blank,ms,true),picture('tower','district',cityL,ms,true),picture('tower','depthOnly',cityL,ms,true),picture('prism','alloy',blank,ms,true),picture('relay','alloy',blank,ms,true),picture('prop','patina',partsLayout,ms,true),picture('prop','patina',partsLayout,1,true),picture('boulder','basalt',blank,ms,true),picture('nature','habitat',floraL,ms,true),picture('nature','habitat',floraL,1,true),picture('wing','plankton',blank,ms,true),picture('hull','enamel',blank,ms,true),picture('hull','enamel',blank,1,true),sunDepth('shadowProp'),sunDepth('shadowHull'),picture('terrain','geology',landL,ms,true),picture('terrain','geology',landL,1,true),picture('fullscreen','illumination',lightingL),sunDepth('shadeNature'),sunDepth('shadeStone'),picture('prop','weathered',floraL,ms,true),picture('prop','weathered',floraL,1,true),picture('fullscreen','streak',flareL)
 ]);
 progress(88);
 const empty=group(blank,[]);
 let cmd=gpu.createCommandEncoder(),noisePass=cmd.beginComputePass();
 noisePass.setPipeline(npipe);noisePass.setBindGroup(0,empty);noisePass.setBindGroup(1,group(noiseLayout,[[3,volume.createView()]]));noisePass.dispatchWorkgroups(24,24,24);noisePass.end();
 queue.submit([cmd.finish()]);
 function buffer(data,usage){
  let b=gpu.createBuffer({size:data.byteLength,usage:usage|U.COPY_DST});
  queue.writeBuffer(b,0,data);return b
 }
 const solids=arr=>{const b=buffer(arr,U.STORAGE);return [group(partsLayout,[[6,{buffer:b}]]),arr.length/12,b]};
 const engine=solids(machine()),town=solids(city()),oak=solids(tree()),coil=solids(reactor());
 const woodwork=solids(heartwood);
 const sets=landmarks(),wild=sets[3],count=wild.length/12;
 // Bucket plants by the first frame they can be visible. Keep the original
 // seed in the spare lane so reordering never changes the silhouette.
 const births=new Uint32Array(80),ordered=new Float32Array(wild.length);
 const order=Array.from({length:count},(_,n)=>{
  const k=n*12,form=wild[k+7],delay=wild[k+9];
  let t=form===9?166.19:form===10||form===11?delay-.91:form>=12?delay:form>=5&&form<=7?166.58:form>=2&&form<=4?166.12:162;
  return [n,Math.max(0,Math.floor(4*(t-162)))]
 }).sort((a,b)=>a[1]-b[1]);
 for(let i=0;i<count;i++){
  const [n,k]=order[i];
  ordered.set(wild.subarray(n*12,n*12+12),i*12);
  ordered[i*12+11]=n;births[k]++
 }
 for(let i=1;i<births.length;i++)births[i]+=births[i-1];
 sets[3]=ordered;
 const scenery=sets.map(solids);
 // Share each row of vertices and the next with adjacent quads.
 const grid=(w,h,n=1)=>buffer(new Uint16Array(Array.from({length:w*h*n},(_,k)=>{
  const a=k+Math.floor(k/w)+Math.floor(k/(w*h))*(w+1);
  return [0,1,w+1,w+1,1,w+2].map(i=>i+a)
 }).flat()),U.INDEX);
 const blades=grid(12,8),stones=grid(6,6,6),fin=grid(48,36),range=grid(256,32),stem=grid(24,12);
 const sources=[[11,shadow],[12,pcf],[15,foothills]];
 let landGroup,stoneGroup,wildGroup;
 const materials=i=>group(floraL,[[6,{buffer:scenery[i][2]}],[0,skyTarget],...sources]);

 const coarse=(w,h,step)=>buffer(new Uint16Array(Array.from({length:w*h/step/step},(_,k)=>{
  const a=step*(k%(w/step)+(w+1)*Math.floor(k/(w/step)));
  return [0,1,w+1,w+1,1,w+2].map(i=>i*step+a)
 }).flat()),U.INDEX);
 const small=coarse(12,8,2),bark=coarse(24,12,2);
 const petals=buffer(new Uint16Array(Array.from({length:48},(_,k)=>{
  const x=2*(k%6)+13*Math.floor(k/6);
  return [0,2,13,13,2,15].map(j=>j+x)
 }).flat()),U.INDEX);
 const major=order.findIndex(([i])=>wild[12*i+7]>=10);
 function setPiece(pass,k,mirror=false,foliage=0){
  const batch=scenery[k];
  pass.setPipeline(k===2?(mirror?ruinsR:ruins):(mirror?propsR:prop));pass.setBindGroup(1,k===2?stoneGroup:batch[0]);pass.drawIndexed(36,batch[1]);
  if(k===1){
   pass.setPipeline(mirror?shipReflection:ships);pass.setBindGroup(1,empty);
   pass.setIndexBuffer(fin,'uint16');pass.drawIndexed(10368,10);pass.setIndexBuffer(index,'uint16')
  }
  if(k===2){pass.setPipeline(mirror?waterPlants:nature);pass.setBindGroup(1,wildGroup);pass.setIndexBuffer(mirror?small:blades,'uint16');pass.drawIndexed(mirror?144:576,mirror?foliage:Math.min(major,foliage));
   if(!mirror&&foliage>major){pass.setIndexBuffer(petals,'uint16');pass.drawIndexed(288,foliage-major,0,0,major)}
   pass.setPipeline(mirror?landR:land);pass.setBindGroup(1,landGroup);pass.setIndexBuffer(range,'uint16');pass.drawIndexed(49152,6);
  }
 }
 const leavesGroup=b=>group(cityL,[[6,{buffer:b[2]}],[1,clamp],[10,gpu.createTexture({size:[1,1],format:hdr,usage:T.TEXTURE_BINDING}).createView()],[11,shadow],[12,pcf]]);
 const treeGroup=leavesGroup(oak),stemGroup=leavesGroup(woodwork);
 const index=buffer(new Uint16Array(Array.from({length:6},(_,k)=>[0,1,2,2,1,3].map(i=>i+4*k)).flat()),U.INDEX);
 // Share the end of each leaf strip with the next quad.
 const strip=buffer(new Uint16Array(Array.from({length:6},(_,k)=>[0,2,1,1,2,3].map(j=>j+2*k+(k>2?2:0))).flat()),U.INDEX);
 const pool=gpu.createBuffer({size:32*786432,usage:U.STORAGE});
 const simGroup=group(compLayout,[[4,{buffer:pool}],[6,{buffer:woodwork[2]}]]),pointGroup=group(dustLayout,[[5,{buffer:pool}]]);
 let lastCut,lastSample=-1,phase=0,lastA,lastB;
 let flare,flareG,before,after,editGroup,refTarget,refDepth,refG,w,h,skyTarget,depth,multi,levels=[],passes,final,litView,lightingG,skyG,buffers=[];
 const texBind=(t)=>group(texL,[[0,t],[1,clamp]]);
 // Reusable geometry for both sides of every aerial cut. Uniform buffers
 // are persistent and their contents are refreshed at the current sample.
 const decks=new Map();
 function deck(pass,view,k,record){
  const index=k+(view===left.shared?0:3);
  if(!decks.has(index)){
   const b=gpu.createRenderBundleEncoder({colorFormats:k?[hdr]:[],depthStencilFormat:depthFormat,sampleCount:k===2?ms:1});
   record(b);decks.set(index,[b.finish()])
  }
  pass.executeBundles(decks.get(index))
 }
 function resize(width){
  decks.clear();
  lastCut=null;w=width;h=Math.round(width*15/32);canvas.width=w;canvas.height=h;
  buffers.forEach(t=>t.destroy());buffers=[];
  const tex=(i,samples=1,fmt=hdr)=>{
   const t=gpu.createTexture({size:[w>>i,h>>i],format:fmt,sampleCount:samples,usage:T.RENDER_ATTACHMENT|(samples===1||fmt===depthFormat?T.TEXTURE_BINDING:0)});
   buffers.push(t);return t.createView()
  };
  before=tex(0);after=tex(0);editGroup=group(skyL,[[0,before],[1,clamp],[10,after]]);
  refTarget=tex(1);refDepth=tex(1,1,depthFormat);
  refG=group(cityL,[[6,{buffer:town[2]}],[1,clamp],[10,refTarget],[11,shadow],[12,pcf]]);
  skyTarget=tex(1);skyG=group(waterL,[[0,skyTarget],[1,clamp],[10,refTarget],...sources]);depth=tex(0,ms,depthFormat);multi=tex(0,ms);
  levels=Array.from({length:6},(_,i)=>tex(i));
  passes=levels.slice(0,5).map(texBind);
  landGroup=group(landL,[[0,skyTarget],...sources]);stoneGroup=materials(2);wildGroup=materials(3);
  litView=tex(1);
  lightingG=group(lightingL,[[13,depth],[11,shadow],[12,pcf]]);
  flare=tex(2);flareG=group(flareL,[[1,clamp],[2,levels[1]],[7,levels[2]]]);
  final=group(finalL,[[0,levels[0]],[1,clamp],[2,levels[1]],[7,levels[2]],[8,levels[4]],[9,levels[5]],[14,litView],[16,flare]])
 }
 function draw(sample,cover=false){
  const enc=gpu.createCommandEncoder();
  const cut=!cover&&edits.find(([t,r])=>Math.abs(sample-t*48000)<r*48000);
  const gap=sample-lastSample;
  lastSample=sample;
  if(!cut)lastCut=null;
  function bg(target,p,g,shared=post.shared){
   const pass=enc.beginRenderPass({colorAttachments:[{view:target,loadOp:'clear',clearValue:[0,0,0,1],storeOp:'store'}]});
   pass.setPipeline(p);pass.setBindGroup(0,shared);pass.setBindGroup(1,g);pass.draw(3);pass.end()
  }
  function sceneFrame({uniform,reflectUniform,shared,virtual},at,output){
  const time=at/48000,chamber=time>=132&&time<136;
  let n=time>=36&&time<46?4224:time>=164?24576:time>=160?131072:(time>=50&&time<160?time<80?65536:28672:w>=2560?786432:w>=1920?393216:196608);
  // As the spiral contracts past the optical resolution, combine samples, conserving flux.
  const ratio=time<50?1-.78*smooth(47.1,49.86,time):1-.73*smooth(50.8,50,time);
  n=Math.ceil(n*ratio/128)*128;
  const u=camera(at,w,h,time>=36&&time<46?1:Math.min(1.62,393216/n)*((time>=50&&time<160)?1.4:1.),cover,sample);
  u[50]/=ratio;if(center)u.set(center,52);
  queue.writeBuffer(uniform,0,u);

  const simpass=enc.beginComputePass();simpass.setPipeline(sim);simpass.setBindGroup(0,shared);simpass.setBindGroup(1,simGroup);simpass.dispatchWorkgroups(n/128);simpass.end();
  if(time<=164.18)bg(skyTarget,back,empty,shared);
  const visible=crownCount[Math.floor(44*smooth(165.87,173.22,time)+.001)];
  const foliage=births[Math.min(79,Math.max(0,Math.floor(4*(time-162))))];
  function drawTree(pass,shadowing=false,mirror=false){
   if(time<165.87)return;
   pass.setIndexBuffer(strip,'uint16');pass.setBindGroup(1,shadowing?oak[0]:treeGroup);pass.drawIndexed(36,visible);
   pass.setBindGroup(1,shadowing?woodwork[0]:stemGroup);
   const low=shadowing||mirror;
   pass.setIndexBuffer(low?bark:stem,'uint16');pass.drawIndexed(low?432:1728,woodwork[1]/2,0,24);pass.setIndexBuffer(index,'uint16')
  }
  if(time>162.73){
   const zpass=enc.beginRenderPass({colorAttachments:[],depthStencilAttachment:{view:shadow,depthLoadOp:'clear',depthClearValue:1,depthStoreOp:'store'}});
   zpass.setIndexBuffer(index,'uint16');zpass.setPipeline(boughs);zpass.setBindGroup(0,shared);drawTree(zpass,true);zpass.end();
   const widePass=enc.beginRenderPass({colorAttachments:[],depthStencilAttachment:{view:foothills,depthLoadOp:'clear',depthClearValue:1,depthStoreOp:'store'}});
   widePass.setBindGroup(0,shared);
   widePass.setIndexBuffer(index,'uint16');widePass.setPipeline(masonry);widePass.setBindGroup(1,scenery[2][0]);widePass.drawIndexed(36,scenery[2][1]);
   widePass.setIndexBuffer(small,'uint16');widePass.setPipeline(timber);widePass.setBindGroup(1,scenery[3][0]);widePass.drawIndexed(144,foliage);widePass.end();
   const v=u.slice();for(const j of [13,17,21,25])v[j]*=-1;
   v[13]-=.322;queue.writeBuffer(reflectUniform,0,v);
   const wp=enc.beginRenderPass({colorAttachments:[{view:refTarget,loadOp:'clear',clearValue:[0,0,0,0],storeOp:'store'}],depthStencilAttachment:{view:refDepth,depthLoadOp:'clear',depthClearValue:1,depthStoreOp:'discard'}});
   wp.setPipeline(waterTree);wp.setBindGroup(0,virtual);wp.setIndexBuffer(index,'uint16');drawTree(wp,false,true);setPiece(wp,2,true,foliage);wp.end();
  }
  if(time>=80&&time<160&&!chamber){
   const sp=enc.beginRenderPass({colorAttachments:[],depthStencilAttachment:{view:shadow,depthLoadOp:'clear',depthClearValue:1,depthStoreOp:'store'}});
   deck(sp,shared,0,sp=>{sp.setIndexBuffer(index,'uint16');sp.setPipeline(shade);sp.setBindGroup(0,shared);sp.setBindGroup(1,town[0]);sp.drawIndexed(36,localCount);
   sp.setPipeline(shadowProp);sp.setBindGroup(1,scenery[1][0]);sp.drawIndexed(36,scenery[1][1]);
   sp.setPipeline(shadowHull);sp.setIndexBuffer(fin,'uint16');sp.drawIndexed(10368,10);});sp.end();
   const virtualData=u.slice();for(const j of [13,17,21,25])virtualData[j]*=-1;
   queue.writeBuffer(reflectUniform,0,virtualData);
   const rp=enc.beginRenderPass({colorAttachments:[{view:refTarget,loadOp:'clear',clearValue:[.074,.105,.174,1.],storeOp:'store'}],depthStencilAttachment:{view:refDepth,depthLoadOp:'clear',depthClearValue:1,depthStoreOp:'discard'}});
   deck(rp,shared,1,rp=>{rp.setIndexBuffer(index,'uint16');rp.setBindGroup(0,virtual);
   rp.setPipeline(reflections);rp.setBindGroup(1,town[0]);rp.drawIndexed(36,localCount);
   rp.setPipeline(orbReflection);rp.setBindGroup(1,engine[0]);rp.drawIndexed(36,engine[1]);setPiece(rp,1,true);});rp.end()
  }
  let pass=enc.beginRenderPass({colorAttachments:[{view:multi,resolveTarget:output,loadOp:'clear',clearValue:[0,0,0,1],storeOp:'discard'}],
    depthStencilAttachment:{view:depth,depthLoadOp:'clear',depthClearValue:1,depthStoreOp:time>162.73?'store':'discard'}});
  pass.setBindGroup(0,shared);
  pass.setIndexBuffer(index,'uint16');
  // Bound the region of the sideways wipe. Include blur taps and the next reuse.
  if(cut&&cut[2]===4){
   const z=(sample/48000-cut[0])/cut[1]*.5+.5;
   const low=output===before?Math.min(w-1,Math.max(0,Math.floor(w*((z-.67)/.49+.5-.19)))):0;
   const high=output===after?Math.min(w,Math.ceil(w*((z-.33)/.49+.5+.19))):w;
   pass.setScissorRect(low,0,Math.max(1,high-low),h)
  }
  if(time>=80&&time<160&&!chamber){
   deck(pass,shared,2,pass=>{
   pass.setBindGroup(0,shared);pass.setIndexBuffer(index,'uint16');
   pass.setPipeline(firstZ);pass.setBindGroup(1,refG);pass.drawIndexed(36,town[1]);
   pass.setPipeline(blocks);pass.drawIndexed(36,localCount);
   pass.setPipeline(outer);pass.drawIndexed(36,town[1]-localCount-1,0,0,localCount);
   pass.setPipeline(blocks);pass.drawIndexed(36,1,0,0,town[1]-1)
   });pass.setBindGroup(0,shared);pass.setIndexBuffer(index,'uint16')
  }
  if(time>=50&&time<160){pass.setPipeline(body);pass.setBindGroup(1,engine[0]);pass.drawIndexed(36,engine[1])}
  if(chamber){pass.setPipeline(inside);pass.setBindGroup(1,coil[0]);pass.drawIndexed(36,coil[1])}
  if(time>=165.87){pass.setPipeline(plant);drawTree(pass)}
  if(time<50||time>151&&time<167.21){
   pass.setPipeline(kernel);pass.setBindGroup(1,empty);pass.draw(96*16*6,time<50?1:13);
   if(time<10||time>=36&&time<46||time>151&&time<166.6){
    pass.setPipeline(prism);pass.draw(72,time<50?20:120);
    if(time>151){pass.setPipeline(relay);pass.drawIndexed(36,288)}
   }
  }
  if(!cover){
   if(time>=36&&time<46||time>52&&time<78){pass.setPipeline(rocks);pass.setBindGroup(1,empty);pass.setIndexBuffer(stones,'uint16');pass.drawIndexed(1296,176);pass.setIndexBuffer(index,'uint16')}
   if(time>=67&&time<80)setPiece(pass,0);
   if(time>=80&&time<160&&!chamber)setPiece(pass,1);
   if(time>162.73)setPiece(pass,2,false,foliage);
  }
  pass.setPipeline(sky);pass.setBindGroup(1,skyG);pass.draw(3);
  if(time>7&&time<22&&!cover){
   pass.setPipeline(rays);pass.setBindGroup(1,empty);pass.setIndexBuffer(fin,'uint16');pass.drawIndexed(10368,25)
  }
  pass.setPipeline(dust);pass.setBindGroup(1,pointGroup);pass.draw(4,n);pass.end();
   return u
  }
  let u,center;
  if(cut){
   const [at,r,kind]=cut,x=at*48000,l=r*48000,z=(sample-x+l)/(2*l);
   const wt=smooth(0,1,z);
   const t0=Math.floor(x-1-l*(1-z)**2),t1=Math.round(x+l*z*z);
   if(at===36||at===46||at===50||at===160){
    const m=camera(t0,w,h,1),n=camera(t1,w,h,1);
    center=[mix(m[52],n[52],wt),mix(m[53],n[53],wt)];
   }
   // Alternate the two exposures only where both are visible.
   // No history is retained on a seek, a resize or a long frame.
   const jump=gap<=0||gap>4100||lastCut!==cut;
   const boundary=Math.floor(sample/6000)!==Math.floor((sample-gap)/6000);
   const fresh=z>.038&&z<.96&&(jump||gap>1850||boundary&&z>.23&&z<.77);
   const updateLeft=jump||fresh||z<=.038||z<.96&&lastB&&phase++%2===0;
   if(updateLeft)lastA=sceneFrame(left,t0,before);
   if(!updateLeft||fresh||jump&&z>=.96)lastB=sceneFrame(right,t1,after);
   if(jump&&z<=.038)lastB=null;
   lastCut=cut;
   const a=lastA,b=lastB||a;
   u=(sample<x?a:b).slice();
   const now=updateLeft?a:b;
   u.set(now.subarray(0,8));u.set(now.subarray(60,63),60);
   for(let j of [52,53,55,56,57,58,59,63])u[j]=mix(a[j],b[j],wt);
   u[23]=lastB?z:0;u[43]=kind;u[0]=sample/48000;
   u[27]*=(1-4*z*(1-z));
   queue.writeBuffer(post.uniform,0,u);
   bg(levels[0],merge,editGroup)
  }else{
   u=sceneFrame(left,sample,levels[0]);
   queue.writeBuffer(post.uniform,0,u)
  }
  if(sample>162.73*48000)bg(litView,lighting,lightingG);
  for(let k=0;k<5;k++)bg(levels[k+1],half,passes[k]);
  bg(flare,lens,flareG);
  bg(ctx.getCurrentTexture().createView(),finish,final);
  queue.submit([enc.finish()]);return u[36]
 }
 progress(37);
 return {draw,queue,resize,reset(){lastCut=null},stats:()=>[w,h,engine[1],town[1],oak[1],coil[1],...scenery.map(x=>x[1]),woodwork[1]/2]};
}
