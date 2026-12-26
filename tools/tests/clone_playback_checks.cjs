const { chromium } = require('playwright');
const fs = require('node:fs');
const assert = require('node:assert/strict');
(async()=>{
 const browser = await chromium.launch({headless:true,executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'});
 try {
  const page = await browser.newPage({viewport:{width:1280,height:720}}), errors=[], results=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.goto('http://127.0.0.1:8766/outputs/clone-godot/combat.html?v=quality');
  await page.getByText('实景已载入',{exact:true}).waitFor();
  const manifest = JSON.parse(fs.readFileSync('tools/animation/outputs/clone-godot/combat.json','utf8'));
  assert.equal(await page.locator('#scenario').inputValue(),String(manifest.scenarios.findIndex(item=>item.id===manifest.default_case)));
  assert.equal(await page.locator('#baseline').count(),0);
  for(const id of ['scenario','play','previous','next','timeline','rate']) {
   const box=await page.locator('#'+id).boundingBox();
   assert(box.y>=0 && box.y+box.height<=720,id+' requires scrolling');
  }
  for(const index of [0,6,3,1,2,4,5,7]) {
   await page.locator('#scenario').selectOption(String(index));
   await page.getByText('实景已载入',{exact:true}).waitFor();
   const row=await page.evaluate(async()=>{
    const v=document.querySelector('#stage'), frames=[];
    document.querySelector('#loop').checked=false;
    document.querySelector('#loop').dispatchEvent(new Event('change'));
    const start=performance.now(); let active=true;
    const record=(now,m)=>{frames.push({wall:(now-start)/1000,time:m.mediaTime}); if(active)v.requestVideoFrameCallback(record)};
    v.requestVideoFrameCallback(record);
    const ended=new Promise(resolve=>v.addEventListener('ended',resolve,{once:true}));
    document.querySelector('#play').click();
    await Promise.race([ended,new Promise((_,reject)=>setTimeout(()=>reject(Error('Playback did not end')),30000))]); active=false;
    return {label:document.querySelector('#stats').textContent,duration:v.duration,ended:v.ended,frames};
   });
   assert(row.ended);assert.match(row.label,/20\.00 FPS/);
   assert(row.frames.length>=row.duration*12,'Decoded too few frames: '+row.label);
   let gap=0;for(let n=1;n<row.frames.length;n++)gap=Math.max(gap,row.frames[n].wall-row.frames[n-1].wall);
   assert(gap<.65,'Visible video freeze: '+gap+' '+row.label);
   assert(row.frames.at(-1).time>=row.duration-.15,'Playback lost its final frame');
   await page.locator('#timeline').fill('0.5');await page.locator('#timeline').dispatchEvent('input');
   await page.waitForFunction(()=>!document.querySelector('#stage').seeking&&Math.abs(document.querySelector('#stage').currentTime-.5)<.005);
   await page.locator('#next').click();
   await page.waitForFunction(()=>!document.querySelector('#stage').seeking&&Math.abs(document.querySelector('#stage').currentTime-.55)<.005);
   await page.locator('#previous').click();
   await page.waitForFunction(()=>!document.querySelector('#stage').seeking&&Math.abs(document.querySelector('#stage').currentTime-.5)<.005);
   await page.locator('#rate').selectOption('.5');
   assert.equal(await page.locator('#stage').evaluate(v=>v.playbackRate),.5);
   await page.waitForTimeout(150);assert.equal(await page.locator('#stage').evaluate(v=>v.currentTime),.5);
   await page.locator('#rate').selectOption('1');
   results.push({...row,maxGap:gap,frames:row.frames.length});
  }
  await page.locator('#loop').check();await page.locator('#loop').dispatchEvent('change');
  await page.locator('#timeline').fill('0');await page.locator('#timeline').dispatchEvent('input');
  await page.locator('#play').click();
  await page.waitForTimeout(3000);
  assert.equal(await page.locator('#stage').evaluate(v=>!v.paused&&!v.ended&&v.loop),true);
  assert.deepEqual(errors,[]);
  if(process.argv[2])fs.writeFileSync(process.argv[2],JSON.stringify({results,errors},null,2));
  console.log(JSON.stringify({passed:true,cases:results,errors}));
 } finally {await browser.close()}
})().catch(error=>{console.error(error);process.exitCode=1});
