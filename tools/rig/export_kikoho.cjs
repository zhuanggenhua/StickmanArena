// Execute the uploaded 3D emitter and retain its exact programs and draw data.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'../..'),relative='tools/animation/vfx-web/outputs/anime-trio/kikoho/effect.js',bytes=fs.readFileSync(path.join(root,relative));
const context=vm.createContext({window:{}});vm.runInContext(bytes.toString(),context);
const programs=[],buffers=new Map();let active,buffer,draws=[];
const uniform=(location,...value)=>{programs[location.program].uniforms[location.name]=value.length===1?value[0]:value;};
const array=(location,value)=>uniform(location,Array.from(value));
const gl=new Proxy({createVertexArray:()=>({}),createBuffer:()=>({}),bindBuffer:(_kind,id)=>buffer=id,
 bufferData:(_kind,data)=>buffers.set(buffer,Array.from(data)),useProgram:p=>active=p,
 getUniformLocation:(p,name)=>({program:p.id,name}),uniform1f:uniform,uniform1i:uniform,uniform2f:uniform,uniform3f:uniform,
 uniform1fv:array,uniform3fv:array,uniform4fv:array,uniformMatrix4fv:(u,_transpose,v)=>array(u,v),
 drawingBufferWidth:960,drawingBufferHeight:400,
 drawArrays:()=>draws.push({program:active.id,uniforms:JSON.parse(JSON.stringify(active.uniforms)),vertices:active.id===2?buffers.get(buffer):undefined})
},{get:(o,k)=>k in o?o[k]:(()=>{})});
const compile=(_gl,vertex,fragment)=>{const p={id:programs.length,vertex,fragment,uniforms:{}};programs.push(p);return p;};
const settings={casterX:245,targetX:749,ground:318,outcome:'hit',targetAt:()=>({x:749,ground:318,z:0})};
const effect=context.window.AnimeTrioEffects.kikoho,render=effect.create(gl,compile,settings);
const rockVertices=Array.from(buffers.values()).find(v=>v.length===72);assert(rockVertices);
const frames=[];
for(let n=0;n<=288;n++){
 const t=n/60;draws=[];render(t,{clock:t,matrix:[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],eye:[0,0,500]},null,null);
 for(const draw of draws){for(const key of ['invVP','vp','eye','resolution','sceneDepth','hasDepth'])delete draw.uniforms[key];}
 frames.push({time:t,state:effect.sample(t,settings),draws});
}
assert.equal(programs.length,4);assert.equal(frames[90].draws.filter(d=>d.program===0).length,1);
const out=path.join(root,'assets/presentation/fx/kikoho');fs.mkdirSync(out,{recursive:true});
fs.writeFileSync(path.join(out,'shaders.json'),JSON.stringify(programs.map(({vertex,fragment})=>({vertex,fragment}))));
fs.writeFileSync(path.join(out,'source.json'),JSON.stringify({source:relative,sha256:crypto.createHash('sha256').update(bytes).digest('hex'),rate:60,duration:4.8,settings:{casterX:245,targetX:749,ground:318,targetZ:0},rockVertices,frames}));
console.log('KIKOHO_SOURCE_OK',frames.length,'frames, 4 original programs, 3 pressure pulses, original debris mesh');
