from probe import *
with sync_playwright() as p:
 b=launch(p)
 page=b.new_page(offline=True)
 page.goto(Path('shell.html').resolve().as_uri())
 source='\n'.join(Path(k+'.wgsl').read_text(encoding='utf8')for k in ['common','cosmos','matter','city','landmarks','valley','post'])
 msgs=page.evaluate("""async s=>{const a=await navigator.gpu.requestAdapter();const d=await a.requestDevice();const m=d.createShaderModule({code:s});return (await m.getCompilationInfo()).messages.map(x=>[x.lineNum,x.message])}""",source)
 for k,m in msgs[:10]:print(k,m,source.splitlines()[k-1][:100])
 print(len(msgs));b.close()
 assert not msgs,msgs[:3]
