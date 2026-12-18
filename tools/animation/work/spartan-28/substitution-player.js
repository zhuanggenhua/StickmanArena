  const f=drawables(rig,stockPose(rig,tracks.idle,t%tracks.idle.length),geometry);
  left.clearRect(0,0,W,H);
  /*COSTUME*/
  const c=el('stage').getContext('2d');
  c.drawImage(art.stage,0,0,960,400);
  window.drawAnime({ctx:c,x:270,y:330,target:680,mode:'hit',fighter(x,y,pose,opts){
    c.save();c.translate(x,y);c.globalAlpha=opts.alpha??1;
    if(x===680){
      c.scale(opts.flip?-1:1,1);c.drawImage(art[pose],-75.6,-150.78,151.2,151.2);
    }else{
      c.imageSmoothingQuality='high';c.scale(.52,.52);c.drawImage(left.canvas,-254,-304,W,H);
    }
    c.restore();
  }},'110',t);
  const i=Math.min(shots.length-1,Math.floor(referenceAt(t)*30+1e-6));
  if(el('bones').checked)overlay(left,f.world);
  el('label').textContent='忍者舞装 · 原包待机';
  right.fillStyle='#191d20';right.fillRect(0,0,W,H);right.drawImage(refs[i],0,(H-W*9/16)/2,W,W*9/16);
  el('shot').textContent='#'+i+' · '+(247.5+i/30).toFixed(3)+' s'+(t<.336||t>=.336+shots.length/30?' 停帧':'');
  el('timeline').value=Math.min(duration*60-1,Math.floor(t*60+1e-6));el('position').value=t.toFixed(3)+' s';
 }

