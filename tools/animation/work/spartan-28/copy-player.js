  const f=drawables(rig,boPose(t),boGeometry);
  left.clearRect(0,0,W,H);
  /*COSTUME*/
  const c=el('stage').getContext('2d'),fx=window.kiBlastFX;
  c.drawImage(art.stage,0,0,960,400);
  renderer.paint({pieces:f.pieces.filter(o=>![11,34,14,20,35].includes(o.part.node))});
  for(const [x,d,img] of [[270,1,left.canvas],[680,-1,off]]){
    c.save();c.translate(x,330);c.scale(d*.52,.52);c.imageSmoothingQuality='high';
    c.drawImage(img,-254,-304,W,H);c.restore();
  }
  for(const dir of [1,-1]){
    const origin=(dir>0?270:680)+dir*palm.reach,wall=(dir>0?680:270)-dir*14;
    const age=t-release,distance=age*2100,travel=Math.abs(wall-origin)-28;
    const y=palm.y;
    fx.muzzle(c,{x:origin,y,dir,age});
    if(age>=0&&distance<travel)fx.projectile(c,{x:origin+dir*distance,y,dir,distance,age});
    c.save();c.translate(wall,y);c.scale(.61,.61);
    fx.impact(c,{x:0,y:0,dir,age:age-travel/2100,ground:(330-y)/.61});
    c.restore();
  }
  const index=shots.findLastIndex(s=>s.local<=t+1e-6),shot=shots[index],im=refs[index];
  const isBo=shot.bo!==undefined;
  const h=W*9/16;
  right.fillStyle='#191d20';right.fillRect(0,0,W,H);
  if(isBo){
    right.save();right.translate((W-H)/2,0);right.scale(H/384,H/384);right.drawImage(im,0,0);
    if(el('study').checked){
      const g=guides[shot.bo];right.lineWidth=4;right.lineCap='round';
      for(let i=0;i<3;i++){right.strokeStyle=['#fff','#ff9177','#7bf1ff'][i];right.stroke(new Path2D(g[i]))}
      right.beginPath();right.arc(g[3],g[4],24,0,2*Math.PI);right.strokeStyle='#fff';right.stroke();
    }
    right.restore();
  }else right.drawImage(im,0,(H-h)/2,W,h);
  window.eyeInsert(c,t-.25);
  if(el('bones').checked)overlay(left,f.world);
  el('label').textContent=t<.25?'忍者舞装 · 待机':t<1.89?'写轮眼 · 开眼':t<2.505?'本回合复制 · 波':'忍者舞装 · 待机';
  el('full').textContent=isBo?'项目 Bo':'究极忍者 2';
  el('shot').textContent=isBo?(shot.bo+1)+'/4'+(t<2||t>=2.505?' 停帧':''):'#'+shot.frame+' · '+shot.time.toFixed(3)+' s';
  el('timeline').value=Math.min(191,Math.floor(t*60+1e-6));el('position').value=t.toFixed(3)+' s';
 }
 el('shotGo').onclick=()=>{play(false);t=2.18;draw()};
