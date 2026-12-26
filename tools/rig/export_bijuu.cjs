// Original 142 programs, 48-cubed noise, uploaded Kurama art and numerical emitters.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const record=require('./webgl_recorder.cjs')();
const root=path.resolve(__dirname,'../..'),relative='tools/animation/vfx-web/outputs/anime-trio/bijuu/effect.js',art='tools/animation/vfx-web/outputs/anime-trio/bijuu/art/kurama-side-v1.png';
const sandbox={};sandbox.window=sandbox;vm.createContext(sandbox);vm.runInContext(fs.readFileSync(path.join(root,relative),'utf8'),sandbox);
const effect=sandbox.AnimeTrioEffects.bijuu,settings={casterX:245,targetX:749,ground:318,outcome:'hit',targetAt:()=>({x:749,ground:318,z:0}),artwork:{'kurama-side-v1':{source:art}}};
const render=effect.create(record.gl,record.compile,settings),identity=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],frames=[];
for(let tick=0;tick<=351;tick++){
 const time=tick/60,state=effect.sample(time,settings),stage={...state,matrix:identity,eye:[480,200,-660]};
 record.reset();render(time,stage,null,{});
 const draws=record.draws();
 for(const draw of draws)if(draw.program===2){const anchor=draw.uniforms.anchor,f=state.bijuu;
  draw.role=anchor.every((v,i)=>Math.abs(v-f.shotMouth[i])<.00001)?'launch':anchor.every((v,i)=>Math.abs(v-f.ball[i])<.00001)?'trail':'pressure';
 }
 frames.push({time,state,draws});
}
const out=path.join(root,'assets/presentation/fx/bijuu');fs.mkdirSync(out,{recursive:true});
const sources=Object.fromEntries([relative,art,'tools/animation/vfx-web/outputs/dragon-vfx/kame-volume.js','tools/animation/vfx-web/outputs/dragon-vfx/arena-stage.js'].map(file=>[file,crypto.createHash('sha256').update(fs.readFileSync(path.join(root,file))).digest('hex')]));
fs.writeFileSync(path.join(out,'buffers.bin'),Buffer.concat(record.blobs));
fs.writeFileSync(path.join(out,'shaders.json'),JSON.stringify(record.programs.map(({vertex,fragment})=>({vertex,fragment})),null,2));
fs.copyFileSync(path.join(root,art),path.join(out,'kurama-side-v1.png'));
fs.writeFileSync(path.join(out,'source.json'),JSON.stringify({source:'tools/animation/vfx-web/outputs/anime-trio.html?fx=bijuu&view=arena',sources,rate:60,duration:effect.duration,settings:{casterX:245,targetX:749,ground:318,targetZ:0,outcome:'hit'},blocks:record.blocks(),frames}));
assert.equal(record.programs.length,4);
console.log('BIJUU_SOURCE_OK',record.programs.length,'programs',frames.length,'frames',record.blobs.length,'buffers, original noise/art');
