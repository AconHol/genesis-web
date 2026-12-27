const fs=require('fs');
const code=fs.readFileSync('codec.js','utf8');
let d=fs.readFileSync(0),stream=[];
function run(skip){
 return new Function(code.split(/\r?\n/).filter(s=>!s.endsWith('// '+skip)).join('\n')+';return unpack')();
}
if(process.argv[2]){process.stdout.write(Buffer.from(run('E')(d,new Uint8Array(+process.argv[2]))));process.exit(0)}
run('D')(stream,Buffer.from(d));
if(!Buffer.from(run('E')(stream,new Uint8Array(d.length))).equals(d))throw Error('roundtrip');
process.stdout.write(Buffer.from(stream));
