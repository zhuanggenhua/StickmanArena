// The two views share an immutable source frame. Only the left attachment
// transform and the 18_01 joint alignment belong to this project.
async function createFold(){
 // @renderer
 const data=/* @data */;
 const action=resolveMeshGeometries(data.clip);
 const textures=new Map(await Promise.all(Object.entries(data.images).map(async([key,url])=>{
  const image=new Image();image.src=url;await image.decode();return [key,image];
 })));
 const store={image:id=>textures.get(id)};
 const renderer=new SnapshotRenderer();
 const sampleFrames=action.frames.map(frame=>({draws:frame.draws.filter(d=>d.equipmentRole==='weapon')}));
 const length=action.duration, fps=action.fps, last=action.frames.length-1;
 const cache=[];
 const vsub=(a,b)=>[a[0]-b[0],a[1]-b[1]];
 const angle=v=>Math.atan2(v[1],v[0]);
 const at=(f,n)=>screen(point(f.world[n],0,0));
 const deg=180/Math.PI;
 // @lines
 function solve(pose,base,shoulder,elbow,end,goal,bend){
  // The weighted wrist can reach the same point from two elbow branches.
  // Prefer the branch drawn in the guide, independent of playback order.
  const initial=[pose[shoulder],pose[elbow]];
  let best;
  for(const offset of [0,.12,-.12,.24,-.24]){
   pose[shoulder]={...initial[0]};pose[elbow]={...initial[1]};
   const error=fit(pose,base,shoulder,elbow,end,goal,bend,offset);
   if(!best||error<best.error)best={error,upper:pose[shoulder],lower:pose[elbow]};
   if(error<2)break;
  }
  pose[shoulder]=best.upper;pose[elbow]=best.lower;
 }
 function fit(pose,base,shoulder,elbow,end,goal,bend,offset,study=null){
  const a=at(base,shoulder),b=at(base,elbow),c=palm(base,end,.09);
  const arm=vsub(b,a),forearm=vsub(c,b);
  const l1=Math.hypot(...arm),target=angle(vsub(bend,a))+offset;
  const joint=[a[0]+l1*Math.cos(target),a[1]+l1*Math.sin(target)];
  const turn=target-angle(arm);
  pose[shoulder].r-=turn*deg;
  pose[elbow].r-=(angle(vsub(goal,joint))-angle(forearm)-turn)*deg;
  // The original forearms use weighted endpoints and inherited scale. Solve
  // the residual on those vertices; never stretch a limb to reach the prop.
  const {part,mesh}=base.pieces.find(o=>o.part.node===end);
  const upper=base.pieces.find(o=>o.part.node===end-2);
  const shoulderRest=pose[shoulder].p.slice();
  const rest=pose[elbow].p.slice();
  function skin(piece,world){
   return {mesh:piece.mesh,vertices:piece.mesh.vertices.map(v=>skinPoint(piece.part,v,world))};
  }
  function read(){
   pose[shoulder].p=shoulderRest;
   pose[elbow].p=rest;
   let {world}=worldOf(rig,pose);
   const body=inverse(world[rig.nodes[shoulder].parent]);
   const socket=point(body,...armCap(skin(upper,world),true));
   const original=point(body,...armCap(upper,true));
   pose[shoulder].p=shoulderRest.map((v,k)=>v+original[k]-socket[k]);
   world=worldOf(rig,pose).world;
   const parent=inverse(world[rig.nodes[elbow].parent]);
   const upperEnd=point(parent,...armCap(skin(upper,world),false));
   const lowerStart=point(parent,...armCap(skin({part,mesh},world),true));
   pose[elbow].p=rest.map((v,k)=>v+upperEnd[k]-lowerStart[k]);
   world=worldOf(rig,pose).world;
   const vertices=mesh.vertices.map(v=>skinPoint(part,v,world));
   return palm({world,pieces:[{part,mesh,vertices}]},end,.09);
  }
  if(study){
   // Constrain the visible upper arm, then intersect the forearm arc
   // with the grip line. Allow sliding along the local shaft axis.
   const [root,tip,wrist]=study.armGuide;
   const tangent=Math.tan(study.angle);
   const targetAngle=angle(vsub(tip,root));
   for(let j=0;j<8;j++){
    read();
    const cap=screen(armCap(skin(upper,worldOf(rig,pose).world),false));
    const delta=targetAngle-angle(vsub(cap,root));
    pose[shoulder].r-=Math.atan2(Math.sin(delta),Math.cos(delta))*deg;
   }
   // Seed the forward branch from the guide before projecting onto the grip.
   const fore=angle(vsub(wrist,tip))-angle(vsub(read(),tip));
   pose[elbow].r-=Math.atan2(Math.sin(fore),Math.cos(fore))*deg;
   const height=v=>v[1]-study.center[1]-tangent*(v[0]-study.center[0]);
   for(let j=0;j<10;j++){
    const h=height(read());
    if(Math.abs(h)<.02)break;
    pose[elbow].r+=.1;const slope=(height(read())-h)*10;pose[elbow].r-=.1;
    if(Math.abs(slope)<.001)break;
    pose[elbow].r-=Math.max(-25,Math.min(25,h/slope));
   }
   study.goals[0]=read();
   return;
  }
  function slope(n,p){
   pose[n].r+=.1;
   const diff=vsub(read(),p);
   pose[n].r-=.1;
   return diff.map(v=>v*10);
  }
  for(let step=0;step<12;step++){
   const p=read(),[x,y]=vsub(goal,p);
   if(Math.hypot(x,y)<.02)break;
   const [a,b]=slope(shoulder,p),[c,d]=slope(elbow,p);
   const det=a*d-b*c;
   if(Math.abs(det)<.0001)break;
   const ds=(x*d-y*c)/det,de=(a*y-b*x)/det;
   const damp=Math.min(1,18/Math.max(Math.abs(ds),Math.abs(de)));
   pose[shoulder].r+=ds*damp;
   pose[elbow].r+=de*damp;
  }
  const miss=Math.hypot(...vsub(read(),goal));
  const tip=screen(armCap(skin(upper,worldOf(rig,pose).world),false));
  return Math.hypot(...vsub(tip,bend))+(miss>.02?1000*miss:0);
 }
 function poseAt(t){
  const i=Math.min(last,Math.round(t*fps));
  if(cache[i])return cache[i];
  const pose=stockPose(rig,clip,i/fps);
  const base=drawables(rig,pose,geometry);
  const parts=sampleFrames[i];
  const plan=foldDrawing(i,parts);
  solve(pose,base,6,8,38,plan.goals[0],plan.elbows[0]);
  solve(pose,base,12,14,37,plan.goals[1],plan.elbows[1]);
  const f=drawables(rig,pose,geometry);
  return cache[i]=Object.assign(f,plan);
 }
 function render(ctx,frame,camera){
  const view=renderer.sampleFrame(frame,store,multiply([2,0,0,2,0,0],camera),ctx.canvas);
  ctx.drawImage(view,0,0,W,H);
 }
 function play(seek){
  let running=true,t=0,prev=performance.now(),index=-1;
  function set(v){
   t=v;
   const i=Math.min(last,Math.floor(t*fps+1e-6));
   if(i!==index){index=i;seek(i/fps)}
  }
  function run(on){
   running=on;prev=performance.now();el('play').textContent=on?'暂停':'播放';
  }
  function step(n){
   run(false);
   set((el('loop').checked?(n+last+1)%(last+1):Math.min(last,Math.max(0,n)))/fps);
  }
  el('prev').onclick=()=>step(index-1);
  el('next').onclick=()=>step(index+1);
  el('timeline').oninput=e=>step(Number(e.target.value));
  el('play').onclick=()=>{if(!running&&index===last)set(0);run(!running)};
  function tick(now){
   if(running){
    let next=t+Math.max(0,now-prev)*Number(el('rate').value)/1000;
    if(next>=length){
     if(el('loop').checked)next%=length;
     else {next=length;run(false)}
    }
    set(next);
   }
   prev=now;requestAnimationFrame(tick);
  }
  set(0);run(true);requestAnimationFrame(tick);
 }
 return {poseAt,play,
  guide(ctx,f){
   ctx.save();ctx.globalCompositeOperation='destination-in';ctx.globalAlpha=.22;
   ctx.fillRect(0,0,W,H);ctx.restore();
   drawFoldLines(ctx,f);
  },
  reference:(ctx,f)=>render(ctx,action.frames[f.i],cameraFor(action.bounds,W,H,1.15)),
  equipment:(ctx,f)=>render(ctx,f.parts,f.transform),
  update(f){
   el('timeline').value=f.i;
   el('sample').textContent=(f.i+1)+' / '+(last+1)+' 帧';
   el('position').value=(f.i/fps).toFixed(3)+' s';
   el('timeline').setAttribute('aria-valuetext',el('position').value);
  }
 };
}
