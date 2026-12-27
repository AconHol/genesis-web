const fs=require('fs'),assert=require('node:assert/strict');
const score=new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync("genesis.wasm")),{env:Math}).exports;
score.init();
const camera=new Function('score',fs.readFileSync('stage.js','utf8')+';return camera')(score);
const counts=[0,0,0,0,0,0];
let kick=0,snare=0,plucks=0,lead=0;
for(let n=0;n<=10800;n++){
 let s=n*800, c=camera(s,1920,900,1,false);
 assert(c.every(Number.isFinite));counts[c[36]]++;
 for(let k of [16,20,24])assert(Math.abs(Math.hypot(...c.slice(k,k+3))-1)<1e-5)
}
for(let k=0;k<1440;k++){
 const s=k*6000,i=k&15;
 const delays=[0,i?(i===4?309:196):0,i?((i&2?346:79)+k*37%151):0,i?((i&1?438:183)+k*19%223):0];
 for(const [m,j] of [1,2,60,61].entries()){
  const sample=s+delays[m];
  const cue=n=>camera(n,1920,900,1,false)[j];
  if(cue(sample)===1){
   if(sample)assert(cue(sample-1)<.996);
   if(j===1){kick++;assert(k%4===0||k===1191||k===1202)}
   if(j===2){snare++;assert(k%8===4)}
   if(j===60)plucks++;
   if(j===61)lead++;
  }
 }
}
for(let i of [20,50,80,120,160]){
 const s=i*48000;assert(camera(s-1,1920,900,1,false)[36]===camera(s,1920,900,1,false)[36]-1)
}
assert.deepEqual([kick,snare,plucks,lead],[204,101,281,162]);
console.log({counts,kick,snare,plucks,lead})
