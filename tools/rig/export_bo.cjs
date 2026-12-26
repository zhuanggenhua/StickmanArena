// Bake the published 113 renderer; never redraw its artwork in the exporter.
const fs = require('node:fs/promises');
const path = require('node:path');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
const {chromium} = require('playwright');
const root = path.resolve(__dirname, '../..');
const fxRoot = 'tools/animation/vfx-web/outputs/remaining';
const scripts = ['ki-blast-volume.js','ki-blast-layers.js','vfx-sprite-particles.js','ki-blast-particles.js'];
const sheets = ['layers','projectile-flow','impact-folds','core-burst','front-pressure','pressure-tear'];
const sha = bytes => crypto.createHash('sha256').update(bytes).digest('hex');
async function main() {
  const executablePath = process.argv[2];
  assert(executablePath, 'Usage: export_bo.cjs <Edge executable>');
  const out = path.join(root, 'assets/presentation/fx/bo');
  await fs.mkdir(out, {recursive:true});
  const sources = {};
  for (const name of [...scripts,...sheets.map(n=>'art/ki-impact-flipbook/'+n+'.png')]) {
    const file = fxRoot+'/'+name;
    sources[file] = sha(await fs.readFile(path.join(root,file)));
  }
  const harness = '<!doctype html><meta charset="utf-8"><canvas id="frame" width="512" height="512"></canvas>'+
    scripts.map(n=>`<script src="/${fxRoot.replace('tools/animation/','')}/${n}"></script>`).join('');
  const browser = await chromium.launch({headless:true,executablePath});
  try {
    const page = await browser.newPage();
    const errors = [];
    page.on('pageerror',e=>errors.push(e.message));
    await page.route('**/bo-export.html?*',r=>r.fulfill({contentType:'text/html',body:harness}));
    await page.goto('http://127.0.0.1:8766/bo-export.html?id=113&impactSize=wide');
    await page.evaluate(async()=>{await Promise.all([window.kiLayerReady,window.kiImpactReady]);});
    assert.equal(await page.evaluate(()=>window.kiLayerFX.atlasEnabled),true);
    const layers = {};
    for (const [name,frames,rate,worldPixels] of [
      ['charge',17,60,128],['muzzle',7,60,128],['projectile',8,48,256],['rear',29,60,1024],['front',29,60,1024]]) {
      const result = await page.evaluate(({name,frames,rate,worldPixels})=>{
        const frame=document.querySelector('#frame'),c=frame.getContext('2d');
        const size=['charge','muzzle'].includes(name)?128:name==='projectile'?256:512;
        frame.width=frame.height=size;
        const columns=8, atlas=document.createElement('canvas');
        atlas.width=columns*size;atlas.height=Math.ceil(frames/columns)*size;
        const ctx=atlas.getContext('2d'),bounds=[];
        for(let i=0;i<frames;i++){
          c.resetTransform();c.clearRect(0,0,size,size);c.translate(size/2,size/2);c.scale(size/worldPixels,size/worldPixels);
          const params={x:0,y:0,dir:1,age:i/rate,ground:55.64,distance:1000,blocked:false};
          if(name==='charge')window.kiBlastFX.charge(c,{x:0,y:0,t:i/rate,amount:Math.min(1,(i/rate)/.11)});
          else if(name==='rear')window.kiBlastFX.impactBack(c,params);
          else if(name==='front')window.kiBlastFX.impact(c,params);
          else window.kiBlastFX[name](c,params);
          const data=c.getImageData(0,0,size,size).data;
          let pixels=0,edge=0;
          for(let y=0;y<size;y++)for(let x=0;x<size;x++)if(data[(y*size+x)*4+3]>4){pixels++;if(x===0||y===0||x===size-1||y===size-1)edge++;}
          bounds.push({pixels,edge});
          ctx.drawImage(frame,(i%columns)*size,Math.floor(i/columns)*size);
        }
        return {png:atlas.toDataURL('image/png'),columns,size,bounds,renderer:window.kiBlastRenderer};
      },{name,frames,rate,worldPixels});
      assert(result.bounds.some(f=>f.pixels>0),name+' is empty');
      assert(result.bounds.every(f=>f.edge===0),name+' clipped at export boundary');
      const bytes=Buffer.from(result.png.split(',')[1],'base64');
      await fs.writeFile(path.join(out,name+'.png'),bytes);
      layers[name]={frames,rate,columns:result.columns,cell:result.size,pixels:worldPixels,sha256:sha(bytes)};
      console.log('BO_LAYER',name,frames,bytes.length,result.renderer);
    }
    assert.deepEqual(errors,[]);
    // The sole pose source is the source-frame pose study exported onto the
    // existing rig by bake_bo.py. This FX exporter must never replace it.
    const poseFile='assets/rigs/martial_bo.json';
    const pose=JSON.parse(await fs.readFile(path.join(root,poseFile),'utf8'));
    const studyFile='tools/rig/bo_study.json';
    const study=JSON.parse(await fs.readFile(path.join(root,studyFile),'utf8'));
    assert.equal(pose.provenance.study_sha256,sha(await fs.readFile(path.join(root,studyFile))));
    assert.equal(pose.provenance.rig_sha256,sha(await fs.readFile(path.join(root,'assets/rigs/martial/rig.json'))));
    assert.equal(pose.orders.length,49);assert.equal(pose.release,study.release_tick/60);
    assert.equal(pose.seconds,study.seconds);sources[studyFile]=sha(await fs.readFile(path.join(root,studyFile)));
    sources['assets/rigs/martial_idle.json']=sha(await fs.readFile(path.join(root,'assets/rigs/martial_idle.json')));
    sources['assets/rigs/martial/rig.json']=sha(await fs.readFile(path.join(root,'assets/rigs/martial/rig.json')));
    const manifest={source_entry:'vfx-web/outputs/remaining.html?id=113&impactSize=wide',sources,layers,pose_sha256:sha(await fs.readFile(path.join(root,poseFile))),
      pose:poseFile,release:pose.release,recovery:pose.seconds,impact_duration:.48,muzzle_duration:.10,
      stage_pixels_per_body_pixel:.52,flight_speed:2100};
    manifest.action={pose:poseFile,study:studyFile,pose_sha256:sha(await fs.readFile(path.join(root,poseFile))),study_sha256:sources[studyFile],rate:60,samples:pose.orders.length};
    await fs.writeFile(path.join(out,'source.json'),JSON.stringify(manifest,null,2)+'\n');
    console.log('BO_EXPORT_OK',layers,pose.release,pose.seconds);
  } finally {await browser.close();}
}
main().catch(e=>{console.error(e);process.exitCode=1;});
