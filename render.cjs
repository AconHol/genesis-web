const fs=require("fs"),e=new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync("genesis.wasm")),{env:Math}).exports;
e.init();
const f=fs.openSync("master.f32","w"),t=performance.now();
let total=0,a;
while(a=e.render(4096)){ fs.writeSync(f,new Uint8Array(e.memory.buffer,e.pcm(),a*8));total+=a }
fs.closeSync(f);console.log(total,(performance.now()-t)/1000)
