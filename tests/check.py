from probe import *
import sys,time,statistics
html=Path(__file__).resolve().parent.parent/'dist'/'GENESIS-VIII.html'
def setup(p,w=1280,h=720):
 b=launch(p);t=b.new_page(offline=True,viewport={'width':w,'height':h});err=[]
 t.on('pageerror',lambda e:err.append(str(e)))
 t.on('console',lambda e:err.append(e.text[:320])if e.type=='error'else None)
 t.goto(html.as_uri()+'#inspect')
 t.wait_for_function("window.demo||!document.getElementById('notice').hidden",timeout=60000)
 if not t.evaluate('!!window.demo'):raise RuntimeError(str(err)[:400]+t.locator('#notice').inner_text()[:240])
 return b,t,err
if __name__=='__main__':
 with sync_playwright()as p:
  b,t,err=setup(p);t.screenshot(path='home.png')
  t.click('#start');t.wait_for_timeout(2800);t.screenshot(path='first.png')
  print(t.evaluate('demo.report()'),err,flush=True)
  t.keyboard.press('Space')
  for k in (32,55,108,124,165,176):
   t.evaluate("k=>demo.locate(k*48000)",k);t.wait_for_timeout(200)
   t.screenshot(path=f'play{k}.png')
  print(t.evaluate('demo.report()'),err);b.close()
