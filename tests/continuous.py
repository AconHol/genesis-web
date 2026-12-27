from check import *
import hashlib,sys
base='--old' in sys.argv
if base:html=html.with_name('GENESIS-VII.html')
prefix='base-' if base else ''
with sync_playwright() as p:
 b=p.chromium.launch(channel='chrome',headless=True,args=['--mute-audio','--enable-gpu','--use-angle=d3d11'])
 t=b.new_page(offline=True,viewport={'width':1280,'height':720})
 errors=[]
 t.on('pageerror',lambda e:errors.append(str(e)[:250]))
 t.on('console',lambda e:errors.append(e.text[:220]) if e.type=='error'else None)
 t.add_init_script("""window.count=0;window.pcmHash='';window.Worker=class extends Worker{
 constructor(...a){super(...a);
 const data=new Float32Array(17280000);
 this.addEventListener('message',async({data:d})=>{
 if(!d.block)return;
 data.set(d.block,count*2);count+=d.block.length/2;
 if(count===8640000)window.pcmHash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',data)),x=>x.toString(16).padStart(2,'0')).join('');
 })
 }}""")
 t.goto(html.as_uri()+'#inspect')
 t.wait_for_function("window.demo||!document.getElementById('notice').hidden",timeout=60000)
 if errors:print(errors[:3]);raise Exception('browser error')
 t.evaluate("""()=>{window.records=[];window.lastTime=0;function log(){
  const {shown,scene,output,running,anchor,head,meter}=demo.report();
  if(running&&anchor){
    let wall=performance.now();
    if(lastTime&&shown!==records.at(-1)?.[0]){
     records.push([shown,scene,wall-lastTime,(shown-(output*48000-anchor.frame+anchor.pos))/48,meter,head]);lastTime=wall
    }else if(!lastTime)lastTime=wall
  }
  requestAnimationFrame(log)
 }requestAnimationFrame(log)}""")
 t.click('#start')
 start=time.monotonic()
 while time.monotonic()-start<205:
  t.wait_for_timeout(2500)
  s=t.evaluate('demo.report()')
  Path(prefix+'live.json').write_text(json.dumps(s))
  if errors or not s["running"]:break
 print('end',s,errors[:2])
 results=t.evaluate("""()=>{
 const metrics=(a)=>{a.sort((x,y)=>x-y);return [a[0],a[Math.floor(a.length*.5)],a[Math.floor(a.length*.95)],a[a.length-1]]};
 const acts=Array.from({length:6},(_,j)=>{
 const v=records.filter(x=>x[1]===j);
 return {count:v.length,first:v[0]?.[0],last:v.at(-1)?.[0],audioPeak:Math.max(...v.map(x=>x[4])),frameIntervalsMs:metrics(v.map(x=>x[2]))}
 });
 const marks=[36,46,50,80,94,100,106,120,128,132,136,146,160];
 const windows=marks.map(t=>{
  const hits=records.filter(x=>Math.abs(x[0]/48000-t)<=.65)
  return {t,count:hits.length,over33:hits.filter(x=>x[2]>33.34).length,ms:metrics(hits.map(x=>x[2]))}
 });
 const cuts=records.filter(x=>marks.some(t=>Math.abs(x[0]/48000-t)<=.65));
 const sample=(v)=>({n:v.length,ms:metrics(v.map(x=>x[2])),over33:v.filter(x=>x[2]>33.34).length,over50:v.filter(x=>x[2]>50).length});
 const worst=records.slice().sort((a,b)=>b[2]-a[2]).slice(0,18).map(x=>[Math.round(x[0]/48)*.001,x[2]]);
 return {windows,worst,cuts:sample(cuts),all:sample(records),acts,pcmHash,count,skewMs:metrics(records.map(x=>x[3])),absoluteSkewMs:metrics(records.map(x=>Math.abs(x[3]))),regressions:records.filter((x,i)=>i&&x[0]<records[i-1][0]).length,frameIntervalsMs:metrics(records.map(x=>x[2])),totalFrames:records.length,stats:demo.gpu.stats()}
 }""")
 results.update(end=s,errors=errors,browser=b.version,sha256=hashlib.sha256(html.read_bytes()).hexdigest())
 Path(prefix+'continuous.json').write_text(json.dumps(results,indent=2))
 print(results["totalFrames"],results['absoluteSkewMs'],results['frameIntervalsMs'],results['pcmHash'])
 b.close()
