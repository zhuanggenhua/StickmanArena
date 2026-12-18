  const stage=el('stage').getContext('2d');
  rashomon.frame(stage,art,t,{variant:'v8',stage:'classic',drawCaster(ctx){
    // Reference #125: standing figure ~200 px, first gate ~320 px.
    const scale=171*(200/320)/234;
    const x=174-325*scale,y=329-304*scale;
    ctx.save();ctx.fillStyle='#17152066';ctx.beginPath();ctx.ellipse(x+248*scale,330,69*scale,8*scale,0,0,2*Math.PI);ctx.fill();
    ctx.imageSmoothingQuality='high';
    ctx.drawImage(left.canvas,x,y,W*scale,H*scale);ctx.restore();
  }});
  if(el('bones').checked)overlay(left,f.world);
  const index=Math.max(0,shots.findLastIndex(s=>s.local<=t+1e-6)),shot=shots[index];
  const full=refs[index];
  right.save();right.clearRect(0,0,W,H);
  right.scale(1.14,1.14);right.translate(-4,-127);
  right.drawImage(full,0,0);
  if(el('study').checked&&shot.frame<=49){
    const q=guides[shot.frame===36?0:shot.frame<39?1:2];
    right.lineJoin=right.lineCap='round';
    for(const [key,color] of Object.entries({legs:'#ffda71',body:'#fff',near:'#ff765d',far:'#67d9ff',head:'#fff'})){
      const path=key==='head'?new Path2D():new Path2D(q[key]);
      if(key==='head')path.arc(...q.head,15,0,Math.PI*2);
      right.setLineDash(key==='legs'||key==='far'?[5,4]:[]);
      right.strokeStyle='#10151b';right.lineWidth=5;right.stroke(path);
      right.strokeStyle=color;right.lineWidth=2.5;right.stroke(path);
    }
  }
  right.restore();
  el('shot').textContent='#'+shot.frame+' · '+((shot.frame-1)/30).toFixed(3)+' s';
  el('timeline').value=Math.min(149,Math.floor(t*60+1e-6));
  el('position').value=t.toFixed(3)+' s';
 }
 el('full').onclick=e=>{
   e.preventDefault();
   const frame=refs[Math.max(0,shots.findLastIndex(s=>s.local<=referenceAt(t)+1e-6))];
   const tab=window.open('about:blank','_blank');
   if(tab){tab.opener=null;tab.document.body.append(frame.cloneNode());}
 };
 el('full').href='#';
 function play(on){running=on;previous=performance.now();el('play').textContent=running?'暂停':'播放'}
 const count=duration*60;
 function seek(i){play(false);t=(el('loop').checked?(i+count)%count:Math.max(0,Math.min(count-1,i)))/60;draw()}
 el('prev').onclick=()=>seek(Math.ceil(t*60-1e-6)-1);
 el('next').onclick=()=>seek(Math.floor(t*60+1e-6)+1);
 el('timeline').oninput=e=>seek(+e.target.value);
 el('play').onclick=()=>{if(!running&&t>=(count-1)/60)t=0;play(!running)};
 el('contact').onclick=()=>{play(false);t=landmarks[0];draw()};
 el('rise').onclick=()=>{play(false);t=landmarks[1];draw()};
 el('bones').onchange=el('study').onchange=draw;
 function tick(now){
   if(running&&!document.hidden){
     t+=Math.max(0,now-previous)*Number(el('rate').value)/1000;
     if(t>=duration){if(el('loop').checked)t%=duration;else{t=(count-1)/60;play(false)}}
     draw();
   }
   previous=now;requestAnimationFrame(tick);
 }
 draw();requestAnimationFrame(tick)
}
async function decode(input){
 const result={};
 await Promise.all(Object.entries(input).map(async ([k,url])=>{
   const img=new Image();img.src=url;await img.decode();result[k]=img;
 }));
 return result;
}
init().catch(e=>{el('position').value=e.message;console.error(e)});
