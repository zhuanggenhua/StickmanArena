const {chromium}=require('playwright');
const fs=require('node:fs');
const assert=require('node:assert/strict');
async function seekRange(locator,seconds){
 await locator.press('Home');
 for(let n=0;n<Math.round(seconds/.05);n++)await locator.press('ArrowRight');
 assert(Math.abs(Number(await locator.inputValue())-seconds)<.0001,'Range keyboard seek missed requested time');
}
async function checkFullStage(scope){
 const view=await scope.locator('#stage').evaluate(video=>{
  const stage=video.parentElement.getBoundingClientRect(),box=video.getBoundingClientRect();
  return {ratio:stage.width/stage.height,fit:getComputedStyle(video).objectFit,transform:getComputedStyle(video).transform,
   contained:['left','top','right','bottom'].every(edge=>Math.abs(stage[edge]-box[edge])<1)};
 });
 assert.equal(await scope.locator('#closeup').isChecked(),false);
 assert.equal(view.transform,'none');
 assert.equal(view.fit,'contain');
 assert(view.contained&&Math.abs(view.ratio-16/9)<.01,JSON.stringify(view));
}
(async()=>{
 const folder=process.argv.includes('--normal')?'bo-godot':'clone-godot';
 const manifest=JSON.parse(fs.readFileSync(`tools/animation/outputs/${folder}/ranged.json`,'utf8'));
 if(folder==='bo-godot'){
  assert.equal(manifest.profile,'normal');assert.equal(manifest.default_case,'single');
   assert.equal(manifest.motion_study,'bo-study.json');
  assert(manifest.scenarios.every(s=>s.tracks.every(t=>t.unit===-1&&t.target===-1)));
   const study=JSON.parse(fs.readFileSync(`tools/animation/outputs/${folder}/${manifest.motion_study}`,'utf8'));
   assert.equal(study.rig,'05_03_PF');assert(study.keys.some(k=>k.frame===1136&&k.phase.includes('出掌')));
   assert(study.keys.some(k=>k.frame===1173&&k.phase.includes('回稳')));
   assert.equal(study.runtime_keys.length,study.keys.length);
   assert.equal(study.joints.length,49);
 }
 const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'});
 try {
  const page=await browser.newPage({viewport:{width:1280,height:720}}),errors=[],results=[],networkFailures=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('requestfailed',r=>networkFailures.push({url:r.url(),error:r.failure()?.errorText}));
  if(folder==='bo-godot'){
   await page.goto('http://127.0.0.1:8766/outputs/character-action-preview.html#goku/bo');
   await page.waitForFunction(()=>document.querySelector('iframe')?.src.includes('/bo-godot/ranged.html'));
   await page.waitForFunction(()=>/实景已载入|载入失败/.test(document.querySelector('iframe')?.contentDocument?.querySelector('#status')?.textContent||''));
   assert.equal(await page.frameLocator('#views > iframe').locator('#status').textContent(),'实景已载入',JSON.stringify({errors,networkFailures}));
   const embedded=page.frameLocator('#views > iframe');
   await page.waitForFunction(()=>/网页113原始分层|网页源缺失/.test(document.querySelector('#views > iframe').contentDocument.querySelector('#websource').contentDocument?.querySelector('#state')?.textContent||''));
   assert.match(await embedded.frameLocator('#websource').locator('#state').textContent(),/网页113原始分层/,JSON.stringify({errors,networkFailures}));
   for(const size of [{width:900,height:735},{width:1345,height:1287},{width:1280,height:720}]){
    await page.setViewportSize(size);
    await page.waitForTimeout(700);
    const top=(await embedded.locator('#stage-view').boundingBox()).y;
    for(const selector of ['#stage-view','#reference-image','#target-study']){
     assert(Math.abs((await embedded.locator(selector).boundingBox()).y-top)<1,selector+' misaligned');
     const box=await embedded.locator(selector).boundingBox();
     assert(box&&box.height>100&&box.width>150,selector+' collapsed in actual hub '+JSON.stringify(size));
     assert(box.y+box.height<size.height-50,selector+' requires scrolling in actual hub');
    }
    assert.equal(await embedded.locator('details').count(),0,'Reference must be directly visible');
    assert.equal(await embedded.locator('#source-study').evaluate(c=>getComputedStyle(c).backgroundColor),'rgba(0, 0, 0, 0)','Pose overlay hides the original reference');
    assert(await embedded.locator('#reference-image').evaluate(im=>im.complete&&im.naturalWidth===1280),'Original reference failed to decode');
    await seekRange(page.locator('#transport-seek'),.30);
    await embedded.locator('#stage').evaluate(v=>new Promise(resolve=>{if(!v.seeking&&Math.abs(v.currentTime-.30)<.005)return resolve();v.addEventListener('seeked',resolve,{once:true})}));
    assert.match(await embedded.locator('#reference-time').textContent(),/原片 37\.(867|900)/);
    assert.match(await embedded.locator('#reference-time').textContent(),/虚线为遮挡推断/);
    assert.match(await embedded.locator('#target-phase').textContent(),/转肩出掌/);
    assert.match(await embedded.locator('#target-phase').textContent(),/背侧.*右手发波/);
    assert.equal(await embedded.locator('#target-study').getAttribute('data-emitter'),'right');
    assert.equal(await embedded.locator('#target-study').getAttribute('data-facing'),'back');
    await checkFullStage(embedded);
    const zoom=embedded.locator('#closeup');
    await zoom.check();
    assert(await embedded.locator('#stage').evaluate(v=>new DOMMatrix(getComputedStyle(v).transform).a>1));
    await zoom.uncheck();
    await checkFullStage(embedded);
    assert(await embedded.locator('#stage').evaluate(v=>Math.abs(v.currentTime-.30)<.005),'Changing view moved the playhead');
    assert(await embedded.locator('#websource').evaluate(frame=>frame.contentDocument.documentElement.scrollHeight<=frame.clientHeight+1),'Web comparison clipped');
    const traces=await Promise.all(['#source-study','#target-study'].map(selector=>embedded.locator(selector).evaluate(c=>{
     const {data}=c.getContext('2d').getImageData(0,0,c.width,c.height);
     return data.some((v,i)=>i%4===3&&v>0);
    })));
    assert(traces.every(Boolean),'Shared source and adapted pose sketches are missing');
    const fixed=await embedded.locator('#target-study').evaluate(c=>({...c.dataset}));
    assert.equal(fixed.tick,'18');
    await seekRange(page.locator('#transport-seek'),.05);
    await page.waitForFunction(()=>!document.querySelector('iframe').contentDocument.querySelector('#stage').seeking);
    await page.waitForTimeout(50);
    assert.equal(await embedded.locator('#target-study').getAttribute('data-scale'),fixed.scale,'Pose preview changes body scale');
    assert.equal(await embedded.locator('#target-study').getAttribute('data-ground'),fixed.ground,'Pose preview moves the ground');
    await seekRange(page.locator('#transport-seek'),.30);
    await page.waitForFunction(()=>!document.querySelector('iframe').contentDocument.querySelector('#stage').seeking);
    if(process.argv[2]&&!process.argv[2].startsWith('--'))await page.screenshot({path:require('node:path').join(require('node:path').dirname(process.argv[2]),`hub-${size.width}x${size.height}.png`)});
   }
   await page.setViewportSize({width:390,height:844});
   await checkFullStage(embedded);
   assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),'Hub overflows mobile viewport');
   assert(await embedded.locator('body').evaluate(body=>body.scrollWidth<=body.clientWidth),'Comparison overflows mobile viewport');
   const full=await embedded.locator('#stage-view').boundingBox();
   const reference=await embedded.locator('#reference-image').boundingBox();
   assert(full.width>300&&reference.y>=full.y+full.height,'Narrow comparison must stack');
   if(process.argv[2]&&!process.argv[2].startsWith('--'))await page.screenshot({path:require('node:path').join(require('node:path').dirname(process.argv[2]),'hub-390x844.png')});
   await page.setViewportSize({width:1280,height:720});
  }
  await page.goto(`http://127.0.0.1:8766/outputs/${folder}/ranged.html?v=normal113`);
  await page.waitForFunction(()=>/实景已载入|载入失败/.test(document.querySelector('#status').textContent));
  assert.equal(await page.locator('#status').textContent(),'实景已载入',JSON.stringify({errors,networkFailures}));
  if(folder==='bo-godot')await checkFullStage(page);
  assert.equal(await page.locator('#scenario').inputValue(),String(manifest.scenarios.findIndex(s=>s.id===manifest.default_case)));
  assert.equal(manifest.source_entry,'vfx-web/outputs/remaining.html?id=113&impactSize=wide');
  assert(manifest.references.every(r=>r.kind==='original-game'&&r.frames.every(f=>f[0].sha256)));
  assert.equal(await page.locator('details').count(),0);
  assert(await page.locator('#reference-image').isVisible());
  await page.waitForFunction(()=>document.querySelector('#websource').contentDocument?.querySelector('#state').textContent.includes('网页113原始分层'));
  for(const id of ['scenario','play','previous','next','timeline','rate']){
   const box=await page.locator('#'+id).boundingBox();assert(box.y>=0&&box.y+box.height<=720);
  }
  for(let i=0;i<manifest.scenarios.length;i++){
   await page.locator('#scenario').selectOption(String(i));await page.getByText('实景已载入',{exact:true}).waitFor();
   await page.locator('#loop').uncheck();
   await page.locator('#play').click();
    await page.waitForFunction(()=>document.querySelector('#stage').ended&&!playing&&piece===selected.pieces.length-1,{},{timeout:15000});
   const scenario=manifest.scenarios[i];
   assert(scenario.tracks.every(t=>t.release>0&&t.flight>0));
   const last=await page.locator('#stage').evaluate(v=>({time:v.currentTime,duration:v.duration}));
   assert(last.time>=scenario.pieces.at(-1).duration-.1);
   await seekRange(page.locator('#timeline'),.30);
   await page.waitForFunction(()=>!document.querySelector('#stage').seeking&&Math.abs(document.querySelector('#stage').currentTime-.3)<.005);
   await page.locator('#next').click();await page.waitForFunction(()=>!document.querySelector('#stage').seeking&&Math.abs(document.querySelector('#stage').currentTime-.35)<.005);
   await page.locator('#previous').click();await page.waitForFunction(()=>!document.querySelector('#stage').seeking&&Math.abs(document.querySelector('#stage').currentTime-.3)<.005);
   await page.locator('#rate').selectOption('.5');assert.equal(await page.locator('#stage').evaluate(v=>v.playbackRate),.5);
   await page.locator('#rate').selectOption('1');
   results.push({id:scenario.id,pieces:scenario.pieces.length,contacts:scenario.tracks.length,complete:true});
  }
  await page.locator('#loop').check();
  await page.locator('#timeline').press('End');
  await page.locator('#timeline').press('ArrowLeft');
  await page.waitForFunction(()=>requested===null&&!stage.seeking);
  await page.locator('#play').click();
  await page.waitForFunction(()=>piece===0&&stage.currentTime>.05&&!stage.paused);
  await page.locator('#play').click();
  assert.deepEqual(errors,[],JSON.stringify({errors,networkFailures}));
  if(process.argv[2]&&!process.argv[2].startsWith('--'))fs.writeFileSync(process.argv[2],JSON.stringify({results,errors,networkFailures},null,2));
  console.log('RANGED_PLAYER_OK',JSON.stringify({results,errors}));
 }finally{await browser.close()}
})().catch(e=>{if(process.argv[2]&&!process.argv[2].startsWith('--'))fs.writeFileSync(process.argv[2]+'.error.txt',e.stack);console.error(e);process.exitCode=1});
