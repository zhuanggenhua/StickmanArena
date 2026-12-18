async function createSingle(){
 // @shared
 const rifle=action.id==='rifle_shot',ex=rifle||action.id==='ex_shot';
 const celName=n=>(rifle?'rrb407_':'rrb404_')+String(n+(rifle?2:0)).padStart(2,'0');
 const refs=await Promise.all(data.refs.map(async src=>{
  const image=new Image();image.src=src;await image.decode();
  return {image,url:URL.createObjectURL(await (await fetch(src)).blob())};
 }));
 function place(p,n,local,target){
  const w=worldOf(rig,p).world,parent=inverse(w[rig.nodes[n].parent]);
  const a=point(parent,...point(w[n],...local));
  const b=point(parent,(target[0]-origin)/viewScale,(ground-target[1])/viewScale);
  p[n].p=p[n].p.map((x,j)=>x+b[j]-a[j]);
 }
 function legs(p,thigh,knee,foot,target,bend){
  // A rotated shin's original pivot is offset from the round end of
  // the weighted thigh. Close that seam before measuring sole error.
  const rest=p[knee].p.slice(),part=rig.draw.find(o=>o.targets[0]===thigh);
  const mesh=geometry[part.mesh],cap=mesh.vertices.filter((_,i)=>mesh.points[i][1]<30);
  const read=()=>{
   p[knee].p=rest;
   const w=worldOf(rig,p).world,local=inverse(w[rig.nodes[knee].parent]);
   const pts=cap.map(v=>point(local,...skinPoint(part,v,w)));
   const pivot=point(local,...point(w[foot],.08,0));
   p[knee].p=rest.map((x,j)=>x+pts.reduce((s,a)=>s+a[j],0)/pts.length-pivot[j]);
   return screen(point(worldOf(rig,p).world[foot],2.34,0));
  };
  const joint=n=>screen(point(worldOf(rig,p).world[n],0,0));
  const start=p.map(o=>o.r);
  let best;
  for(const seed of [-52,45,0,110,-110]){
   p[thigh].r=start[thigh];p[knee].r=start[knee]+seed;
   for(let step=0;step<18;step++){
    const a=read(),[x,y]=vsub(target,a);
    const dist=Math.hypot(x,y);
    const ankle=joint(foot);
    const score=ex ? Math.max(0,dist-.03)*1000+Math.hypot(...vsub(bend,joint(knee))) :
     dist*12+Math.abs(ankle[0]-target[0])*2+Math.hypot(...vsub(bend,joint(knee)));
    if(!best||score<best.score)best={score,t:p[thigh].r,k:p[knee].r};
    if(dist<.02)break;
    function derivative(n){
     p[n].r+=.1;const d=vsub(read(),a);p[n].r-=.1;return d.map(v=>v*10);
    }
    const [u,v]=derivative(thigh),[s,t]=derivative(knee),det=u*t-v*s;
    if(Math.abs(det)<.001)break;
    const da=(x*t-y*s)/det,db=(u*y-v*x)/det;
    const damp=Math.min(1,20/Math.max(Math.abs(da),Math.abs(db)));
    p[thigh].r+=da*damp;p[knee].r+=db*damp;
   }
  }
  p[thigh].r=best.t;p[knee].r=best.k;read();
 }

 const rest=drawables(rig,stockPose(rig,clip,0),geometry);
 const socket=(n,m)=>point(inverse(rest.world[n]),...point(rest.world[m],0,0));
 const hipSocket=socket(1,4),capeSocket=socket(41,55);
 function poseAt(t){
  const i=Math.min(last,Math.round(t*fps));
  if(cache[i])return cache[i];
  const parts=sampleFrames[i],shaft=parts.draws[0].transform;
  const rot=Math.atan2(shaft[1],shaft[0]);
  const k=rifle?riflePlan(i,rot,data.refTicks[Math.min(i,last-1)]):ex?exPlan(i,rot,data.shots):singlePlan(i,rot);
  if(ex){
   const cel=data.refTicks[Math.min(i,last-1)];
   k.feet=exFeet[cel].map(([hx,hy,tx,ty])=>{
    const side=Math.sign(tx-hx),pitch=Math.atan2(ty-hy,Math.abs(tx-hx));
    return {side,pitch,rise:Math.sin(pitch)*17};
   });
  }
  const [x,y]=k.hip,[sx,sy]=k.shoulder;
  const p=stockPose(rig,clip,0);
  const lean=Math.atan2(sx-x,y-sy)*deg;
  p[4].r-=lean;p[27].r+=lean*.55;
  place(p,1,hipSocket,k.hip);
  legs(p,19,21,22,[ex?298:283,298-(k.feet?.[1].rise||0)],ex?[x+60,y-4]:[x+27,y+22]);
  legs(p,23,25,26,[ex?193:210,298-(k.feet?.[0].rise||0)],[x+(ex?9:-28),y+22]);
  const base=drawables(rig,p,geometry);
  const neck=at(base,5).map((v,j)=>v+.94*(at(base,6)[j]-v));
  p[41].r+=k.lag*.28;place(p,41,capeSocket,neck);
  if(ex){
   // The collar stays attached to the neck while the cloth bends independently.
   k.collar=worldOf(rig,p).world[41];
   const event=data.shots.filter(t=>t<=i).pop();
   const t=event===undefined?i-data.shots[0]:Math.min(i-event,event===data.shots.at(-1)?16:21);
   const weight=rifle?1:Math.max(0,Math.min(1,(i-8)/6,(115-i)/8));
   const pulse=rifle?k.cloth:exBetween([
    [-28,0,0],[-16,-34,-10],[-12,-54,9],[-8,-48,12],[-4,-36,6],
    [0,-76,4],[3,-87,-15],[6,-76,-11],[9,-57,-4],
    [12,-39,3],[17,-39,3],[20,-70,6],[21,-76,4],[39,-34,0]
   ],t);
   p[41].r+=k.lag*.94*(1-weight)+(pulse[1]-k.lag*.28)*weight;
   place(p,41,capeSocket,neck);
   // Narrow the fan at the shoulders. The trailing joints turn later.
   p[55].s=[1-weight*.08,1-weight*.52];
   p[50].s=[1-weight*.31,1];
   p[44].r+=weight*15;p[51].r-=weight*23;
   for(const n of [46,52])p[n].r+=weight*pulse[2]*.55;
   p[47].r-=weight*38;
   p[57].r+=weight*pulse[2]*.4;
  }else for(const n of [44,51,56])p[n].r+=k.lag*.72;
  // Keep the elbow on the same side of the shoulder-wrist line through
  // the wind-up, even where two solutions have identical grip error.
  for(const [j,n] of [36,35].entries()){
   const root=screen(armCap(base.pieces.find(o=>o.part.node===n),true));
   if(ex&&j===0){
    k.armGuide=exRightGuide(data.refTicks[Math.min(i,last-1)],root);
    if(k.armGuide){
     k.elbows[j]=k.armGuide[1];k.goals[j]=k.armGuide[2];
     continue;
    }
   }
   const v=vsub(k.goals[j],root),d=Math.max(.01,Math.hypot(...v));
   const l=j?38:35,b=j?32:46;
   const turn=Math.acos(Math.max(-1,Math.min(1,(d*d+l*l-b*b)/(2*d*l))));
   const r=angle(v)+(j?-turn:turn);
   k.elbows[j]=[root[0]+l*Math.cos(r),root[1]+l*Math.sin(r)];
  }
  if(k.armGuide)fit(p,base,6,8,38,k.goals[0],k.elbows[0],0,k);
  else solve(p,base,6,8,38,k.goals[0],k.elbows[0]);
  solve(p,base,12,14,37,k.goals[1],k.elbows[1]);
  // Rotate the assembled mesh about the grip, preserving local animation.
  const z=2.28,delta=k.angle-rot;
  // rrb404_00 and _19 show the opposite face of the blade.
  const face=ex&&!rifle&&(i<3||i>=127)?-1:1;
  const theta=face===1?delta:k.angle+rot;
  const co=z*Math.cos(theta),si=z*Math.sin(theta);
  const transform=[co,si,-face*si,face*co,k.center[0]-co*shaft[4]+face*si*shaft[5],k.center[1]-si*shaft[4]-face*co*shaft[5]+36];
  k.face=face;
  const ref=ex?data.refTicks[Math.min(i,last-1)]:i<4?0:i<10?1:i<13?2:i<19?3:i<23?4:i<26?5:i<29?6:i<33?7:i<44?8:0;
  return cache[i]=Object.assign(drawables(rig,p,geometry),k,{parts,transform,ref});
 }
 // Solve once outside the playback clock. Do not skip the first wind-up
 // when the browser is still preparing the two-bone constraints.
 for(let i=0;i<=last;i++)poseAt(i/fps);
 // @player
 return {poseAt,play,
  guide(ctx,f){if(ex)drawExRight(ctx,f.armGuide);else singleGuide(ctx,f)},
  equipment(ctx,f){ctx.save();ctx.translate(0,-36);render(ctx,ex&&el('flash').checked?action.frames[f.i]:f.parts,f.transform);ctx.restore()},
  reference(ctx,f){
   const im=refs[f.ref].image;
   const scale=Math.min(455/im.width,321/im.height);
   ctx.save();ctx.imageSmoothingEnabled=ex||f.ref===8;
   ctx.translate((W-im.width*scale)/2,(H-im.height*scale)/2);
   ctx.scale(scale,scale);
   ctx.drawImage(im,0,0);
   if(ex){
    const paper=el('ink').querySelector('canvas').getContext('2d');
    paper.resetTransform();paper.clearRect(0,0,W*2,H*2);
    paper.setTransform(ctx.getTransform());
    drawSourceInk(paper,f.ref);
    el('cel').textContent=celName(f.ref);
    if(el('sketch').checked){
     ctx.fillStyle='rgba(239,233,220,.55)';ctx.fillRect(0,0,im.width,im.height);
     drawSourceInk(ctx,f.ref);
    }
   }
   ctx.restore();
  },
  update(f){
   el('timeline').value=f.i;
   const who=ex?celName(f.ref)+' · '+data.shots.filter(i=>i<=f.i).length+'/'+data.shots.length:f.ref===8?'回收 · MOD rrb202_09':('RO 第 '+(f.ref+1)+' 帧'+(f.i>14&&f.i<22?' · 挥落补间':''));
   el('sample').textContent=(f.i+1)+' / '+(last+1)+' 帧　'+who;
   el('original').href=refs[f.ref].url;
   el('position').value=(f.i/fps).toFixed(3)+' s';
   el('timeline').setAttribute('aria-valuetext',el('position').value);
  }
 };
}
