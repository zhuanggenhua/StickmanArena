async function createBurst(){
 // @shared
 const refs=await Promise.all(data.refs.map(async src=>{const im=new Image();im.src=src;await im.decode();return im}));
 const ex=true; // Prioritize the authored knee branch in the shared leg solver.
 // @bind
 // @player
 const clamp=(x,a,b)=>Math.min(b,Math.max(a,x));
 // @fx
 const poses=new Map(),beats=[96,122,129,136,143,150,157,165];
 function pose(id){
  if(poses.has(id))return poses.get(id);
  const g=sketch(id),p=stockPose(rig,clip,0);
  p[4].r-=(g.body+Math.PI/2)*deg;
  place(p,1,hipSocket,g.hip);
  legs(p,19,21,22,g.f2,g.k2);
  legs(p,23,25,26,g.f1,g.k1);
  const base=drawables(rig,p,geometry);
  const neck=at(base,5).map((v,j)=>v+.94*(at(base,6)[j]-v));
  place(p,41,capeSocket,neck);
  const collar=worldOf(rig,p).world[41];
  const chain=n=>screen(point(collar,...socket(41,n)));
  p[41].r-=(g.cloth-dir(chain(55),chain(58)))*deg;
  place(p,41,capeSocket,neck);
  p[55].s=[.94,.62];p[44].r+=19;p[51].r-=24;p[47].r-=18;
  // Align the weighted cloth, including its authored folds, around the collar.
  const clothPoints=drawables(rig,p,geometry).pieces.filter(o=>capeIds.includes(o.part.node))
   .flatMap(o=>o.vertices.map(v=>screen(v)));
  const mean=clothPoints.reduce((a,v)=>[a[0]+v[0]-neck[0],a[1]+v[1]-neck[1]],[0,0]);
  p[41].r-=(g.cloth-Math.atan2(mean[1],mean[0]))*deg;
  place(p,41,capeSocket,neck);
  const goals=g.hands;
  for(const j of [0,1]){
   solve(p,base,j?12:6,j?14:8,j?37:38,goals[j],g.elbows[j]);
  }
  const feet=g.toes.map(d=>{
   const side=Math.cos(d)<0?-1:1;
   return {side,pitch:Math.atan2(Math.sin(d),Math.abs(Math.cos(d)))};
  });
  const q=Object.assign(drawables(rig,p,geometry),{g,collar:worldOf(rig,p).world[41],goals,nearSleeve:true,feet,planted:true});
  const floor=Math.max(...[22,26].map(n=>screen(point(q.world[n],2.34,0))[1]));
  q.anchor=g.airborne?302:floor;
  poses.set(id,q);return q;
 }
 const enemy=drawables(rig,stockPose(rig,clip,0),geometry);
 function poseAt(t){
  const i=Math.min(last,Math.round(t*fps)),ref=data.refTicks[Math.min(i,last-1)];
  const q=pose(ref),frame=action.frames[i],g=q.g;
  const [root,other,target]=frame.roots;
  const ramp=(a,b)=>{const n=clamp((i-a)/(b-a),0,1);return n*n*(3-2*n)};
  const follow=ramp(99,109)*(1-ramp(165,192));
  const x=127+(root[0]-383)-follow*66,y=262+root[1]-111;
  const beat=beats.findLastIndex(v=>v<=i),age=beat<0?-1:i-beats[beat];
  const impact=age<0?0:Math.max(0,1-age/10)**1.6;
  const camera=[1,0,0,1,127-383,262-111];
  const fx={t:i,beat,age,impact,scale:1,origin:[127,262],contact:[247,231],launch:clamp((i-89)/7,0,1)*(1-clamp((i-101)/23,0,1))};
  const op=[127+other[0]-383,262+target[1]-100.44];
  const shot={t:i,stage:ramp(5,25)*(1-ramp(204,239)),portrait:ramp(5,20)*(1-ramp(53,72)),punch:impact,sign:1,ground:[op[0],262],camera};
  return {...q,i,ref,x,y,camera,fx,op,shot,follow,
   back:{draws:frame.draws.filter(d=>d.layer==='effect'&&!d.node.endsWith('/Spiral'))},
   front:{draws:frame.draws.filter(d=>d.node.endsWith('/Spiral'))}};
 }
 function stage(c,f,r,off){
  const {i,fx,op,shot}=f,show=el('flash').checked;
  if(show&&shot.stage){
   skillBackdrop(c,W,H,shot);
   if(shot.portrait){
    const close=pose(4);
    r.paint({pieces:outfit(close,0)});
    c.save();c.globalAlpha=shot.portrait;
    const travel=clamp((i-5)/67,0,1);
    c.translate(91+78*travel,123+17*travel);
    c.scale(1.87+.23*travel,1.87+.23*travel);c.translate(-close.g.head[0],-close.g.head[1]);
    c.drawImage(off,0,0,W,H);c.restore();
   }
  }
  c.save();
  if(!show&&!el('dummy').checked){c.save();c.translate(10,0);return}
  const zoom=1+.22*f.follow+(show?.035*fx.impact:0);
  if(show)c.globalAlpha=1-shot.portrait;
  c.translate(260-61*clamp((i-165)/36,0,1),210);c.scale(zoom,zoom);c.translate(-260,-210);
  if(el('dummy').checked){
   r.paint(enemy);c.save();c.translate(op[0]+fx.impact*6,op[1]);c.rotate(fx.impact*.18+Math.max(0,262-op[1])*.005);
   c.scale(.50,.50);c.drawImage(off,-254,-307,W,H);c.restore();
  }
  if(show){
   if(i>=89&&i<175)burstSurge(c,W,H,fx,true);
   if(f.back.draws.length)render(c,f.back,f.camera);
  }
  c.save();c.translate(f.x,f.y);c.scale(.56,.56);c.translate(-250,-f.anchor);
 }
 function finish(c,f){
  const show=el('flash').checked;
  if(show&&f.front.draws.length)render(c,f.front,[1,0,0,1,-256,127]);
  if(show&&f.fx.impact)burstStrike(c,f.fx);
  c.restore();
  if(show&&f.shot.stage)skillForeground(c,W,H,{title:'花瓣突进',beats,landing:207},f.shot);
 }
 return {poseAt,stage,finish,play,
  guide(c,f){ink(c,f.ref)},
  equipment(c,f){
   const g=f.g,parts=sampleFrames[f.i],a=parts.draws[0].transform;
   const angle=g.axis-g.face*Math.atan2(a[1],a[0]),u=2.14*Math.cos(angle),v=2.14*Math.sin(angle);
   const [x,y]=g.center;
   render(c,parts,[u,v,-v*g.face,u*g.face,x-u*a[4]+v*g.face*a[5],y-v*a[4]-u*g.face*a[5]]);
  },
  reference(c,f){
   const im=refs[f.ref];c.save();c.translate(60,10);c.scale(2,2);
   c.drawImage(im,0,6,200,163);c.restore();
  },
  update(f){
   showStudy(f.ref);
   el('timeline').value=f.i;el('position').value=(f.i/60).toFixed(3)+' s';
   el('sample').textContent=(f.i+1)+' / 293 帧　'+data.names[f.ref]+' · '+action.events.filter(e=>e.time<=f.i/60+.00001).at(-1).name;
   el('original').href=refs[f.ref].src;
  }
 };
}
