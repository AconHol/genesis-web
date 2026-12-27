from pathlib import Path
import sys,subprocess,json,hashlib
root=Path(__file__).resolve().parent
out=root/'dist'
if len(sys.argv)>1:out=Path(sys.argv[1]).resolve()
out.mkdir(parents=True,exist_ok=True)
if '--pack' not in sys.argv:
 zig=sys.argv[2] if len(sys.argv)>2 else 'zig'
 subprocess.run([zig,'cc','-O3','-target','wasm32-freestanding','-ffp-contract=off','-nostdlib','-fno-rtti','-fno-exceptions','-Wl,--no-entry','-Wl,--export-memory','-Wl,-z,stack-size=16384','-s','genesis.cpp','-o','genesis.wasm'],cwd=root,check=True)
wasm=(root/'genesis.wasm').read_bytes()
print('wasm',len(wasm))
if not (root/'shell.html').exists():sys.exit(0)
def read(n):return (root/n).read_text(encoding='utf8')
def clean(s):return '\n'.join(t.split('//')[0].strip() for t in s.splitlines() if t.strip())
shaders=clean('\n'.join(read(s+'.wgsl')for s in ['common','cosmos','matter','city','landmarks','valley','post']))
js='const WGSL='+json.dumps(shaders)+';\n'+read('music.js')+'\n'+read('stage.js')+'\n'+read('landmarks.js')+'\n'+read('gpu.js')+'\n'+read('main.js')
js=clean(js)
ui=read('shell.html').strip()
raw=len(wasm).to_bytes(4,'little')+wasm+ui.encode()+b'\0'+js.encode()
payload=subprocess.check_output(['node','encode.cjs'],input=raw,cwd=root)
codec=clean('\n'.join(s for s in read('codec.js').splitlines()if not s.endswith('// E')))
# 216^4 > 2^31. The bootstrap and its two string literals use a single-byte
# encoding. Exclude CR/LF, script delimiters and undefined CP1252 characters.
abc=bytes([9]+[x for x in range(32,256) if x not in (39,60,92,127,129,141,143,144,157)])
assert len(abc)==216 and len(set(abc.decode('cp1252')))==216
def encode(data):
 buf=bits=0
 for value in data:
  buf|=value<<bits;bits+=8
  if bits>=31:
   yield buf&2147483647
   buf>>=31;bits-=31
 if bits:yield buf
blob=bytes(abc[v//d%216] for v in encode(payload) for d in (216**3,216**2,216,1))
boot=read('boot.html').replace('%%CODE%%',codec).replace('%%RAW%%',str(len(raw))).replace('%%SIZE%%',str(len(payload))).encode('cp1252','xmlcharrefreplace')
data=boot.replace(b'%%ABC%%',abc).replace(b'%%BLOB%%',blob)
print(len(data),'bytes',hashlib.sha256(data).hexdigest())
assert len(data)<=64000,len(data)
(out/'GENESIS-VIII.html').write_bytes(data)
