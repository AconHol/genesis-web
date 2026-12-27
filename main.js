'use strict';
const score=new WebAssembly.Instance(moduleW,{env:Math}).exports;score.init();
let gpu,ready=false,started=false,busy=false,dirty=false,scene=0,shown=-1,queueDepth=0,coverStart=0,lastCover=-1,dragging=false,dragResume=false,hideTimer;
let lastClock=-1,lastAct=-1;
const track=$('track'),screenCanvas=$('film'),dock=$('dock'),title=$('title');
function clockText(s){return Math.floor(s/60)+':'+String(Math.floor(s)%60).padStart(2,'0')}
function resize(){gpu.resize(+$('res').value);dirty=true;lastCover=-1}
function wake(){
 if(!started)return;
 if(dock.classList.contains('hide'))dirty=true;
 clearTimeout(hideTimer);dock.classList.remove('hide');document.body.style.cursor='';
 if(running)hideTimer=setTimeout(()=>{if(!dragging&&running){dock.classList.add('hide');document.body.style.cursor='none'}},2200)
}
function controls(){
 $('pauseIcon').setAttribute('d',running?'M2 1H6V15H2ZM10 1H14V15H10Z':'M2 1L15 8L2 15Z');
 $('play').setAttribute('aria-label',running?'暂停':'播放');wake()
}
async function start(){
 if(!ready||busy||running)return;
 busy=true;$('start').disabled=true;
 try{
  await setupSound();
  if(!started){
   started=true;$('poster').hidden=true;dock.hidden=false;document.body.classList.remove('intro');
   $('finish').append(...title.children);$('quality').append($('res'));
  }
  running=true;locate(head>=total?0:head);controls();if(!head)dock.classList.add('hide');
 }finally{busy=false;$('start').disabled=false}
}
function toggle(){if(running)stop();else start()}
function full(){if(document.fullscreenElement)document.exitFullscreen();else document.documentElement.requestFullscreen()}
function paint(sample,cover){
 scene=gpu.draw(sample,cover);queueDepth++;
 gpu.queue.onSubmittedWorkDone().then(()=>queueDepth--);
 if(cover)return;
 const seconds=sample/Hz;
 if((seconds|0)!==lastClock){
  lastClock=seconds|0;
  $('time').textContent=clockText(seconds)+' / 3:00';
  track.setAttribute('aria-valuenow',lastClock);
 }
 if(lastAct!==scene){lastAct=scene;$('stage').textContent='0'+(scene+1)+'　/　06'}
 if(!dock.classList.contains('hide')){
  $('fill').style.width=(100*available/total)+'%';
  $('progress').style.width=(100*sample/total)+'%';
 }
 $('ending').style.opacity=smooth(174.3,176.3,seconds)*smooth(180,178.95,seconds);
}
function update(now){
 if(started){
  if(running){
   head=outputSample();supply();
   if(ending&&head>=total-1){stop();head=total;dirty=true;message('')}
  }
  if((dirty||running&&head!==shown)&&queueDepth<2){
   dirty=false;shown=head;paint(head,false)
  }
 }else if((lastCover<0||now-lastCover>42)&&queueDepth<1){
  const t=72.4+2.9*sin((now-coverStart)*.00019);
  paint(Math.round(t*Hz),true);lastCover=now
 }
 requestAnimationFrame(update)
}
function seek(ev){let r=track.getBoundingClientRect();locate(total*(ev.clientX-r.left)/r.width);wake()}
track.onpointerdown=e=>{if(e.button!==0)return;track.setPointerCapture(e.pointerId);dragging=true;dragResume=running;stop();seek(e)};
track.onpointermove=e=>{if(dragging)seek(e)};
track.onlostpointercapture=()=>{if(!dragging)return;dragging=false;if(dragResume&&head<total)start()};
$('res').onchange=resize;$('start').onclick=$('play').onclick=toggle;
$('mute').onclick=()=>{muted=!muted;updateVolume()};
$('volume').oninput=()=>{muted=false;updateVolume()};
$('full').onclick=full;
screenCanvas.onclick=()=>{if(started){if(dock.classList.contains('hide'))wake();else toggle()}};
onpointermove=wake;
for(const t of sections.slice(1,-1)){
 const tick=document.createElement('i');tick.className='mark';tick.style.left=100*t/duration+'%';track.append(tick)
}
document.addEventListener('keydown',ev=>{
 if(ev.metaKey||ev.ctrlKey||ev.altKey)return;
 if(ev.key===' '){ev.preventDefault();if(!ev.repeat)toggle()}
 if(ev.key.toLowerCase()==='f')full();
 if(ev.key.toLowerCase()==='m')$('mute').click();
 if(!started)return;
 if(['ArrowLeft','ArrowRight'].includes(ev.key)){
  ev.preventDefault();const dir=ev.key==='ArrowLeft'?-1:1;
  locate(ev.shiftKey?sections[Math.max(0,Math.min(5,scene+dir))]*Hz:head+dir*5*Hz)
 }
 if(/^[1-6]$/.test(ev.key))locate(sections[Number(ev.key)-1]*Hz);
 if(ev.key==='Home')locate(0);
 wake()
});
function meter(){
 if(!analyse)return 0;
 const v=new Float32Array(2048);analyse.getFloatTimeDomainData(v);return Math.max(...v.map(Math.abs))
}
(async()=>{
 gpu=await renderer(screenCanvas,remaining=>$('ring').style.strokeDashoffset=remaining);resize();
 // Prime pipelines and render targets before the speaker starts.
 for(const t of [3,13,36,49.63,50.18,74,94,106,134,160,163,168,174]){
  gpu.draw(t*Hz);await gpu.queue.onSubmittedWorkDone()
 }
 coverStart=performance.now();paint(72.4*Hz,true);await gpu.queue.onSubmittedWorkDone();
 $('start').disabled=false;ready=true;$('ring').style.strokeDashoffset=0;document.body.classList.add('lit');$('bud').style.opacity='0';setTimeout(()=>$('bud')?.remove(),950);
 if(location.hash==='#inspect')window.demo={
  gpu,locate,start,stop,paint,score,report:()=>({shown,head,scene,running,available,anchor,ending,underruns,queueDepth,output:audio?.getOutputTimestamp?.().contextTime,meter:meter()})
 };
 requestAnimationFrame(update)
})()
