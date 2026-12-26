// Execute the uploaded 003 WebGL volume; preserve source mesh IDs and fields.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const record=require('./webgl_recorder.cjs')({triangleStrip:true,byteTextures:true});
const root=path.resolve(__dirname,'../..'),base='tools/animation/vfx-web/outputs/remaining/',out=path.join(root,'assets/presentation/fx/charge-web');
const sandbox={URLSearchParams,location:{search:'?chargeStyle=volume'},document:{createElement(){return {getContext(){return record.gl;}};}}};sandbox.window=sandbox;vm.createContext(sandbox);
for(const file of ['charge-fx.js','charge-volume.js'])vm.runInContext(fs.readFileSync(path.join(root,base+file),'utf8'),sandbox,{filename:file});
const frames=[];const ctx={drawImage(){}};
for(let tick=0;tick<=186;tick++){
 const time=tick/60;record.reset();
 sandbox.chargeFX.render(ctx,time,270,330,680,{source:base+'art/'+(time>.55&&time<2.2?'seal':'idle')+'.webp'},{source:base+'art/idle.webp'});
 const draws=record.draws().filter(d=>d.uniforms.layer!==undefined&&d.uniforms.actor===undefined);
 frames.push({time,draws});
}
assert.equal(record.programs.length,4);assert(frames.some(f=>f.draws.length>=8));
fs.mkdirSync(out,{recursive:true});fs.writeFileSync(path.join(out,'buffers.bin'),Buffer.concat(record.blobs));
fs.writeFileSync(path.join(out,'shaders.json'),JSON.stringify(record.programs.map(({vertex,fragment})=>({vertex,fragment})),null,2));
const sources=Object.fromEntries(['common.js','player.js','charge-fx.js','charge-volume.js','art/poses.json','art/seal.webp','art/idle.webp'].map(file=>[base+file,crypto.createHash('sha256').update(fs.readFileSync(path.join(root,base+file))).digest('hex')]));
fs.writeFileSync(path.join(out,'source.json'),JSON.stringify({id:'003',source:base+'../remaining.html?id=003&chargeStyle=volume',sources,rate:60,events:sandbox.chargeFX.events,blocks:record.blocks(),frames,scope:'Original 80 surface strips, 58 sparks and 5/28/18 source pressure strips in two source halves; actor plane is supplied by the original target rig.'}));
console.log('CHARGE_VOLUME_SOURCE_OK',record.programs.length,'programs',frames.length,'frames',record.blobs.length,'field/image blocks',sandbox.chargeFX.events);
