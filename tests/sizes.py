"""Compare single-file sizes and decode the two compressed streams in this release."""
from pathlib import Path
import hashlib,json,sys,re,subprocess
sys.path.insert(0,str(Path.cwd()))
from verify import inspect,stream
folder=Path(sys.argv[1]) if len(sys.argv)>1 else Path('dist')
old,_,data=stream(folder/'GENESIS-VII.html')
new=inspect(folder/'GENESIS-VIII.html')
length=int(re.search(rb'unpack\(a,new Uint8Array\((\d+)\)',old).group(1))
raw=subprocess.check_output(['node','encode.cjs',str(length)],input=data)
assert len(raw)==length
n=int.from_bytes(raw[:4],'little')
assert raw[4:4+n]==Path('genesis.wasm').read_bytes()
assert n==new['wasm']
result=dict(previous=hashlib.sha256(old).hexdigest(),current=new['sha256'],before=len(old),oldStream=len(data),stream=new['compressed'],after=new['fileSize'],increase=new['fileSize']-len(old),free=64000-new['fileSize'],wasm=n)
print(result)
Path('sizes.json').write_text(json.dumps(result,indent=2))
