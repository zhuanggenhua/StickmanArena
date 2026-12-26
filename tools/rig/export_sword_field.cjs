// Expose read-only samples from current 033, without adopting the extended swarm moves.
const fs=require('node:fs'),vm=require('node:vm'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'../..'),base='tools/animation/vfx-web/outputs/',relative=base+'sword-domain-v2/swarm.js';
const context={};context.window=context;vm.createContext(context);
let text=fs.readFileSync(path.join(root,relative),'utf8');const anchor='return {reset,clear,command,status,events,paint};';assert.equal(text.split(anchor).length,2);
text=text.replace(anchor,'return {reset,clear,command,status,events,paint,readFrame:frame,readSpecs:()=>specs,readHistories:()=>histories};');
vm.runInContext(text,context);vm.runInContext(fs.readFileSync(path.join(root,base+'sword-domain/data.js'),'utf8'),context);
const out=path.join(root,'assets/presentation/fx/sword-field');fs.mkdirSync(out,{recursive:true});
const fixtures=[];let specs;
for(const targetX of [590,660,750])for(const hit of [true,false])for(const commands of [[2],[2,4.1]]){
 const sim=context.SwordSwarm.create({casterX:320,targetX,hit,gpu:{},renewSingle:true});sim.reset({casterX:320,targetX,hit,renewSingle:true},.12);
 let command;for(const time of commands){command=sim.command('single',time,{targetX,hit});assert(command.ok);}specs=sim.readSpecs();
 const times=[.12,.4,.7,1.2,1.7,2,2.055,2.10,2.20,2.30,2.40,2.50,2.7,3,3.5,4.1,4.155,4.3,4.5,4.8,5.1,6.4];
 const frames=times.map(time=>({time,visible:sim.readFrame(time).visible.map(({s,now})=>({id:s.id,...now}))}));
 fixtures.push({caster:320,target:targetX,hit,start:.12,commands,selected:command.ids[0],histories:sim.readHistories(),events:sim.events(),frames});
}
const source=base+'sword-domain-v2/silver-flow.js',flow=fs.readFileSync(path.join(root,source),'utf8');
const fragment=flow.match(/compile\(gl\.FRAGMENT_SHADER,`([\s\S]*?)`\);/);assert(fragment);
fs.writeFileSync(path.join(out,'silver.glsl'),fragment[1]);
const image=context.swordData.art.blade;assert(image.startsWith('data:image/png;base64,'));fs.writeFileSync(path.join(out,'steel.png'),Buffer.from(image.split(',')[1],'base64'));
const sources=Object.fromEntries([relative,source,base+'sword-domain/data.js',base+'sword-domain-v2/player.js'].map(file=>[file,crypto.createHash('sha256').update(fs.readFileSync(path.join(root,file))).digest('hex')]));
fs.writeFileSync(path.join(out,'source.json'),JSON.stringify({source:base+'sword-domain.html?move=wanjian&fx=silver',sources,specs,ground:314,eye:490,caster:320,target:660,start:.12,currentDemo:[[.12,'on'],[2,'single'],[4.1,'single']],duration:6.4,scope:'Current 033 orbit and one blade per later rule turn; extended volley/drop/recall excluded.'}));
fs.writeFileSync(path.join(root,'tools/tests/fixtures/sword_field.json'),JSON.stringify(fixtures));
// Capture actual silver-flow.js GPU input, rather than duplicating its strip builder.
let arrayBuffer,drawBuffers=[];
const gl=new Proxy({createProgram:()=>({}),createShader:()=>({}),shaderSource(){},compileShader(){},getShaderParameter:()=>true,getProgramParameter:()=>true,
 getUniformLocation:(_program,name)=>name,createBuffer:()=>({}),createTexture:()=>({}),bufferData:(_kind,bytes)=>{arrayBuffer=bytes.slice();},
 drawArrays:()=>drawBuffers.push(Buffer.from(arrayBuffer.buffer,arrayBuffer.byteOffset,arrayBuffer.byteLength)),
},{get:(object,key)=>key in object?object[key]:key===key.toUpperCase()?key:(()=>{})});
context.document={createElement:()=>({width:960,height:400,getContext:()=>gl})};
vm.runInContext(flow,context);
const gpu=context.createSilverFlow({source:'steel.png'}),sim=context.SwordSwarm.create({casterX:320,targetX:660,hit:true,gpu,renewSingle:true});
sim.reset({casterX:320,targetX:660,hit:true,renewSingle:true},.12);sim.command('single',2);sim.command('single',4.1);
const ctx={save(){},restore(){},translate(){},scale(){},drawImage(){}},blocks=[],buffers=[];let offset=0;
for(const time of [.7,1.2,1.75,2.15,2.4,4.3,5.1])for(const pass of ['ground','front']){
 drawBuffers=[];sim.paint(ctx,time,{pass});assert.equal(drawBuffers.length,1);
 const buffer=Buffer.concat(drawBuffers);blocks.push({time,ground:pass==='ground',offset,length:buffer.length});offset+=buffer.length;buffers.push(buffer);
}
fs.writeFileSync(path.join(root,'tools/tests/fixtures/sword_field_emit.bin'),Buffer.concat(buffers));
fs.writeFileSync(path.join(root,'tools/tests/fixtures/sword_field_emit.json'),JSON.stringify(blocks));
console.log('SWORD_FIELD_SOURCE_OK',specs.length,'independent swords;',fixtures.length,'original current-mode cases, original steel texture and shader');
