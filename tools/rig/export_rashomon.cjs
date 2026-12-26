// Existing V8 composition, split at its actual actor draw boundary.
const fs=require('node:fs/promises'),path=require('node:path'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const {chromium}=require('playwright');
(async()=>{
 const root=path.resolve(__dirname,'../..'),relative='tools/animation/vfx-web/outputs/rashomon-v8.html',src=await fs.readFile(path.join(root,relative),'utf8');
 const out=path.join(root,'assets/presentation/fx/rashomon');await fs.mkdir(out,{recursive:true});
 const a='  if (layered) groundSignal(ctx, t, redrawn);',b='  if (actorVisible) actor(ctx, images, t, redrawn);';
 assert.equal(src.split(a).length,2);assert.equal(src.split(b).length,2);
 // 125 is the caster's sole. Keep the V8 art and timing, but overlap the
 // doors in depth as in mobile #125. At game spacing the old red gate (481)
 // intersected the opponent. Change the emitter too so rubble stays rooted.
 const edges='height: [171, 186, 181][index], width: [128, 136, 134][index],';
 const layout={x:[237,296,355],height:[217,224,219],width:[159,164,162]};
 assert.equal(src.split(edges).length,2);
 const authored=src.replace(edges,Object.entries(layout).map(([k,v])=>k+': ['+v+'][index],').join(' '));
 const stack='farGateOnTop || (flat && !angled) ? formation : formation.toReversed()';
 assert.equal(authored.split(stack).length,2);
 // Record V8's actual paint order. Never substitute the reverse V7 stack.
 const draw='      drawGate(ctx, images, gate, t, block);';
 assert.equal(authored.split(draw).length,2);
 const active='if (formation[settings.index]!==gate) continue;';
 const instrumented=authored.replace(draw,active)
    .replace('if (layered) earthBurst(ctx, gate, t);',active+' if (layered) earthBurst(ctx, gate, t);').replace('for (const gate of drawOrder) {',
    'window.formation=formation;window.poseAt=gatePose;window.order = drawOrder.map(gate=>formation.indexOf(gate)); for (const gate of drawOrder) {').replace(a,'  if (settings.layer === "back") {\n'+a).replace(b,'  }\n  if (settings.layer === "back") { ctx.restore(); return; }\n'+b);
 const selected=JSON.parse(src.split('const selected = ')[1].split(/;\r?\n/)[0].trim());
 assert.deepEqual(selected.slice(15).map(s=>s.frame),[73,78,110,116,125,128,134,149]);
 await fs.writeFile(path.join(root,'tools/animation/outputs/rashomon-formation.json'),
    JSON.stringify(selected.slice(15).map(s=>[s.local,s.frame,s.image])));
 const browser=await chromium.launch({headless:true,executablePath:process.argv[2]});
 try{
  const page=await browser.newPage();await page.route('https://images.fancaps.net/**',r=>r.abort());
  await page.route('**/rashomon-v8.html?export=1',r=>r.fulfill({contentType:'text/html',body:instrumented}));
  await page.goto('http://127.0.0.1:8766/vfx-web/outputs/rashomon-v8.html?export=1');
  await page.waitForFunction(()=>document.body.dataset.ready==='true');
  const layers={};
  for(const [index,layer] of ['base-blue','base-green','front','back'].entries()){
   const result=await page.evaluate(({layer,index})=>{
    const samples=[],bounds=[960,400,0,0],canvas=document.createElement('canvas');canvas.width=960;canvas.height=400;const c=canvas.getContext('2d');
    for(let n=0;n<=68;n++){
     rashomon.frame(c,images,Math.min(2.24,n/30),{stage:'alpha',actorVisible:false,variant:'v8',block:false,layer,index});
     const pixels=c.getImageData(0,0,960,400);samples.push(pixels);
     for(let y=0;y<400;y++)for(let x=0;x<960;x++)if(pixels.data[(y*960+x)*4+3]){
      bounds[0]=Math.min(bounds[0],x);bounds[1]=Math.min(bounds[1],y);bounds[2]=Math.max(bounds[2],x+1);bounds[3]=Math.max(bounds[3],y+1);
     }
    }
    const width=bounds[2]-bounds[0],height=bounds[3]-bounds[1],sheets=[];
    for(let start=0;start<samples.length;start+=32){
     const atlas=document.createElement('canvas');atlas.width=width*4;atlas.height=height*8;const context=atlas.getContext('2d');
     for(let i=0;i<Math.min(32,samples.length-start);i++){
      c.putImageData(samples[start+i],0,0);context.drawImage(canvas,bounds[0],bounds[1],width,height,(i%4)*width,Math.floor(i/4)*height,width,height);
     }sheets.push(atlas.toDataURL());
    }
    return {crop:[bounds[0],bounds[1],width,height],sheets};
   },{layer,index});
   const files=[];
   for(let n=0;n<result.sheets.length;n++){
    const file=`${layer}-${n}.png`;await fs.writeFile(path.join(out,file),Buffer.from(result.sheets[n].split(',')[1],'base64'));files.push(file);
   }
   layers[layer]={crop:result.crop,sheets:files};
  }
  const order=await page.evaluate(()=>window.order);
  assert.deepEqual(order,[0,1,2], 'V8 must draw blue, green, then red');
  const gates=await page.evaluate(()=>window.formation.map(gate=>{
   const image=images[gate.texture],face=document.createElement('canvas');
   face.width=image.width;face.height=image.height;face.getContext('2d').drawImage(image,0,0);
   const poses=Array.from({length:69},(_,i)=>{
    const pose=window.poseAt(gate,Math.min(i/30,2.24),false);
    return pose ? [gate.y-pose.y,gate.height*pose.stretch] : null;
   });
   return {file:gate.texture+'.png',floor:gate.y,poses,png:face.toDataURL()};
  }));
  assert.equal(gates.length,3);
  for(const gate of gates){
   const bytes=Buffer.from(gate.png.split(',')[1],'base64');delete gate.png;
   gate.sha256=crypto.createHash('sha256').update(bytes).digest('hex');
   await fs.writeFile(path.join(out,gate.file),bytes);
  }
  const data={order,gates,source:relative,sha256:crypto.createHash('sha256').update(src).digest('hex'),variant:'v8',duration:2.24,rate:30,frames:69,columns:4,perSheet:32,anchor:[125,329],layout,layers,scope:'V8 独立门面与逐帧升降，地面与岩尘分层。角色来自独立的 05_03 rashomon 骨架源，效果与动作来源分开记录。'};
  await fs.writeFile(path.join(out,'source.json'),JSON.stringify(data,null,2));console.log('RASHOMON_SOURCE_OK',JSON.stringify(layers));
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
