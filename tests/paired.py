"""Replay the same 13 edit windows in the two packaged files."""
from check import *
import check
import hashlib
def measure(t,frame_count,order):
 return t.evaluate("""async ([count,back])=>{
 const gpu=demo.gpu;
 const times=[36,46,50,80,94,100,106,120,128,132,136,146,160,38,77,109,163.5,166,168,169,171,173,174];
 const result={};
 for(const c of back?times.reverse():times){
  const start=c*48000-count*400;
  gpu.draw(start-800);await gpu.queue.onSubmittedWorkDone();
  const now=performance.now();
  for(let i=0;i<count;i++){
   gpu.draw(start+800*i);
   if(i%4===3)await gpu.queue.onSubmittedWorkDone();
  }
  result[c]=(performance.now()-now)/count
 }
 return result
 }""",[frame_count,order])
with sync_playwright() as p:
 samples={'VII':[],'VIII':[]}
 for label in ['VII','VIII','VIII','VII']:
  check.html=html.with_name('GENESIS-'+label+'.html')
  b,t,err=setup(p)
  t.evaluate("""()=>{window.requestAnimationFrame=()=>{} }""")
  t.wait_for_timeout(200)
  assert t.evaluate("demo.gpu.stats().slice(0,2)")==[1920,900]
  measure(t,4,False)
  for rev in [False,True]:samples[label].append(measure(t,48,rev))
  assert not err,err
  print(label,flush=True)
  b.close()
 def summary(a):
  d={k:round(statistics.median(row[k]for row in a),3) for k in a[0]}
  return dict(mean=round(statistics.mean(d[str(k)] for k in [36,46,50,80,94,100,106,120,128,132,136,146,160]),3),windows=d)
 report={k:summary(v) for k,v in samples.items()}
 print(report)
 for k in samples:
  report[k].update(samples=samples[k],sha256=hashlib.sha256(html.with_name('GENESIS-'+k+'.html').read_bytes()).hexdigest())
 Path('paired.json').write_text(json.dumps(report,indent=2))
