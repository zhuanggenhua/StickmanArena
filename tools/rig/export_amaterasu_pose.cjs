// Pose-only transfer from the uploaded executable V7 page onto its original rig.
const fs=require('node:fs/promises'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
(async()=>{
 const root=path.resolve(__dirname,'../..'),sourcePath='tools/animation/outputs/ninja-amaterasu.html';
 const bytes=await fs.readFile(path.join(root,sourcePath)),source=bytes.toString('utf8');
 const matches=[...source.matchAll(/  const f=drawables[^\n]+;\n/g)];assert.equal(matches.length,1);
 const anchor=matches[0][0],capture='return {world:f.world,order:f.pieces.filter(o=>![11,34].includes(o.part.node)).map(o=>o.part.node)};';
 const instrumented=source.replace(anchor,anchor+'  window.__castAt=(t)=>{'+anchor+capture+'};\n');
 const browser=await chromium.launch({headless:true,executablePath:process.argv[2]});
 try{
  const page=await browser.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.route('**/ninja-amaterasu.html?export=1',r=>r.fulfill({contentType:'text/html',body:instrumented}));
  await page.goto('http://127.0.0.1:8766/outputs/ninja-amaterasu.html?export=1',{waitUntil:'domcontentloaded'});
  await page.waitForFunction(()=>typeof document.querySelector('#timeline').oninput==='function');
  await page.locator('#play').click();await page.locator('#loop').uncheck();await page.locator('#take').selectOption('v7');
  const frames=[],orders=[];
  for(let i=0;i<=300;i++){
   const sample=await page.evaluate(i=>{const bar=document.querySelector('#timeline');bar.value=Math.min(299,i);bar.dispatchEvent(new Event('input'));return window.__castAt(i/60)},i);
   frames.push(sample.world.map(([a,b,c,d,x,y])=>[a,-b,c,-d,x,-y].map(v=>v*68)));orders.push(sample.order);
  }
  const rig=JSON.parse(await fs.readFile(path.join(root,'assets/rigs/martial/rig.json'),'utf8'));
  assert.deepEqual(await page.evaluate(()=>rig.nodes.map(n=>n.path)),rig.paths);
  const ids=new Map(rig.parts.map((p,i)=>[p.node,i])),floats=new Float32Array(frames.flat(2));
  assert.equal(floats.length,301*136*6);assert(floats.every(Number.isFinite));assert.deepEqual(errors,[]);
  const clip={source:sourcePath+' V7 original ninjaCast',source_sha256:crypto.createHash('sha256').update(bytes).digest('hex'),seconds:5,loop:false,rate:60,
   orders:orders.map(row=>row.filter(n=>ids.has(n)).map(n=>ids.get(n))),frames:Buffer.from(floats.buffer).toString('base64')};
  await fs.writeFile(path.join(root,'tools/animation/work/spartan-28/ninja-cast/amaterasu.json'),JSON.stringify(clip));
  console.log('AMATERASU_POSE_OK',301,136,'unchanged original skeleton');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1;});
