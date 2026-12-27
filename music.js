// On demand generation. A block is never scheduled until its PCM is available.
const Hz=48000, duration=180, total=duration*Hz;
function synthesis(){
 let e,pcm,generated=0,goal=0,pending=false;
 function pump(){
  pending=false;
  if(!e||generated>=goal)return;
  const t=performance.now();
  do{
   const length=e.render(4096);
   if(!length)throw Error('Unexpected end of synthesis');
   let block=pcm.slice(0,2*length);generated+=length;
   postMessage({block,generated},[block.buffer]);
   if(generated===8640000){close();return}
  }while(generated<goal&&performance.now()-t<22);
  if(generated<goal){pending=true;setTimeout(pump,0)}
 }
 onmessage=({data:d})=>{
  if(d.code){
   e=new WebAssembly.Instance(d.code,{env:Math}).exports;
   e.init();pcm=new Float32Array(e.memory.buffer,e.pcm(),8192)
  }
  if('until'in d)goal=d.until;
  if(!pending)pump();
 }
}
function output(){
 class Source extends AudioWorkletProcessor {
  constructor(){
   super();
   this.audio=new Float32Array(17280000);this.count=0;this.running=false;
   this.port.onmessage=({data:d})=>{
    if(d.block){
     if(d.generated!==this.count+d.block.length/2)throw Error('Non-contiguous PCM');
     this.audio.set(d.block,this.count*2);this.count=d.generated;
    }
    if(d.pause)this.running=false;
    if(d.play){
     this.id=d.id;this.pos=d.pos;this.started=false;this.running=true;
    }
   }
  }
  signal(state,i=0){this.port.postMessage({state,id:this.id,frame:currentFrame+i,pos:this.pos})}
  process(_,outs){
   if(!this.running)return true;
   const [l,r]=outs[0],end=this.count,all=8640000;
   if(!this.started){
    if(end<Math.min(this.pos+16384,all))return true;
    this.signal('start');this.started=true;
   }
   let i=0;
   for(;i<l.length&&this.pos<end;i++,this.pos++){let j=this.pos*2;l[i]=this.audio[j];r[i]=this.audio[j+1]}
   if(this.pos===all){this.signal('end',i);this.running=false}
   else if(i<l.length){this.started=false;this.signal('buffer',i)}
   return true
  }
 }
 registerProcessor('genesis',Source)
}
let audio,worker,voice,gain,analyse,available=0,wanted=0,id=0,anchor=null,ending=false,underruns=0;
let running=false,head=0,muted=false;
function updateVolume(){
 if(gain)gain.gain.setTargetAtTime(muted?0:Number($('volume').value)/100,audio.currentTime,.013);
 $('mute').classList.toggle('off',muted);
 $('mute').setAttribute('aria-label',muted?'开声':'静音')
}
async function setupSound(){
 if(voice){await audio.resume();return}
 audio=new AudioContext({sampleRate:Hz,latencyHint:'interactive'});
 if(audio.sampleRate!==Hz)throw Error('请允许浏览器使用 48 kHz 音频。');
 const resume=audio.resume();
 await audio.audioWorklet.addModule('data:text/javascript;charset=utf-8,'+encodeURIComponent('('+output.toString()+')()'));
 await resume;
 voice=new AudioWorkletNode(audio,'genesis',{numberOfInputs:0,numberOfOutputs:1,outputChannelCount:[2]});
 analyse=audio.createAnalyser();gain=audio.createGain();updateVolume();voice.connect(analyse).connect(gain).connect(audio.destination);
 voice.onprocessorerror=()=>failure(Error('AudioWorklet 播放中断'));
 voice.port.onmessage=({data:d})=>{
  if(!running||d.id!==id)return;
  if(d.state==='end'){ending=true;return}
  if(d.state==='buffer'){head=d.pos;anchor=null;underruns++;return}
  anchor=d;message('')
 };
 const blob=URL.createObjectURL(new Blob(['('+synthesis.toString()+')()'],{type:'text/javascript'}));
 worker=new Worker(blob);URL.revokeObjectURL(blob);
 worker.onerror=ev=>failure(Error(ev.message));
 worker.onmessage=({data:d})=>{
  available=d.generated;voice.port.postMessage(d,[d.block.buffer]);
  if(running&&!anchor&&head>available)message('正在合成　'+Math.floor(100*available/head)+'%')
 };
 worker.postMessage({code:moduleW})
}
function supply(){
 if(!running||available===total)return;
 const n=Math.min(total,Math.ceil(head)+Hz*2);
 if(n-wanted>=Hz*.33||n===total&&wanted<total){wanted=n;worker.postMessage({until:n})}
}
function outputSample(){
 if(!running||!anchor)return head;
 let o=audio.getOutputTimestamp?.();
 const t=o&&o.contextTime>0?Math.min(audio.currentTime,o.contextTime+Math.max(0,performance.now()-o.performanceTime)*.001):Math.max(0,audio.currentTime-(audio.outputLatency||.025));
 return Math.floor(Math.max(head,Math.min(total,available,anchor.pos+Math.max(0,t*Hz-anchor.frame))))
}
function locate(at){
 gpu.reset();
 head=Math.max(0,Math.min(total,Math.round(at)));anchor=null;id++;ending=false;dirty=true;
 if(running){voice.port.postMessage({play:true,id,pos:head});supply();if(available<head)message('正在合成…')}
 else message('')
}
function stop(){
 if(!running)return;
 head=outputSample();running=false;anchor=null;id++;
 voice.port.postMessage({pause:true});dirty=true;message('');
 controls()
}
