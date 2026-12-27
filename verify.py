"""Verify the packaged single file and the shared Node.js decoder."""
from pathlib import Path
import subprocess,hashlib,re,struct,sys,json

def stream(html):
    page=Path(html).read_bytes()
    abc,blob,count=re.search(rb"const map='([^']+)',src='([^']+)',a=new Uint8Array\((\d+)\)",page).groups()
    assert len(blob)%4==0 and len(page)<=64000 and len(set(abc.decode('cp1252')))==216
    word=bits=0
    data=bytearray()
    for off in range(0,len(blob),4):
        v=0
        for k in blob[off:off+4]:v=v*216+abc.index(k)
        assert v<2**31
        word|=v<<bits
        bits+=31
        while bits>=8:
            data.append(word&255)
            word>>=8
            bits-=8
    count=int(count)
    assert len(data)>=count and not any(data[count:]) and word==0
    return page,blob,data[:count]

def inspect(html):
    root=Path(__file__).resolve().parent
    page,blob,data=stream(html)
    count=len(data)
    length=int(re.search(rb'unpack\(a,new Uint8Array\((\d+)\)',page).group(1))
    raw=subprocess.check_output(['node','encode.cjs',str(length)],cwd=root,input=data[:count])
    n=struct.unpack('<I',raw[:4])[0]
    assert raw[4:n+4]==(root/'genesis.wasm').read_bytes()
    ui,program=raw[4+n:].split(b'\0')
    assert ui==(root/'shell.html').read_bytes().strip().replace(b'\r\n',b'\n')
    def read(name):return (root/name).read_text(encoding='utf8')
    def strip_lines(s):return '\n'.join(t.partition('//')[0].strip() for t in s.splitlines() if t.strip())
    shaders=strip_lines('\n'.join(read(f+'.wgsl') for f in ['common','cosmos','matter','city','landmarks','valley','post']))
    expected='const WGSL='+json.dumps(shaders)+';\n'+'\n'.join(read(f+'.js') for f in ['music','stage','landmarks','gpu','main'])
    assert program==strip_lines(expected).encode(), 'program mismatch'
    for token in [b'@fragment fn illumination(',b'@vertex fn terrain(',b'fn valleyFade(',b'@vertex fn hull(',b'@vertex fn wing(',b'@vertex fn prop(',b'@vertex fn nature(',b'@vertex fn boulder(',b'@vertex fn prism(',b'@vertex fn relay(',b'@fragment fn alloy(',b'@vertex fn oracle(',b'new AudioWorkletNode(']:
        assert token in program
    digest=hashlib.sha256(page).hexdigest()
    manifest=root/'SHA256SUMS.txt'
    if manifest.exists():
        assert digest+'  dist/GENESIS-VIII.html' in manifest.read_text(encoding='utf8').splitlines()
    return dict(fileSize=len(page),bootstrap=len(page)-len(blob),encoded=len(blob),compressed=count,wasm=n,interface=len(ui),code=len(program),headers=5,sha256=digest)

if __name__=='__main__':
    print(inspect(sys.argv[1] if len(sys.argv)>1 else 'dist/GENESIS-VIII.html'))
