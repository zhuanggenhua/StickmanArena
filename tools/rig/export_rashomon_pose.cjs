// Execute the uploaded 05_03 summon keys against its actual shared renderer/rig.
const fs=require('node:fs/promises'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
(async()=>{
 const root=path.resolve(__dirname,'../..'),relative='tools/animation/work/spartan-28/rashomon.js',bytes=await fs.readFile(path.join(root,relative));
 const browser=await chromium.launch({headless:true,executablePath:process.argv[2]});
 try{
  const page=await browser.newPage();await page.goto('http://127.0.0.1:8766/outputs/ninja-amaterasu.html');
  await page.waitForFunction(()=>typeof document.querySelector('#timeline').oninput==='function');
  await page.evaluate(bytes.toString()+'\nwindow.__summonAt=t=>{const f=drawables(rig,summon(t),geometry);return {world:f.world,order:f.pieces.filter(o=>![11,34].includes(o.part.node)).map(o=>o.part.node)}};');
  const frames=[],orders=[];
  for(let n=0;n<=150;n++){
   const f=await page.evaluate(t=>__summonAt(t),n/60);
   frames.push(f.world.map(([a,b,c,d,x,y])=>[a,-b,c,-d,x,-y].map(v=>v*68)));orders.push(f.order);
  }
  const rig=JSON.parse(await fs.readFile(path.join(root,'assets/rigs/martial/rig.json'),'utf8'));
  assert.deepEqual(await page.evaluate(()=>rig.nodes.map(n=>n.path)),rig.paths);
  const ids=new Map(rig.parts.map((p,i)=>[p.node,i])),floats=new Float32Array(frames.flat(2));assert(floats.every(Number.isFinite));
  const sources={};for(const file of [relative,'tools/animation/work/spartan-28/rashomon-study.json','tools/animation/work/spartan-28/feet05.js','tools/animation/outputs/ninja-amaterasu.html'])sources[file]=crypto.createHash('sha256').update(await fs.readFile(path.join(root,file))).digest('hex');
  const clip={source:relative+' summon(t), original 05_03 world transforms',sources,seconds:2.5,rate:60,loop:false,frames:Buffer.from(floats.buffer).toString('base64'),orders:orders.map(row=>row.filter(n=>ids.has(n)).map(n=>ids.get(n)))};
  await fs.writeFile(path.join(root,'tools/animation/work/spartan-28/ninja-cast/rashomon.json'),JSON.stringify(clip));console.log('RASHOMON_POSE_OK',frames.length,'original summon keys; source palm contact .211');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
