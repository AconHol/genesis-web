"""Use the real browser worklet to deinterleave the score, and compare every frame before gain."""
from check import *
import base64,hashlib
from pathlib import Path

wasm=Path('genesis.wasm').read_bytes()
music=Path('music.js').read_text(encoding='utf8')
body=music[music.index('function output()'):music.index('let audio,worker')].strip()
synth=music[music.index('function synthesis()'):music.index('function output()')].strip()
with sync_playwright() as p:
 b=p.chromium.launch(channel='chrome',headless=True,args=['--mute-audio'])
 t=b.new_page(offline=True)
 t.goto(Path("shell.html").resolve().as_uri())
 result=t.evaluate("""async ([code,source,worker])=>{
  const n=8640000, rate=48000;
  const module=await WebAssembly.compile(Uint8Array.from(atob(code),c=>c.charCodeAt(0)));
  const audio=new OfflineAudioContext(2,n+rate,rate);
  await audio.audioWorklet.addModule('data:text/javascript;charset=utf-8,'+encodeURIComponent('('+source+')()'));
  const worklet=new AudioWorkletNode(audio,'genesis',{numberOfInputs:0,numberOfOutputs:1,outputChannelCount:[2]});
  worklet.connect(audio.destination);
  const messages=[];
  const done=new Promise((res,rej)=>{
   worklet.onprocessorerror=()=>rej(Error('worklet'));
   worklet.port.onmessage=e=>{messages.push(e.data);if(e.data.state==='end')res()};
  });
  let packets=0;
  const url=URL.createObjectURL(new Blob(['('+worker+')()'],{type:'text/javascript'}));
  await new Promise((res,rej)=>{
   const w=new Worker(url);
   w.onerror=e=>rej(Error(e.message));
   w.onmessage=({data})=>{
    packets++;worklet.port.postMessage(data,[data.block.buffer]);
    if(data.generated===n)res();
   };
   w.postMessage({code:module,until:n});
  });
  URL.revokeObjectURL(url);
  worklet.port.postMessage({play:true,id:1,pos:0});
  const buffer=await audio.startRendering();
  await Promise.race([done,new Promise((_,rej)=>setTimeout(()=>rej(Error('missing end')),3000))]);
  let pcm=new Float32Array(n*2),off=messages[0].frame;
  for(let ch=0;ch<2;ch++){
   const channel=buffer.getChannelData(ch);
   for(let i=0;i<n;i++)pcm[2*i+ch]=channel[off+i];
  }
  const pcmHash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',pcm)),x=>x.toString(16).padStart(2,'0')).join('');
  return {packets,pcmHash,messages,rate};
 }""",[base64.b64encode(wasm).decode(),body,synth])
 result.update(browser=b.version,wasm=hashlib.sha256(wasm).hexdigest())
 b.close()
 print(result,flush=True)
 first,last=result['messages']
 assert first['state']=='start' and last['state']=='end'
 assert first['pos']==0 and last['pos']==last['frame']-first['frame']==8640000
 assert result['pcmHash']==hashlib.sha256(Path('master.f32').read_bytes()).hexdigest()
 Path('worklet.json').write_text(json.dumps(result,indent=2))
