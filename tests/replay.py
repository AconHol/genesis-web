"""Replay at the outgoing audio clock without taking screenshots or polling."""
from check import *
import hashlib,sys
extra='--extra' in sys.argv
cases=[(22,36),(162,176),(162,176)] if extra else [(36,46),(69,79),(105,113),(162,176)]
dest='extra.json' if extra else 'replay.json'
with sync_playwright() as p:
 b=p.chromium.launch(channel='chrome',headless=True,args=['--mute-audio','--enable-gpu','--use-angle=d3d11'])
 t=b.new_page(offline=True,viewport={'width':1280,'height':720})
 errors=[]
 t.on('pageerror',lambda e:errors.append(str(e)[:250]))
 t.on('console',lambda e:errors.append(e.text[:220]) if e.type=='error'else None)
 t.goto(html.as_uri()+'#inspect')
 t.wait_for_function("window.demo||!document.getElementById('notice').hidden",timeout=60000)
 t.click('#start')
 t.wait_for_function("demo.report().head>15000")
 t.keyboard.press("Space")
 report=dict(sha256=hashlib.sha256(html.read_bytes()).hexdigest(),samples=[],browser=b.version)
 for first,end in cases:
  result=t.evaluate("""async ([first,end])=>{
    const rate=48000;
    demo.locate(rate*(first-1));await demo.start();
    let last=0,prev=-1,events=[],skew=[],back=0;
    await new Promise((resolve,reject)=>{
      const timer=setTimeout(()=>reject(Error("playback timeout")),95000);
      function measure(){
        const {shown,anchor,running,output}=demo.report();
        if(running&&anchor&&shown!==prev&&shown>=first*rate){
          let time=performance.now();
          if(last) events.push([shown/rate,time-last]);
          if(shown<prev)back++;
          skew.push(Math.abs(shown-(output*rate-anchor.frame+anchor.pos))/48);
          prev=shown;last=time;
          if(shown>=end*rate){
            clearTimeout(timer);demo.stop();resolve();return
          }
        }
        requestAnimationFrame(measure)
      }
      requestAnimationFrame(measure)
    });
    let durations=events.map(a=>a[1]).sort((a,b)=>a-b);
    skew.sort((a,b)=>a-b);
    return {first,end,regressions:back,skewP95:skew[Math.floor(.95*skew.length)],skewMax:skew.at(-1),frames:events.length,p95:durations[Math.floor(durations.length*.95)],max:durations.at(-1),long:events.filter(a=>a[1]>33.34),underruns:demo.report().underruns}
   }""",[first,end])
  report["samples"].append(result)
  print({k:v for k,v in result.items() if k!='long'},flush=True)
  Path(dest).write_text(json.dumps(report,indent=2))
 assert not errors,errors
 b.close()
