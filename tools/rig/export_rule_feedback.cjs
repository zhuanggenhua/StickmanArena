// Existing source Canvas layers, exported only on the isolated desktop.
const fs=require('node:fs/promises'),path=require('node:path'),crypto=require('node:crypto');
const {chromium}=require('playwright');
const root=path.resolve(__dirname,'../..'),out=path.join(root,'assets/presentation/fx/spiked-shield-web');
(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:process.argv[2],args:['--disable-gpu']});
 try{
  const page=await browser.newPage();await page.goto('http://127.0.0.1:8766/vfx-web/outputs/remaining.html?id=020');
  await page.waitForFunction(()=>window.warriorReady);await page.evaluate(()=>window.warriorReady);
  let code=await fs.readFile(path.join(root,'tools/animation/vfx-web/outputs/remaining/warrior.js'),'utf8');
  code=code.replace('new URL("warrior-refs/", document.currentScript.src)','new URL("http://127.0.0.1:8766/vfx-web/outputs/remaining/warrior-refs/")');
  code=code.replace('    function heart(', '    window.__feedbackContact=contactSpark;window.__feedbackHeart=(...args)=>heart(...args);\n    function heart(');
  await page.evaluate(code);await page.evaluate(()=>window.warriorReady);
  const files={};
  for(const layer of ['glow','ray','heart']){
   const data=await page.evaluate(layer=>{
    const canvas=document.createElement('canvas');canvas.width=canvas.height=64;const ctx=canvas.getContext('2d');
    window.drawWarrior({ctx,x:270,y:330,target:680,mode:'hit',fighter(){}},'020',0);ctx.clearRect(0,0,64,64);
    ctx.drawImage=()=>{};
    if(layer==='glow')ctx.fill=()=>{};
    if(layer==='ray')ctx.fillRect=()=>{};
    if(layer==='heart')window.__feedbackHeart(32,32,7);
    else window.__feedbackContact('hit',0,32,32,100,.26);
    return canvas.toDataURL();
   },layer);
   const name=layer+'.png',bytes=Buffer.from(data.split(',')[1],'base64');await fs.writeFile(path.join(out,name),bytes);
   files[name]=crypto.createHash('sha256').update(bytes).digest('hex');
  }
  const file=path.join(out,'source.json'),manifest=JSON.parse(await fs.readFile(file,'utf8'));
  manifest.feedback={cell:64,pivot:[32,32],files,contact:{parry:[100,.18],hit:[100,.26,.04,1,2],localFade:.075},heart:{size:7,startAfterContact:.07,spacing:.15,duration:.83,count:3}};
  await fs.writeFile(file,JSON.stringify(manifest));console.log('RULE_FEEDBACK_SOURCE_OK separate original glow, ray and heart; continuous source fade');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
