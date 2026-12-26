// Record the existing self-contained webpage, preserving its real rendering.
const fs=require('node:fs/promises'),path=require('node:path'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const {chromium}=require('playwright');
(async()=>{
 const [exe,out]=process.argv.slice(2);assert(exe&&out);await fs.mkdir(out,{recursive:true});
 const browser=await chromium.launch({headless:true,executablePath:exe});
 try{
  const page=await browser.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.goto('http://127.0.0.1:8766/outputs/ninja-sharingan.html');
  await page.waitForFunction(()=>document.querySelector('#position').value.endsWith(' s'));
  await page.locator('#play').click();await page.locator('#loop').uncheck();
  const frames=[];
  for(let n=0;n<=64;n++){
   const tick=Math.min(191,n*3);
   const png=await page.locator('#timeline').evaluate((slider,tick)=>{
    slider.value=tick;slider.dispatchEvent(new Event('input',{bubbles:true}));
    return document.querySelector('#stage').toDataURL('image/png');
   },tick);
   const file=`web-${String(n).padStart(4,'0')}.png`;
   await fs.writeFile(path.join(out,file),Buffer.from(png.split(',')[1],'base64'));
   frames.push({image:file,time:n/20,source_time:tick/60,held:n===64});
  }
  const palm=await page.evaluate(()=>releasePoint(castGeometry(geometry)));
  assert.deepEqual(errors,[]);
  const source=await fs.readFile(path.resolve(__dirname,'../animation/outputs/ninja-sharingan.html'));
  await fs.writeFile(path.join(out,'web.json'),JSON.stringify({source:'outputs/ninja-sharingan.html',source_sha256:crypto.createHash('sha256').update(source).digest('hex'),duration:3.2,frames,
   release:2.145,contact:2.145+(666-(270+palm.reach)-28)/2100},null,2));
  console.log('SHARINGAN_REFERENCE_OK',frames.length,palm);
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
