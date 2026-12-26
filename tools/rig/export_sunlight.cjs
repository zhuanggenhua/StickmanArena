// Read the uploaded 040 implementation without rendering or changing its source.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto');
const root=path.resolve(__dirname,'../..'),dir=path.join(root,'tools/animation/vfx-web/outputs/remaining');
const out=path.join(root,'assets/presentation/fx/sunlight');fs.mkdirSync(out,{recursive:true});
const code=fs.readFileSync(path.join(dir,'sunlight.js'),'utf8'),shaders=[],groups=[];let pending=[];
const gl=new Proxy({VERTEX_SHADER:1,FRAGMENT_SHADER:2,createShader:type=>({type}),shaderSource:(s,text)=>shaders.push({type:s.type,text}),getShaderParameter:()=>true,getProgramParameter:()=>true,getUniformLocation:(_,key)=>key},{get:(o,k)=>o[k]??(()=>({}))});
const particles={emit(...row){while(row.length<11)row.push(row.length===10?1:0);if(row[5]>.001&&pending.length<256)pending.push(row.map(Math.fround));},composite(){if(pending.length)groups.push(pending);pending=[];}};
const sandbox={URLSearchParams,location:{search:'?id=040'},document:{createElement:()=>({getContext:()=>gl})},makeVfxSpriteParticles:()=>particles,window:{}};
vm.runInNewContext(code,sandbox);
const fx=sandbox.window.sunFX,ctx={canvas:{},drawImage(){},save(){},restore(){}};
const cases=[];
for(const mode of ['hit','block','miss'])for(const target of [500,680,810]){
 const s={x:270,y:330,target,mode,ctx},state=fx.state(s),samples=[];
 for(let tick=0;tick<=216;tick++){
  groups.length=0;pending=[];fx.render(s,tick/60,state);
  samples.push({time:tick/60,groups:structuredClone(groups)});
 }
 cases.push({mode,target,state,events:s.effectEvents,samples});
}
fs.writeFileSync(path.join(out,'sunlight.glsl'),shaders.find(s=>s.type===2).text);
const source={sources:Object.fromEntries(['sunlight.js','vfx-sprite-particles.js','warrior.js','art/poses.json','art/sword-ready.webp','art/sword-strike.webp'].map(p=>['tools/animation/vfx-web/outputs/remaining/'+p,crypto.createHash('sha256').update(fs.readFileSync(path.join(dir,p))).digest('hex')])),duration:3.6,rate:60,scope:'current WebGL2 040; original side-view shader and sprite particles; uploaded authored pose points adapted to original Spartan rig; no invented in-between poses',states:cases.map(({mode,target,state,events})=>({mode,target,state,events}))};
fs.writeFileSync(path.join(out,'source.json'),JSON.stringify(source));
fs.writeFileSync(path.join(root,'tools/tests/fixtures/sunlight.json'),JSON.stringify(cases));
console.log('SUNLIGHT_SOURCE_OK',cases.length,'original state/contact and 217 full particle samples each; original shader');
