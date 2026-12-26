// Samples the original emitter's numerical instances; no image generation.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'../..'),relative='tools/animation/vfx-web/outputs/remaining/flight.js',source=fs.readFileSync(path.join(root,relative),'utf8');
const frames=[],context={location:{search:'?id=122'},URLSearchParams,window:{}};
let emitted=[];const air={layer:'',emit(...args){while(args.length<11)args.push(args.length===10?1:0);emitted.push({layer:this.layer,state:args});},composite(){}};
context.window.makeVfxSpriteParticles=()=>air;
let code=source.replace('  function gust(ctx,x,foot,age,front){','  function gust(ctx,x,foot,age,front){\n    air.layer=front?"front":"back";').replace('  function skim(ctx,x,y,age){','  function skim(ctx,x,y,age){\n    air.layer="skim";');
vm.createContext(context);vm.runInContext(code,context);const fx=context.window.flightFX;fx.hidden.add('shadow');
for(let n=0;n<=240;n++){
 emitted=[];let foot=318;fx.draw({ctx:{},x:270,y:318,target:680},n/60,{},value=>foot=value,()=>{});
 frames.push({time:n/60,height:318-foot,particles:emitted});
}
assert.equal(frames[0].height,0);assert(frames[75].height>88);assert(frames.slice(76).every(f=>f.particles.length===0));
const out=path.join(root,'assets/presentation/fx/flight');fs.mkdirSync(out,{recursive:true});
const data={source:relative,sha256:crypto.createHash('sha256').update(source).digest('hex'),rate:60,frames,scope:'Original skim/back/front emitters and height; existing native WuKong action is a placeholder.'};
fs.writeFileSync(path.join(out,'source.json'),JSON.stringify(data));console.log('FLIGHT_SOURCE_OK',frames.length,'frames; max particles',Math.max(...frames.map(f=>f.particles.length)));
