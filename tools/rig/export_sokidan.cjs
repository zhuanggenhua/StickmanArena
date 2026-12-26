// Exports only the existing source's canvas functions and trajectory fixtures.
const fs=require('node:fs/promises'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
const root=path.resolve(__dirname,'../..'),srcPath=path.join(root,'tools/animation/vfx-web/outputs/remaining/sokidan.js'),out=path.join(root,'assets/presentation/fx/sokidan');
(async()=>{
 const src=await fs.readFile(srcPath,'utf8');await fs.mkdir(out,{recursive:true});
 const solver=src.slice(src.indexOf('  const sat='),src.indexOf('  window.drawSokidan='));
 const sandbox={};vm.createContext(sandbox);vm.runInContext(solver+';this.solve=solve;',sandbox);
 const cases=[];
 for(const [name,extra] of [['normal',{}],['near',{target:520}],['far',{target:820}],['mirror',{x:680,target:270}],['jump',{targetMotion:'jump'}],['run',{targetMotion:'run'}],['block',{mode:'block'}],['miss',{mode:'miss'}]]){
  const state={x:270,y:318,target:680,targetMotion:'idle',mode:'hit',...extra};
  cases.push({name,state,samples:[0,.8,1,1.2,1.5,2,2.5,3,4].map(t=>({time:t,...sandbox.solve(state,t)}))});
 }
 await fs.writeFile(path.join(out,'fixtures.json'),JSON.stringify(cases));
 const browser=await chromium.launch({headless:true,executablePath:process.argv[2]});
 try{
  const page=await browser.newPage();await page.goto('http://127.0.0.1:8766/vfx-web/outputs/remaining.html?id=112');
  await page.waitForFunction(()=>window.sokidanReady);await page.evaluate(()=>window.sokidanReady);
  let code=src.replace('    function between(a,b,u){','    window.__parts={comet,glowBall};\n    function between(a,b,u){');
  const begin=src.indexOf('    for(let i=0;i<hits.length;i++){',src.indexOf('  window.drawSokidan='));
  const end=src.indexOf('\n  };',begin);
  const impacts=src.slice(begin,end);
  code=code.replace('    function between(a,b,u){',`    window.__impact=(hits)=>{${impacts}};\n    function between(a,b,u){`);
  code=code.replace('new URL("art/",document.currentScript.src)','new URL("http://127.0.0.1:8766/vfx-web/outputs/remaining/art/")');
  await page.evaluate(code);await page.evaluate(()=>window.sokidanReady);
  const result=await page.evaluate(()=>{
   const canvas=document.createElement('canvas');canvas.width=1536;canvas.height=1024;const c=canvas.getContext('2d');
   const cell=(n,size,draw)=>{c.save();c.translate(n%6*256+128,Math.floor(n/6)*256+128);draw();c.restore();};
   // Establish the original closure with this exact context, then clear its bodies.
   const establish=t=>{window.drawSokidan({ctx:c,x:270,y:318,target:680,mode:'hit',targetMotion:'idle',fighter(){}},t);c.clearRect(0,0,canvas.width,canvas.height);};
   establish(0);cell(0,256,()=>__parts.comet(0,0,0));const comet=canvas.toDataURL();
   c.clearRect(0,0,canvas.width,canvas.height);for(let n=0;n<21;n++){
    // Rebind t without clearing the previously painted atlas cells.
    const scratch=document.createElement('canvas');scratch.width=scratch.height=256;const ctx=scratch.getContext('2d');
    window.drawSokidan({ctx,x:270,y:318,target:680,mode:'hit',targetMotion:'idle',fighter(){}},n/24);
    ctx.clearRect(0,0,256,256);__parts.glowBall(128,128,54);c.drawImage(scratch,n%6*256,Math.floor(n/6)*256);
   }
   const charge=canvas.toDataURL();const impact=[];
   for(const last of [false,true]){
    c.clearRect(0,0,canvas.width,canvas.height);
    for(let n=0;n<=10;n++){
     const scratch=document.createElement('canvas');scratch.width=scratch.height=256;const ctx=scratch.getContext('2d');
     const t=n/60;window.drawSokidan({ctx,x:270,y:318,target:680,mode:'hit',targetMotion:'idle',fighter(){}},t);
     ctx.clearRect(0,0,256,256);
     const hits=Array.from({length:last?6:1},(_,i)=>({at:i===(last?5:0)?0:-100,x:128,y:128,angle:0}));
     __impact(hits);c.drawImage(scratch,n%6*256,Math.floor(n/6)*256);
    }impact.push(canvas.toDataURL());
   }
   return {comet,charge,impact};
  });
  for(const [name,data]of [['comet',result.comet],['charge',result.charge],['impact',result.impact[0]],['final',result.impact[1]]])await fs.writeFile(path.join(out,name+'.png'),Buffer.from(data.split(',')[1],'base64'));
  await fs.writeFile(path.join(out,'source.json'),JSON.stringify({source:path.relative(root,srcPath).replaceAll('\\','/'),sha256:crypto.createHash('sha256').update(src).digest('hex'),cell:256,columns:6,chargeFrames:21,impactFrames:11,sourceFPS:60,origin:[128,128],chargeWidth:54},null,2));
  console.log('SOKIDAN_SOURCE_OK',cases.length,'solver fixtures; original comet, gold strip and two impact atlases');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
