// Sample the archived webpage's own optical insert, with no actors or Bo redraw.
const fs=require('node:fs/promises');
const path=require('node:path');
const crypto=require('node:crypto');
const assert=require('node:assert/strict');
const {chromium}=require('playwright');
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const root=path.resolve(__dirname,'../..');
const source='tools/animation/outputs/ninja-sharingan.html';
async function main(){
 const executablePath=process.argv[2];assert(executablePath,'Supply Edge executable');
 const html=await fs.readFile(path.join(root,source),'utf8');
 const first=html.split('<script>')[1].split('</script>')[0];
 const assets=JSON.parse(html.match(/,encoded=(\{.*?\}),shots=/s)[1]);
 const material=first.slice(0,first.indexOf('/* 113 pure VFX.'));
 const insert=first.slice(first.indexOf('window.prepareInsert='));
 assert(material.includes('window.makeSharinganMaterial'));
 assert(insert.includes('window.eyeInsert=activationInsert'));
 const harness='<!doctype html><canvas id="frame" width="960" height="400"></canvas><script>'+material+insert+'</script>';
 const out=path.join(root,'assets/presentation/fx/sharingan');await fs.mkdir(out,{recursive:true});
 for(const key of ['eye','iris'])await fs.writeFile(path.join(out,key+'.png'),Buffer.from(assets[key].split(',')[1],'base64'));
 const browser=await chromium.launch({headless:true,executablePath});
 try{
  const page=await browser.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.route('**/sharingan-export.html',r=>r.fulfill({contentType:'text/html',body:harness}));
  await page.goto('http://127.0.0.1:8766/sharingan-export.html');
  await page.evaluate(async assets=>{const images={};for(const key of ['eye','iris']){const im=new Image();im.src=assets[key];await im.decode();images[key]=im;}window.prepareInsert(images);},assets);
  const frames=100,perAtlas=32,atlases=[],checks=[];
  for(let first=0;first<frames;first+=perAtlas){
   const count=Math.min(perAtlas,frames-first);
   const result=await page.evaluate(({first,count})=>{
    const frame=document.querySelector('#frame'),c=frame.getContext('2d');
    const atlas=document.createElement('canvas');atlas.width=960*4;atlas.height=400*Math.ceil(count/4);
    const dst=atlas.getContext('2d'),samples=[];
    for(let n=0;n<count;n++){
     c.clearRect(0,0,960,400);window.eyeInsert(c,(first+n)/60);
     const pixels=c.getImageData(0,0,960,400).data;
     let visible=0;for(let j=3;j<pixels.length;j+=4)if(pixels[j]>4)visible++;
     samples.push(visible);dst.drawImage(frame,(n%4)*960,Math.floor(n/4)*400);
    }
    return {png:atlas.toDataURL('image/png'),samples};
   },{first,count});
   const bytes=Buffer.from(result.png.split(',')[1],'base64'),file='insert-'+atlases.length+'.png';
   await fs.writeFile(path.join(out,file),bytes);atlases.push({file,first,count,sha256:sha(bytes)});checks.push(...result.samples);
  }
  assert.equal(checks[0],0);assert(checks.slice(20,80).some(n=>n>200000));assert.equal(checks.at(-1),0);assert.deepEqual(errors,[]);
  const manifest={source,source_sha256:sha(Buffer.from(html)),renderer:'makeSharinganMaterial + eyeInsert',
   start:.25,duration:1.64,action_start:1.89,total_duration:3.2,rate:60,frames,cell:[960,400],columns:4,atlases,
   layers:['eye closeup','contour echo','opacity reveal','isolating background','rotating iris','angular blur','optical bloom','white transition','red transition'],
   eye_sha256:sha(await fs.readFile(path.join(out,'eye.png'))),iris_sha256:sha(await fs.readFile(path.join(out,'iris.png'))),checks};
  await fs.writeFile(path.join(out,'source.json'),JSON.stringify(manifest,null,2)+'\n');
  console.log('SHARINGAN_EXPORT_OK',JSON.stringify({frames,atlases:atlases.length,first:checks[0],last:checks.at(-1)}));
 }finally{await browser.close();}
}
main().catch(e=>{console.error(e);process.exitCode=1;});
