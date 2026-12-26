// Execute the uploaded renderer's real noise, emitters and GLSL without redraw.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto');
const root=path.resolve(__dirname,'../..'),base=path.join(root,'tools/animation/vfx-web/outputs/amaterasu');
const out=path.join(root,'assets/presentation/fx/amaterasu');fs.mkdirSync(out,{recursive:true});
const sources={};const read=name=>{const b=fs.readFileSync(path.join(base,name));sources[name]=crypto.createHash('sha256').update(b).digest('hex');return b.toString()};
const context=vm.createContext({window:{},console});
vm.runInContext(read('model.js'),context);vm.runInContext(read('volume-noise.js'),context);
context.createAmaterasuVolumeNoise=context.window.createAmaterasuVolumeNoise;
vm.runInContext(read('effect-volume.js').replace('window.AmaterasuVolumeEffect={create};','window.__build=build;window.AmaterasuVolumeEffect={create};'),context);
const shaders=[],uniforms={},calls=[];let noise;
const gl=new Proxy({createTexture:()=>({}),createVertexArray:()=>({}),getUniformLocation:(_p,n)=>n,
 texImage3D:(...args)=>{noise=Buffer.from(args.at(-1));},uniform1f:(n,v)=>{uniforms[n]=v},
 uniform4fv:(n,v)=>{uniforms[n]=Array.from(v)},uniform3fv:(n,v)=>{uniforms[n]=Array.from(v)},
 drawArrays:()=>{calls.push({...uniforms})}}, {get:(obj,key)=>key in obj?obj[key]:()=>{}});
const program=(_gl,vertex,fragment)=>{const id=shaders.length;shaders.push({vertex,fragment});return id};
const model=context.window.AmaterasuModel,track=model.createTrack(0),cast=model.createCast({targetAt:t=>track.at(t)});
const draw=context.window.__build(gl,program,t=>cast.sample(t));
const frames=[];
for(let tick=0;tick<=276;tick++){
 const t=tick/60,s=cast.sample(t);calls.length=0;
 draw(t,{clock:t,matrix:new Array(16).fill(0).map((_,i)=>+(i%5===0)),eye:[0,0,500]},null,{});
 frames.push({time:t,age:Math.max(0,s.age),power:s.power,residue:s.residue,exit:s.exit,
  roots:uniforms['roots[0]']||new Array(96).fill(0),forms:uniforms['forms[0]']||new Array(96).fill(0)});
}
if(noise?.length!==64**3||shaders.length!==2)throw Error('Uploaded renderer contract changed');
fs.writeFileSync(path.join(out,'noise.bin'),noise);
fs.writeFileSync(path.join(out,'shaders.json'),JSON.stringify(shaders));
fs.writeFileSync(path.join(out,'source.json'),JSON.stringify({source_entry:'vfx-web/outputs/amaterasu.html?view=arena',version:'attached black fire, actual default AmaterasuVolumeEffect',sources,rate:60,duration:model.duration,ignite:.72,release:2.65,noise_size:64,frames},null,2));
console.log('AMATERASU_SOURCE_OK',frames.length,noise.length,'2 real GLSL programs');
