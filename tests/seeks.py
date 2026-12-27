"""Verify reproducible pixels at specific audio positions after discontinuities."""
from check import *
from hashlib import sha256
from io import BytesIO
from PIL import Image,ImageChops

points=[163.5,166,167.5,169,171,174]
orders=[points,points[::-1],[169,163.5,171,166,174,167.5]]
for subset in orders:
 assert sorted(subset)==points
with sync_playwright() as p:
 b,t,err=setup(p,1536,864)
 t.click('#start')
 t.wait_for_function("demo.report().head>15000")
 t.keyboard.press("Space")
 t.wait_for_function("!demo.report().running")
 t.evaluate("document.querySelector('#dock').hidden=true")
 frames={};references={};comparisons=[]
 for order in orders:
  for second in order:
   sample=round(second*48000)
   t.evaluate("x=>demo.locate(x)",sample)
   t.wait_for_function("n=>demo.report().shown===n&&demo.report().head===n&&!demo.report().queueDepth",arg=sample,timeout=20000)
   t.evaluate("()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r(true))))")
   image=Image.open(BytesIO(t.locator('#film').screenshot(animations="disabled"))).convert('RGB')
   digest=sha256(image.tobytes()).hexdigest()
   assert any(a!=b for a,b in image.getextrema())
   frames.setdefault(sample,[]).append(digest)
   if sample in references:
    delta=ImageChops.difference(references[sample],image)
    maximum=max(hi for lo,hi in delta.getextrema())
    changed=sum(n for j,n in enumerate(delta.histogram()) if j%256)
    comparisons.append(dict(second=second,round=len(frames[sample]),maxDelta=maximum,channelsChanged=changed))
    # A few 8-bit channels can round differently. Check time exactly above,
    # and allow <=1 level in fewer than 0.01% of the rendered RGB channels.
    assert maximum<=1 and changed*10000<image.width*image.height*3,comparisons[-1]
   else:references[sample]=image
  print("Round passed",order,flush=True)
 assert len({row[0] for row in frames.values()})==len(points)
 assert not err,err
 report=dict(sha256=sha256(html.read_bytes()).hexdigest(),rounds=len(orders),frames=frames,comparisons=comparisons,dimensions=image.size,errors=err,browser=b.version)
 Path('seeks.json').write_text(json.dumps(report,indent=2))
 b.close()
