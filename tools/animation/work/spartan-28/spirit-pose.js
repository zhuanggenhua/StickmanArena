// The original sleeve sprites are asymmetrical and their pivots are not
// shoulder joints. Inset the cap inside the shoulder seam for overlap.
// Both anchors are in 05_SPR atlas pixels.
const giSleeves=[
  {id:14,cap:[94,231],cuff:[56,311]},
  {id:20,cap:[61,75],cuff:[125,136]}
];
function giSleevePin(i,world,uv){
 const {id}=giSleeves[i];
 const raw=meshes[rig.draw.find(o=>o.node===id).mesh];
 const [x,y,width,height]=raw.rect;
 return point(world[id],(uv[0]-x-width*raw.pivot[0])/raw.ppu,
   (textures[raw.texture].size[1]-uv[1]-y-height*raw.pivot[1])/raw.ppu);
}
function fitGiSleeve(p,bind,i,q){
 const {id,cap,cuff}=giSleeves[i],{shoulder,elbow}=sealChains[i];
 const w=worldOf(rig,p).world, parent=rig.nodes[id].parent;
 const a=giSleevePin(i,bind,cap),b=giSleevePin(i,bind,cuff);
 const rest=shoulderBasis(shoulder(bind),elbow(bind));
 const now=shoulderBasis(shoulder(w),elbow(w));
 // Rotate the original sleeve as a unit. Preserve inherited scale and shear.
 const local=compose(inverse(rest),bind[id]);
 const start=point(inverse(rest),...a),end=point(inverse(rest),...b);
 const angle=Math.atan2(end[1]-start[1],end[0]-start[0]);
 const center=matrix(start.map(n=>n*(1-q)),-q*angle/radians);
 const aligned=compose(center,compose(matrix(start.map(n=>-n),0),local));
 p[id].sealLocal=compose(inverse(w[parent]),compose(now,aligned));
}
function spiritPose(t,s){
 const p=stockPose(rig,tracks.idle,t<.035?t:.035+Math.max(0,t-2.94)*2.965/(6.4-2.94));
 const q=s.blend;
 if(q<1e-6)return p;
 const w=worldOf(rig,p).world;
 sealLegs(p,s,q,!s.planted);

 sealChains.forEach(({root,shoulder,elbow,forearm,palm},i)=>{
   const a=s.arms[i],base=a.slice(0,2),e=a.slice(2,4);
   const joint=placeSealLink(p,w,root,shoulder,elbow,base,e,q);
   fitGiSleeve(p,w,i,q);
   placeSealLink(p,w,root+2,forearm,palm,e,a.slice(4,6),q,joint);
 });
 // Move the jacket and head from the pelvis. Keep the solved limb
 // sockets in stage space when changing the parent transform.
 const limbs=worldOf(rig,p).world;
 const center=[0,1].map(j=>(s.arms[0][j]+s.arms[1][j])/2);
 const turn=Math.atan2(center[0]-s.hip[0],s.hip[1]-center[1])*q;
 const delta=(from,to,angle)=>compose(matrix([(from[0]+(to[0]-from[0])*q-origin)/viewScale,(ground-from[1]-(to[1]-from[1])*q)/viewScale],-angle/radians),
   matrix([(origin-from[0])/viewScale,(from[1]-ground)/viewScale],0));
 p[3].sealLocal=compose(inverse(w[1]),compose(delta([255,215],s.hip,turn),w[3]));
 const torso=worldOf(rig,p).world;
 for(const id of [6,15,22,26])p[id].sealLocal=compose(inverse(torso[5]),limbs[id]);
 p[30].sealLocal=compose(inverse(torso[5]),compose(delta([254,108],s.head,turn*.62),w[30]));
 p[14].order=14.5;
 if(q>.35){p[44].order=14.25;p[20].order=14.1;}
 if(q>.35){p[45].order=21;p[46].order=22;}
 if(s.nearCrossing){
   p[30].order=15;p[44].order=19;p[14].order=20;
 }else if(t>1.79)p[30].order=23;
 return p;
}
