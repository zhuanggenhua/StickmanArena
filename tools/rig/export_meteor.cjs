// Execute the current uploaded meteor build, retaining its fractured solid and shaders.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const record=require('./webgl_recorder.cjs')(),root=path.resolve(__dirname,'../..');
const relative='tools/animation/vfx-web/outputs/planet-collision/meteor.js';
let sampler,render,lighting;
const sandbox={URLSearchParams,location:{search:'?view=arena&spell=meteor'},document:{createElement:()=>({})}};
sandbox.window=sandbox;
sandbox.createDragonArenaStage=(_gl,_compile,sample,light)=>{sampler=sample;lighting=light;return {};};
sandbox.DragonBeamVolume={createStudy(canvas,factory,effects){factory(record.gl,record.compile);render=effects(record.gl,record.compile);return {draw(){}};}};
vm.createContext(sandbox);vm.runInContext(fs.readFileSync(path.join(root,relative),'utf8'),sandbox);
(async()=>{
 const effect=sandbox.MeteorSpell,scene={...effect.layout};await effect.create('arena',scene);
 const frames=[],identity=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1];
 for(let tick=0;tick<=Math.ceil(effect.duration*60);tick++){
  const time=Math.min(effect.duration,tick/60),state=sampler(time,scene);
  record.reset();render(time,{...state,matrix:identity,eye:[480,200,-660]},null,{});
  frames.push({time,state,body:effect.bodyAt(time),draws:record.draws()});
 }
 const out=path.join(root,'assets/presentation/fx/meteor');fs.mkdirSync(out,{recursive:true});
 const sources=Object.fromEntries([relative,'tools/animation/vfx-web/outputs/dragon-vfx/kame-volume.js','tools/animation/vfx-web/outputs/dragon-vfx/arena-stage.js'].map(file=>[file,crypto.createHash('sha256').update(fs.readFileSync(path.join(root,file))).digest('hex')]));
 fs.writeFileSync(path.join(out,'buffers.bin'),Buffer.concat(record.blobs));
 fs.writeFileSync(path.join(out,'shaders.json'),JSON.stringify(record.programs.map(({vertex,fragment})=>({vertex,fragment})),null,2));
 fs.writeFileSync(path.join(out,'source.json'),JSON.stringify({source:'tools/animation/vfx-web/outputs/planet-collision.html?view=arena&spell=meteor',sources,rate:60,duration:effect.duration,contact:effect.contact,arrivals:effect.arrivals,collision:effect.collision,fracture:effect.fracture,scene,lighting,blocks:record.blocks(),frames}));
 assert.equal(record.programs.length,6);assert.equal(effect.fracture.pieces,90);
 console.log('METEOR_SOURCE_OK',record.programs.length,'programs',effect.fracture.pieces,'closed cells',frames.length,'frames; contact',effect.contact,'arrivals',effect.arrivals);
})();
