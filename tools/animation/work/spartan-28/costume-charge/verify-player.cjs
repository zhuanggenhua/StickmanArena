// Execute the current shared player in an isolated desktop browser before accepting a new player revision.
const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto'), assert=require('node:assert/strict');
const {chromium}=require('playwright');
const sha=buf=>crypto.createHash('sha256').update(buf).digest('hex');
const out=process.argv[2], host=process.argv[3]||'http://127.0.0.1:8766';
const fx=JSON.parse(fs.readFileSync('assets/presentation/fx/charge-web/source.json'));
const snapshot={};
for(const f in fx.sources)snapshot[f]=sha(fs.readFileSync(f));
(async()=>{
 const browser=await chromium.launch({headless:false,executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',args:['--enable-gpu','--use-angle=d3d11']});
 try{
 const page=await browser.newPage();
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 const response=page.waitForResponse(r=>r.url().split('?')[0].endsWith('/remaining/player.js'));
 await page.goto(host+'/vfx-web/outputs/remaining.html?id=003&chargeStyle=volume&paused=1',{waitUntil:'domcontentloaded'});
 const player='tools/animation/vfx-web/outputs/remaining/player.js';
 assert.equal(sha(await (await response).body()),snapshot[player]);
 await page.waitForFunction(()=>document.querySelector('#arena')?.dataset.ready==='true',{},{timeout:75000});
 const events=await page.evaluate(()=>window.chargeFX.events);
 assert.deepEqual(events,fx.events);
 const calls=await page.evaluate(()=>{
   const original=window.chargeFX.render,seek=document.querySelector('#seek'),samples=[];
   window.chargeFX.render=function(c,t,x,y,target,actor,other){
     samples.push([t,x,y,target,actor.src.split('/').pop().split('?')[0],other.src.split('/').pop().split('?')[0]]);
     return original.apply(this,arguments);
   };
   try{for(let i=0;i<=186;i++){seek.value=i;seek.dispatchEvent(new Event('input'));}}
   finally{window.chargeFX.render=original;}
   return samples;
 });
 assert.equal(calls.length,187);
 for(const [i,c] of calls.entries()){
  assert(Math.abs(c[0]-i/60)<1e-6);
  assert.deepEqual(c.slice(4),[i>33&&i<132?'seal.webp':'idle.webp','idle.webp']);
  assert.deepEqual(c.slice(1,4),calls[0].slice(1,4));
 }
 assert.deepEqual(errors,[]);
 for(const f in fx.sources)if(f!==player)assert.equal(snapshot[f],fx.sources[f]);
 fs.writeFileSync(out,JSON.stringify({player,previous:fx.sources[player],current:snapshot[player],events,probe:sha(fs.readFileSync(__filename)),calls}));
 }catch(e){fs.writeFileSync(out,JSON.stringify({error:String(e).slice(0,500)}));throw e}
 finally{await browser.close()}
})();
