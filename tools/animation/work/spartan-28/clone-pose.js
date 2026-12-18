// 05_03: bind in the existing two-bone skin. Measure the visible caps, not
// the helper bones inside the sleeves. Project each chain in its parent space.
function sealEase(a,b,t){
 const x=Math.max(0,Math.min(1,(t-a)/(b-a)));
 return x*x*(3-2*x);
}
const sealChains=[[6,44,46],[15,43,45]].map(([root,upper,lower])=>({
 root,shoulder:kneePin(upper,217,19),elbow:kneePin(upper,22,19),
 forearm:kneePin(lower,217,19),palm:kneePin(lower,18,19)
}));
function sealBasis(a,b){
 const dx=b[0]-a[0],dy=b[1]-a[1],len=Math.hypot(dx,dy);
 return [dx,dy,-dy/len,dx/len,...a];
}
function placeSealLink(p,w,id,a,b,start,end,amount,joint=null,contact=null){
 const from=a(w),to=b(w);
 const x=screen(from),y=screen(to);
 const ra=Math.atan2(y[1]-x[1],y[0]-x[0]);
 const rb=Math.atan2(end[1]-start[1],end[0]-start[0]);
 const angle=ra+amount*Math.atan2(Math.sin(rb-ra),Math.cos(rb-ra));
 const len=(1-amount)*Math.hypot(y[1]-x[1],y[0]-x[0])+amount*Math.hypot(end[1]-start[1],end[0]-start[0]);
 const u=joint?(joint[0]-origin)/viewScale:from[0]+amount*(start[0]-x[0])/viewScale;
 const v=joint?(ground-joint[1])/viewScale:from[1]-amount*(start[1]-x[1])/viewScale;
 const finish=contact?[(contact[0]-origin)/viewScale,(ground-contact[1])/viewScale]:[u+len*Math.cos(angle)/viewScale,v-len*Math.sin(angle)/viewScale];
 const target=sealBasis([u,v],finish);
 const transform=compose(target,inverse(sealBasis(from,to)));
 const parent=worldOf(rig,p).world[rig.nodes[id].parent];
 // Length is projected, thickness is constant. Preserve the existing
 // children, bind offsets, weights and draw order within each limb.
 p[id].sealLocal=compose(inverse(parent),compose(transform,w[id]));
 return screen(finish);
}
const sealThighs=[kneePin(39,19,120),kneePin(40,19,120)];
// 05_03 sleeves 01_9 / 01_0 are rigid children of arm02. Only the
// front one has a local adjustment track. 05_Running at its loop seam
// supplies the lifted shoulder, 05_Walk the relaxed, moving shoulder.
const movingCloth05=stockPose(rig,tracks.walk,0);
const nearSleeveRest=movingCloth05[14];
const nearSleeveLift=stockPose(rig,tracks.run,0)[14];
function shoulderBasis(a,b){
 const dx=b[0]-a[0],dy=b[1]-a[1],len=Math.hypot(dx,dy);
 return [dx/len,dy/len,-dy/len,dx/len,...a];
}
function fitSealSleeve(p,bind,index,weight){
 const {shoulder,elbow}=sealChains[index],id=index?20:14;
 const parent=rig.nodes[id].parent,w=worldOf(rig,p).world;
 const s=shoulder(w),e=elbow(w);
 const rest=shoulderBasis(shoulder(bind),elbow(bind)),now=shoulderBasis(s,e);
 let local=matrix(p[id].p,p[id].r,p[id].s);
 if(!index){
   const high=sealEase(-.38,.54,now[1]);
   const adjust=(v,a,b)=>v+weight*(a+(b-a)*high-v);
   const pos=p[id].p.map((v,j)=>adjust(v,nearSleeveRest.p[j],nearSleeveLift.p[j]));
   local=matrix(pos,adjust(p[id].r,nearSleeveRest.r,nearSleeveLift.r),p[id].s);
 }
 // Projected upper arms shorten in front of the camera. Transfer the
 // shoulder's rotation and translation only, never its projected stretch.
 const sleeve=compose(compose(now,inverse(rest)),compose(bind[parent],local));
 p[id].sealLocal=compose(inverse(w[parent]),sleeve);
}
function sealLegs(p,study,weight,air=false){
 // Turn during the unweighted part of the step. Keep shoe size and ankle
 // orientation independent of the projected calf length.
 const planted=!air&&weight>.72;
 if(planted)setFootFacing05(p,{left:-1,right:1});
 const w=worldOf(rig,p).world;
 kneeCaps.forEach(([id,upper,lower],i)=>{
   const {id:ankle}=ankles05[i];
   const [x,y,kx,ky,ax,ay]=study.legs[i];
   const joint=placeSealLink(p,w,id,sealThighs[i],upper,[x,y+4],[kx,ky],weight);
   const at=w=>point(w[ankle],0,0);
   const contact=screen(at(w));
   contact[0]+=(ax-contact[0])*weight;
   const step=sealEase(.32,.72,weight)*(1-sealEase(.72,1,weight));
   if(air)contact[1]+=(ay-contact[1])*weight;
   else contact[1]=i?ay:(planted?ay:289.25)-step*4;
   placeSealLink(p,w,id+2,lower,at,[kx,ky],[ax,ay],weight,joint,contact);
   const world=worldOf(rig,p).world;
   const old=w[ankle],m=world[ankle];
   if(air){
     // Rotate the stock foot around the ankle; cancel projected shin scale.
     const rest=Math.atan2(old[1],old[0]);
     // The toe contact is (.63,-.23) from the pivot, as in sealTransition.
     const target=Math.atan2(ay-study.legs[i][7],study.legs[i][6]-ax)+Math.atan2(.23,.63);
     const desired=rest+weight*Math.atan2(Math.sin(target-rest),Math.cos(target-rest));
     // Keep the short integrated heel from pinching into the calf.
     const base=Math.atan2(m[1],m[0]);
     const bend=Math.atan2(Math.sin(desired-base),Math.cos(desired-base));
     const angle=base+Math.max(-42*radians,Math.min(42*radians,bend));
     const foot=matrix(m.slice(4),angle/radians,[Math.hypot(old[0],old[1]),Math.hypot(old[2],old[3])]);
     p[ankle].sealLocal=compose(inverse(world[rig.nodes[ankle].parent]),foot);
     return;
   }
   const shoe=planted?matrix(m.slice(4),i?0:180,[Math.hypot(old[0],old[1]),(i||!planted?1:-1)*Math.hypot(old[2],old[3])]):[...old.slice(0,4),...m.slice(4)];
   p[ankle].sealLocal=compose(inverse(world[rig.nodes[ankle].parent]),shoe);
 });
}

function clonePose(t){
 const entry=sealFrames[0]/60,end=sealFrames.at(-1)/60,release=end+.37;
 const p=stockPose(rig,tracks.idle,t<=.1?t:.1+Math.max(0,t-release)*.9/(2.7-release));
 if(t<=.1||t>=release)return p;
 const study=sealSample(t),weight=sealEase(.1,entry,t)*(1-sealEase(end,release,t));
 const drop=study.head[1]-110;
 p[3].p[1]-=drop*weight/viewScale;
 p[30].r+=weight*(2-drop*.5);
 if(weight<.000001)return p;
 // The 05 action clips settle the hem at the same neutral angle as
 // Walk. Keep the collar weighted to its own neck, not either sleeve.
 p[38].r+=(movingCloth05[38].r-p[38].r)*weight;
 sealLegs(p,study,weight);
 const w=worldOf(rig,p).world;
 p.sign=[];
 sealChains.forEach(({root,shoulder,elbow,forearm,palm},i)=>{
   const line=study.arms[i],s=line.slice(0,2),e=line.slice(2,4);
   const hand=[line[6]*.8+line[4]*.2,line[5]*.82+line[7]*.18];
   const joint=placeSealLink(p,w,root,shoulder,elbow,s,e,weight);
   fitSealSleeve(p,w,i,weight);
   // Blend the position of the forearm from the actual elbow socket.
   const tip=placeSealLink(p,w,root+2,forearm,palm,e,hand,weight,joint);
   const fingers=sealEase(.29,entry,t)*(1-sealEase(end,end+.14,t));
   if(fingers>0)p.sign.push([tip,tip.map((v,j)=>v+(line[6+j]-hand[j])*fingers)]);
 });
 // Keep the far sleeve behind the torso (13 < 14). The near sleeve
 // stays above the jacket but passes under the chin on this frontal pose.
 p[14].order=14.5;
 // Switch the forearms while clear of the jacket, not on the first
 // frame of the blend when they still overlap the original sleeve.
 if(t>=.2&&t<release-.11){p[45].order=20;p[46].order=21}
 return p;
}
// 05 has no individual digits. The tip strokes belong to the seal only.
function drawSealDigits(ctx,pose){
 if(!pose.sign)return;
 ctx.save();ctx.lineCap='round';
 const joined=pose.sign.length===2&&Math.abs(pose.sign[0][1][0]-pose.sign[1][1][0])<8;
 for(const width of joined?[8,4.4]:[4.4]){
   ctx.lineWidth=width;ctx.strokeStyle=width===8?'#ed9444':'#08080a';
   for(const [start,tip] of pose.sign){
     ctx.beginPath();ctx.moveTo(...start);ctx.lineTo(...tip);ctx.stroke();
   }
 }
 ctx.restore();
}


