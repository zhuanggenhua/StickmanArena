// Run through the CreateDesktopW Node wrapper: this renders existing source
// layers with the original function, never captures a foreground browser.
const fs=require('node:fs/promises'),path=require('node:path'),crypto=require('node:crypto');
const {chromium}=require('playwright');
const root=path.resolve(__dirname,'../..'),out=path.join(root,'assets/presentation/fx/crossbow-web');
(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:process.argv[2]});
 try{
  const page=await browser.newPage();await page.goto('http://127.0.0.1:8766/vfx-web/outputs/remaining.html?id=012');
  await page.waitForFunction(()=>window.warriorReady);await page.evaluate(()=>window.warriorReady);
  let code=await fs.readFile(path.join(root,'tools/animation/vfx-web/outputs/remaining/warrior.js'),'utf8');
  code=code.replace('new URL("warrior-refs/", document.currentScript.src)','new URL("http://127.0.0.1:8766/vfx-web/outputs/remaining/warrior-refs/")');
  code=code.replace('    function heart(', '    window.__crossbowContact=contactSpark;window.__crossbowBolt=bolt;\n    function heart(');
  await page.evaluate(code);await page.evaluate(()=>window.warriorReady);
  for(const wall of [false,true])for(const block of [false,true]){
   const result=await page.evaluate(({wall,block})=>{
    const atlas=document.createElement('canvas');atlas.width=1536;atlas.height=768;const dest=atlas.getContext('2d');
    for(let i=0;i<18;i++){
     const cell=document.createElement('canvas');cell.width=cell.height=256;const ctx=cell.getContext('2d');
     window.drawWarrior({ctx,x:270,y:330,target:680,mode:'hit',fighter(){}},wall?'041':'012',i/60);
     ctx.clearRect(0,0,256,256);
     window.__crossbowContact(block?'parry':'hit',i/60,128,128,wall?122:98,block?.26:.28);
     dest.drawImage(cell,(i%6)*256,Math.floor(i/6)*256);
    }
    return atlas.toDataURL();
   },{wall,block});
   const name=(wall?'wall-':'')+(block?'block':'hit')+'.png';
   await fs.writeFile(path.join(out,name),Buffer.from(result.split(',')[1],'base64'));
   console.log('CROSSBOW_LAYER_OK',name,'18 original contactSpark frames; original atlas, glow and local cel');
  }
  const reflect=await page.evaluate(()=>{
   const atlas=document.createElement('canvas');atlas.width=1536;atlas.height=768;const dest=atlas.getContext('2d');
   for(let i=0;i<18;i++){
    const cell=document.createElement('canvas');cell.width=cell.height=256;const ctx=cell.getContext('2d');
    window.drawWarrior({ctx,x:270,y:330,target:680,mode:'hit',fighter(){}},'013',0);ctx.clearRect(0,0,256,256);
    window.__crossbowContact('parry',i/60,128,128,110,.24);dest.drawImage(cell,(i%6)*256,Math.floor(i/6)*256);
   }return atlas.toDataURL();
  });
  await fs.writeFile(path.join(out,'reflect-parry.png'),Buffer.from(reflect.split(',')[1],'base64'));
  for(const trail of [false,true]){
  const bolt=await page.evaluate(trail=>{
   const canvas=document.createElement('canvas');canvas.width=canvas.height=256;const ctx=canvas.getContext('2d');
   window.drawWarrior({ctx,x:270,y:330,target:680,mode:'hit',fighter(){}},'012',0);ctx.clearRect(0,0,256,256);
   window.__crossbowBolt(128,128,0,1,trail);return canvas.toDataURL();
  },trail);
  await fs.writeFile(path.join(out,trail?'bolt.png':'bolt-bare.png'),Buffer.from(bolt.split(',')[1],'base64'));
  }
  const manifestFile=path.join(out,'source.json'),manifest=JSON.parse(await fs.readFile(manifestFile,'utf8'));
  manifest.contactAtlas={cell:256,columns:6,frames:18,rate:60,origin:[128,128],files:{}};
  for(const name of ['hit.png','block.png','wall-hit.png','wall-block.png','reflect-parry.png'])manifest.contactAtlas.files[name]=crypto.createHash('sha256').update(await fs.readFile(path.join(out,name))).digest('hex');
  manifest.bolt={cell:256,origin:[128,128],sha256:crypto.createHash('sha256').update(await fs.readFile(path.join(out,'bolt.png'))).digest('hex')};
  manifest.bolt.bareSha256=crypto.createHash('sha256').update(await fs.readFile(path.join(out,'bolt-bare.png'))).digest('hex');
  await fs.writeFile(manifestFile,JSON.stringify(manifest));
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
