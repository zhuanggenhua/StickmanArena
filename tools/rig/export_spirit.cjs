// Execute the existing Spirit build; retain its original programs, buffers and draws.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'../..'),web=path.join(root,'tools/animation/vfx-web/outputs/dragon-vfx'),out=path.join(root,'assets/presentation/fx/spirit');
const sandbox={};sandbox.window=sandbox;vm.createContext(sandbox);
const names=['spirit-volume.js','spirit-ejecta.js','spirit.js'];
for(const file of names)vm.runInContext(fs.readFileSync(path.join(web,file),'utf8'),sandbox,{filename:file});
const programs=[],blobs=[],blobMap=new Map(),buffers=new Map(),enabled=new Set();let active,vao=null,bindings={},draws=[],depthWrite=true,cull='BACK',front='CCW',blend=['ONE','ONE_MINUS_SRC_ALPHA'];
function save(data){const bytes=Buffer.from(data.buffer,data.byteOffset,data.byteLength),hash=crypto.createHash('sha256').update(bytes).digest('hex');if(!blobMap.has(hash)){blobMap.set(hash,blobs.length);blobs.push(Buffer.from(bytes));}return blobMap.get(hash);}
function uniform(location,...values){location.program.uniforms[location.name]=values.length===1?values[0]:values;}
const array=(u,a)=>uniform(u,Array.from(a));
function draw(mode,first,count,instances=1,indexed=false,type=null,offset=0){
 if(!count||!instances)return;assert.equal(mode,'TRIANGLES');
 const attributes={};for(const [slot,a] of Object.entries(vao?.attributes??{}))attributes[slot]={...a,buffer:save(buffers.get(a.buffer))};
 const element=indexed?{buffer:save(buffers.get(vao.element)),type,offset}:null;
 draws.push({program:active.id,first,count,instances,attributes,element,depthWrite,depthTest:enabled.has('DEPTH_TEST'),cull:enabled.has('CULL_FACE')?cull:null,front,blend:[...blend],uniforms:JSON.parse(JSON.stringify(active.uniforms))});
}
const gl=new Proxy({drawingBufferWidth:960,drawingBufferHeight:400,
 createVertexArray:()=>({attributes:{}}),bindVertexArray:v=>{vao=v;},createBuffer:()=>({}),
 bindBuffer:(kind,buffer)=>{bindings[kind]=buffer;if(kind==='ELEMENT_ARRAY_BUFFER'&&vao)vao.element=buffer;},
 bufferData:(kind,data)=>{assert(ArrayBuffer.isView(data));buffers.set(bindings[kind],data.slice());},
 enableVertexAttribArray:()=>{},vertexAttribPointer:(slot,size,type,normalized,stride,offset)=>{assert.equal(type,'FLOAT');assert(!normalized);vao.attributes[slot]={size,stride,offset,buffer:bindings.ARRAY_BUFFER,divisor:0};},
 vertexAttribDivisor:(slot,divisor)=>{vao.attributes[slot].divisor=divisor;},
 useProgram:p=>{active=p;},getUniformLocation:(program,name)=>({program,name}),
 uniform1f:uniform,uniform1i:uniform,uniform2f:uniform,uniform3f:uniform,uniform4f:uniform,
 uniform1fv:array,uniform2fv:array,uniform3fv:array,uniform4fv:array,uniformMatrix4fv:(u,_transpose,a)=>array(u,a),
 enable:k=>enabled.add(k),disable:k=>enabled.delete(k),depthMask:v=>{depthWrite=v;},cullFace:v=>{cull=v;},frontFace:v=>{front=v;},blendFunc:(a,b)=>{blend=[a,b];},blendFuncSeparate:(a,b)=>{blend=[a,b];},
 drawArrays:(mode,first,count)=>draw(mode,first,count),drawArraysInstanced:(mode,first,count,n)=>draw(mode,first,count,n),
 drawElements:(mode,count,type,offset)=>draw(mode,0,count,1,true,type,offset),
},{get:(o,k)=>k in o?o[k]:k===k.toUpperCase()?k:(()=>{})});
const compile=(_gl,vertex,fragment)=>{const p={id:programs.length,vertex,fragment,uniforms:{}};programs.push(p);return p;};
const effect=sandbox.DragonSpiritAnimeArena,render=effect.buildStudyEffects(gl,compile),scene={...effect.layout,flatSpirit:true};
const identity=[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],frames=[];
for(let tick=0;tick<=400;tick++){
 const time=tick/60,stage=effect.sampleFrame(time,scene);Object.assign(stage,{matrix:identity,eye:[480,200,-660],right:[1,0,0],down:[0,1,0],frontZ:660*((scene.ground+1-200)/(scene.ground+30-200)-1)});
 draws=[];render(time,stage,null,{});
 frames.push({time,ball:stage.ball,impactAge:stage.impactAge,ambience:stage.ambience,targetLight:stage.targetLight??1,run:{impactAt:stage.run.impactAt,groundAt:stage.run.groundAt,stopAt:stage.run.stopAt},draws});
}
assert(programs.length>8);assert(frames.some(f=>f.draws.length>7));
fs.mkdirSync(out,{recursive:true});let offset=0;const blocks=blobs.map(bytes=>{const item={offset,length:bytes.length};offset+=bytes.length;return item;});
fs.writeFileSync(path.join(out,'buffers.bin'),Buffer.concat(blobs));
fs.writeFileSync(path.join(out,'shaders.json'),JSON.stringify(programs.map(({vertex,fragment})=>({vertex,fragment})),null,2));
const sources=Object.fromEntries([...names,'kame-volume.js','arena-stage.js'].map(file=>['tools/animation/vfx-web/outputs/dragon-vfx/'+file,crypto.createHash('sha256').update(fs.readFileSync(path.join(web,file))).digest('hex')]));
fs.writeFileSync(path.join(out,'source.json'),JSON.stringify({source:'tools/animation/vfx-web/outputs/dragon-vfx.html?fx=spirit&arena=1&anime-burst=1',sources,rate:60,scene,timeline:effect.timeline(scene),blocks,frames}));
console.log('SPIRIT_SOURCE_OK',programs.length,'programs',frames.length,'frames',blocks.length,'unique buffers',offset,'bytes',effect.timeline(scene));
