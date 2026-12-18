  const stage=el('stage').getContext('2d');
  const mobile=el('take').value!=='prior';
  (mobile?effect.column:effect.old).draw(stage,Math.min(t,4.6));
  const measured=['v6','v7'].includes(el('take').value);
  if(measured||el('take').value==='v5'){
    // Contact shadows follow the projected sole, inside the existing stage shadow.
    const angle=measured?legPlan(t,1).pitch:castStance(t)[5]*Math.PI/180;
    for(const [x,y,a] of [[222,303,0],[(measured?289:290)+5*Math.cos(angle),303+4*Math.sin(angle),angle]]){
      stage.save();stage.translate(245+(x-254)*.52,318+(y-303)*.52);
      stage.rotate(a);stage.scale(9,3);
      const g=stage.createRadialGradient(0,0,0,0,0,1);
      g.addColorStop(0,'rgba(15,16,20,.48)');g.addColorStop(1,'rgba(15,16,20,0)');
      stage.fillStyle=g;stage.fillRect(-1,-1,2,2);stage.restore();
    }
  }
  stage.imageSmoothingQuality='high';
  stage.drawImage(left.canvas,245-254*.52,318-303*.52,W*.52,H*.52);
  if(mobile){
    const hand=screen(point(f.world[19],2.32,0));
    effect.field(stage,t,effect.track.at(t),[245+(hand[0]-254)*.52-5,318+(hand[1]-303)*.52],el('take').value);
  }
  if(el('bones').checked)overlay(left,f.world);
  const current=sourceTime(t);
  const index=Math.max(0,shots.findLastIndex(s=>s.local<=current+1e-6)),shot=shots[index];
  const hidden=[9,10,17,18,19].includes(index);
  el('label').textContent=el('plan').checked?'目标线稿'+(hidden?'（推定）':'')+'　·　当前舞装':'忍者舞装';
  if(el('plan').checked){
    // Independent, manually placed landmarks. Camera and costume render stay unchanged.
    const copy=effect.poseBuffer??=document.createElement('canvas');
    if(copy.width!==left.canvas.width||copy.height!==left.canvas.height){
      copy.width=left.canvas.width;copy.height=left.canvas.height;
    }
    copy.getContext('2d').clearRect(0,0,copy.width,copy.height);
    copy.getContext('2d').drawImage(left.canvas,0,0);
    left.clearRect(0,0,W,H);left.drawImage(copy,130,0,W,H);
    left.save();left.translate(-124,0);
    const keys=[
      // head, rear shoulder/elbow/wrist, front shoulder/elbow/wrist, pelvis, knees
      [254,106,238,149,226,183,219,230,269,149,280,182,278,230,253,212,239,249,268,249],
      [262,108,240,149,225,180,226,228,273,147,298,164,286,117,253,213,238,249,271,249],
      [250,106,234,148,225,182,217,229,267,151,277,184,275,231,252,212,237,249,268,249],
      [255,109,236,150,222,181,218,229,268,146,292,169,281,122,252,214,237,249,268,249],
      [259,110,237,150,225,182,212,228,271,149,283,182,261,224,252,214,238,249,270,249]
    ];
    const [x,y,a,b,c,d,e,g,h,i,j,k,l,m,n,o,r,s,u,v]=keys[index<5?0:index<7?3:index<20?1:index===20?4:2];
    left.lineJoin=left.lineCap='round';left.lineWidth=4;
    if(hidden)left.setLineDash([6,7]);
    function chain(color,...pts){
      left.strokeStyle=color;left.beginPath();
      for(let z=0;z<pts.length;z+=2)left.lineTo(pts[z],pts[z+1]);left.stroke();
      for(let z=2;z<pts.length-2;z+=2){
        left.beginPath();left.arc(pts[z],pts[z+1],4,0,Math.PI*2);left.fillStyle='#fff';left.fill();left.lineWidth=2;left.stroke();left.lineWidth=4;
      }
    }
    const moving=el('take').value==='v5';
    const [,sx,sy,kl,kr,pitch]=castStance(t);
    const legs=measured?[legPlan(t,0),legPlan(t,1)]:null;
    const px=measured?(legs[0].hip[0]+legs[1].hip[0])/2:moving?253+sx:n,
          py=measured?(legs[0].hip[1]+legs[1].hip[1])/2:moving?215+sy:o;
    chain('#26242a',x,y,(a+h)/2,(b+i)/2,px,py);
    chain('#26242a',a,b,h,i);
    if(measured){
      chain('#26242a',...legs[0].hip,...legs[1].hip);
      for(const [side,q] of legs.entries()){
        chain('#26242a',...q.hip,...q.knee,q.x,q.y,q.x+(side?1:-1)*14*Math.cos(q.pitch),q.y+14*Math.sin(q.pitch));
      }
    }else if(moving){
      const angle=pitch*Math.PI/180;
      chain('#26242a',px,py,231+kl,246,227,303,214,303);
      chain('#26242a',px,py,276+kr,246,290,303,290+13*Math.cos(angle),303+10*Math.sin(angle));
    }else{
      chain('#26242a',n,o,r,s,227,303,214,303);
      chain('#26242a',n,o,u,v,282,289,290,303);
    }
    left.beginPath();left.arc(x,y,37,0,Math.PI*2);left.fillStyle='#fff';left.fill();left.stroke();
    chain('#bd4836',a,b,c,d,e,g);
    chain('#14668f',h,i,j,k,l,m);
    left.restore();
  }
  right.save();right.clearRect(0,0,W,H);
  if(el('whole').checked){
    const scale=W/refs[index].width;
    right.fillStyle='#191c20';right.fillRect(0,0,W,H);
    right.translate(0,(H-refs[index].height*scale)/2);right.scale(scale,scale);
  }else{right.scale(2,2);right.translate(-19,-80)}
  right.drawImage(refs[index],0,0);
  if(el('study').checked&&(index<=8||index>=11&&index<=16||index>=20)){
    const q={...guides[index<5?0:index<7?3:index<17?1:index===20?4:2]};
    if(measured){
      const pts=legStudy(shot.local);
      q.legs='M'+pts.slice(0,8).join(' ')+' M'+pts.slice(8).join(' ')+' M'+pts.slice(0,2).join(' ')+' L'+pts.slice(8,10).join(' ');
    }
    right.lineJoin=right.lineCap='round';
    for(const [key,color] of Object.entries({legs:'#ffda71',body:'#fff',near:'#ff765d',far:'#67d9ff',head:'#fff'})){
      const path=key==='head'?new Path2D():new Path2D(q[key]);
      if(key==='head')path.arc(...q.head,8,0,Math.PI*2);
      right.strokeStyle='#10151b';right.lineWidth=2.8;right.stroke(path);
      right.strokeStyle=color;right.lineWidth=1.5;right.stroke(path);
    }
  }
  right.restore();
  el('shot').textContent='#'+index+' · '+shot.local.toFixed(3)+' s';
  el('timeline').value=Math.min(299,Math.floor(t*60+1e-6));
  el('position').value=t.toFixed(3)+' s';
 }
 el('whole').onchange=draw;
 el('plan').onchange=draw;
 el('fade').onclick=()=>{play(false);t=2.72;draw()};
 el('take').onchange=()=>{const old=el('take').value==='prior';landmarks[0]=old?.32:.46;landmarks[1]=old?.86:1.19;el('rise').textContent=old?'起燃':'爆燃';draw()};
 el('burn').onclick=()=>{play(false);t=1.79;draw()};
 const popup=document.createElement('dialog');
 popup.innerHTML='<form method="dialog"><button>关闭</button> <a>下载 PNG</a></form><img alt="天照舞台全幅" style="display:block;max-width:100%;margin-top:8px">';
 document.body.append(popup);
 el('save').onclick=()=>{
   play(false);
   const link=popup.querySelector('a');
   popup.querySelector('img').src=link.href=el('stage').toDataURL('image/png');
   link.download='amaterasu-'+el('take').value+'-'+Math.round(t*1000)+'.png';
   popup.showModal();
 };
 el('compare12').onclick=()=>{
   play(false);
   let lo=0,hi=duration;
   for(let i=0;i<24;i++){
     const mid=(lo+hi)/2;
     if(sourceTime(mid)<shots[12].local)lo=mid;else hi=mid;
   }
   t=hi;draw();
 };
 function poseTime(t){
   if(t<.33)return t*.218/.33;
   if(t<1.26)return .218;
   if(t<1.44)return .94+(t-1.26)*.175/.18;
   return 1.115+(t-1.44)*3.885/3.56;
 }
 function sourceTime(time){
   if(el('take').value!=='prior')return Math.min(time,4.46);
   const points=[[0,0],[.45,.7],[.72,.99],[.86,1.12],[.88,1.19],[.96,1.32],[1.2,1.59],[1.65,1.8],[2.65,2.65],[3.25,3.3],[4.6,4.4],[5,4.46]];
   const i=points.findIndex(v=>v[0]>time);
   if(i<1)return 4.46;
   const [a,x]=points[i-1],[b,y]=points[i];
   return x+(time-a)/(b-a)*(y-x);
 }
 async function makeFire(art){
   const model=AmaterasuModel,track=model.createTrack(),cast=model.createCast({targetAt:t=>track.at(t)});
   const blank=document.createElement('canvas');blank.width=blank.height=2;
   const scene={...model.layout,stage(c){c.drawImage(art.stage,0,0,960,400)},
     fighterFrame(role,pose){return role==='caster'?blank:art['target-'+pose]}};
   // One flash clock in the post pass. The stock ignition flash peaks too early.
   const settings={targetAt:t=>track.at(t),releaseAt:2.39,ignitionFlash:false};
   const columnCast=model.createCast({...settings,igniteAt:.955});
   const plumeCast=model.createCast({...settings,igniteAt:.815});
   const useColumn=()=>el('take').value==='v7';
   const old=await AmaterasuVolumeEffect.create('arena',scene,{track,cast});
   const column=await AmaterasuEffect.create('arena',scene,{track,useColumn,cast:{
     sample:t=>(useColumn()?plumeCast:columnCast).sample(t),
     get revision(){return el('take').value}
   }});
   return {old,column,field:eyeField(art.eye),track};
 }
