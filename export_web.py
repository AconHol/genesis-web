"""Build a UTF-8 entry point for HTTP servers that set a fixed charset."""
import hashlib
import sys
from pathlib import Path

from verify import inspect, stream

root = Path(__file__).resolve().parent
player = root / "dist" / "GENESIS-VIII.html"
target = Path(sys.argv[1]) if len(sys.argv) > 1 else root / "web"
info = inspect(player)
html, _, packed = stream(player)
# Reuse the original startup animation and arithmetic decoder. Only the
# transfer encoding changes. The reconstructed WASM, UI and WGSL are identical.
doc = html.decode("windows-1252")
start = doc.index("if(document.characterSet")
end = doc.index("function unpack(", start)
name = "genesis-" + hashlib.sha256(packed).hexdigest()[:16] + ".bin"
loader = f"""const response=await fetch('./{name}');
if(!response.ok)throw Error('作品加载失败，请刷新后重试。');
const a=new Uint8Array(await response.arrayBuffer());
if(a.length!=={len(packed)})throw Error('数据不完整，请刷新后重试。');
"""
utf8 = (doc[:start].replace("charset=windows-1252", "charset=utf-8") + loader + doc[end:]).encode()
assert len(packed) == info["compressed"] and len(utf8) + len(packed) <= 64000
target.mkdir(exist_ok=True, parents=True)
(target / name).write_bytes(packed)
(target / "index.html").write_bytes(utf8)
print(name, len(packed), "bytes +", len(utf8), "bytes of HTML")
