from check import *
import hashlib
with sync_playwright()as p:
 b,t,err=setup(p,1536,864)
 assert t.evaluate('document.characterSet')=='windows-1252'
 t.wait_for_timeout(2250)
 t.screenshot(path=html.parent/'GENESIS-VIII-Poster.png')
 t.click('#start')
 t.wait_for_function("demo.report().head>40000")
 t.keyboard.press("Space");t.wait_for_timeout(180)
 a=t.evaluate("demo.report()");t.wait_for_timeout(250)
 assert not a['running']and a['head']==t.evaluate("demo.report().head")
 t.keyboard.press("ArrowRight");t.wait_for_timeout(100)
 assert t.evaluate("demo.report().head")==a['head']+240000
 t.keyboard.press("4");t.wait_for_function('demo.report().scene===3&&demo.report().shown===80*48000')
 assert t.evaluate("demo.report().scene")==3
 t.keyboard.press("Shift+ArrowRight");t.wait_for_function('demo.report().scene===4&&demo.report().shown===120*48000')
 assert t.evaluate("demo.report().scene")==4
 t.keyboard.press("m");assert t.locator('#mute').get_attribute('aria-label')=='开声'
 t.keyboard.press("m")
 t.keyboard.press('f');t.wait_for_function('!!document.fullscreenElement');full=t.evaluate("!!document.fullscreenElement");t.keyboard.press('f');t.wait_for_function('!document.fullscreenElement')
 t.wait_for_timeout(250)
 qual=[]
 for width in ['1280','2560','3840','1920']:
  t.select_option('#res',width)
  t.wait_for_function('n=>demo.gpu.stats()[0]===n&&demo.report().queueDepth===0',arg=int(width));t.wait_for_timeout(100)
  r=t.evaluate('demo.gpu.stats()')
  assert r[0]==int(width)
  qual.append(r[:2])
 t.keyboard.press('Space')
 t.wait_for_function('demo.report().head>121*48000',timeout=95000)
 live=t.evaluate('demo.report()')
 print('resumed',live,err[:2],flush=True)
 assert live['meter']>0 and not live['underruns']
 t.keyboard.press('Space');t.keyboard.press('Home');t.wait_for_function('demo.report().shown===0&&demo.report().queueDepth===0')
 assert t.evaluate('demo.report().shown')==0
 t.evaluate('document.querySelector("#dock").hidden=true')
 times=[4, 12, 14, 26, 36, 38, 42, 46, 50, 58, 62.5, 74, 77, 80, 82, 86, 94, 97.5, 100, 101, 104.5, 106, 109, 116, 120, 128, 132, 134, 136, 139, 146, 148, 158, 160, 161, 163.5, 165.5, 166, 166.5, 167.2, 167.5, 168, 168.5, 169, 169.5, 170, 170.5, 171, 172.5, 173.75, 174, 175, 176.5, 178.5]
 for x in times:
  t.evaluate("x=>demo.locate(x*48000)",x)
  t.wait_for_function("x=>demo.report().shown===Math.round(x*48000)&&demo.report().queueDepth===0",arg=x,timeout=20000)
  t.wait_for_timeout(60)
  t.screenshot(path=f'image{x}.png')
 t.wait_for_timeout(100)
 Path('controls.json').write_text(json.dumps(dict(sha256=hashlib.sha256(html.read_bytes()).hexdigest(),errors=err,paused=a,resume=live,frameSizes=qual,fullscreen=full,shots=times),indent=2))
 print("done",full,qual,err[:4])
 b.close()
