// #0-4 neutral / #5 lift / #8 press / #12 hold / #20 wrist drop / #21 recover.
// t, hip x/y, lean, nod, screen left upper/lower, screen right upper/lower
const eyeKeys=[
 [0,0,0,0,0,108,95,76,-279],
 [.235,0,0,0,0,108,95,76,-279],
 [.285,0,1,0,3,110,96,51,-176],
 [.330,0,2,1,6,113,97,35,-112],
 [.530,3,6,5,11,110,93,18,-112],
 [.790,4,6,6,12,109,90,17,-112],
 [1.055,3,5,5,9,110,92,18,-112],
 [1.195,2,7,6,12,111,94,20,-112],
 [1.26,1,5,4,7,110,98,43,-162],
 [1.32,0,2,1,4,108,103,66,-237],
 [1.39,-1,1,-2,2,108,101,73,-269],
 [1.60,0,0,0,0,108,95,76,-279],
 [5,0,0,0,0,108,95,76,-279]
];
// Hand landmarks measured in cast.gif, relative to the stage, not the camera.
// time, pelvis dx/dy, left knee dx, right knee dx, right shoe pitch.
// The heel stays on the floor. A forward-facing toe projects below that line.
const stanceKeys=[
 [0,0,0,0,0,55],[.26,0,0,0,0,55],
 [.33,3,1,3,7,29],[.46,8,1.8,8,12,11],
 [.53,9,2,9,13,9],[1.06,9,2,9,13,9],
 [1.19,9,2,9,13,9],[1.26,6,1.5,6,10,18],
 [1.32,2,1,2,4,39],[1.39,0,0,0,0,55],[5,0,0,0,0,55]
];
function castStance(t){
 const k=stanceKeys.findIndex(row=>row[0]>t);
 if(k<1)return stanceKeys[0];
 const a=stanceKeys[k-1],b=stanceKeys[k],u=(t-a[0])/(b[0]-a[0]);
 return a.map((v,i)=>v+(b[i]-v)*u*u*(3-2*u));
}
// cast.gif pixel coordinates, screen left then right: hip, knee, ankle, toe.
// #30 follows the marked axes. Repeat unobscured holds across the flashes.
const restLegs=[138,174,131,198,129,227,119,230,151,174,157,199,170,225,174,232];
const pressLegs=[145,174,135,198,126,227,119,231,154,174,163,196,163,228,173,231];
const legMarks=[
 [4,restLegs],
 [5,[139,174,132,198,128,227,119,230,152,174,160,198,165,227,173,231]],
 [7,pressLegs],[16,pressLegs],[18,pressLegs],
 [20,[139,174,132,198,128,227,119,230,152,174,160,199,168,226,174,232]],
 [21,restLegs],[30,restLegs],[60,restLegs]
];
function legStudy(t){
 const j=legMarks.findIndex(([i])=>shots[i].local>t);
 if(j<=0)return restLegs;
 const [a,A]=legMarks[j-1],[b,B]=legMarks[j];
 const u=(t-shots[a].local)/(shots[b].local-shots[a].local);
 return A.map((x,i)=>x+(B[i]-x)*u*u*(3-2*u));
}
function legPlan(t,side,A=38,B=52,skin=false){
 const [hx,hy,kx,ky,ax,ay,tx,ty]=legStudy(t).slice(side*8);
 // 05_03 mesh centre axes differ from joint-to-joint axes (see check-stance.cjs).
 const thigh=Math.atan2(ky-hy,kx-hx)+(skin?(side?-5.94:1.8)*radians:0);
 const shin=Math.atan2(ay-ky,ax-kx)+(skin?(side?-.3:.24)*radians:0);
 const pitch=side?Math.atan2(ty-ay,tx-ax):0;
 const x=side?289:227,y=296.8-2.6*Math.sin(pitch);
 const knee=[x-B*Math.cos(shin),y-B*Math.sin(shin)];
 const hip=[knee[0]-A*Math.cos(thigh),knee[1]-A*Math.sin(thigh)];
 return {hip,knee,x,y,pitch,thigh,shin};
}
// Keep the original atlas. The mixed shin/ankle weights on the toe fan
// otherwise shear the shoe when the shin and foot nearly line up.
function castGeometry(base){
 const out={...base};
 for(const node of [41,42]){
   const key=rig.draw.find(o=>o.node===node).mesh, raw=meshes[key];
   const indices=[];
   for(let i=0;i<raw.indices.length;i+=3){
     const tri=raw.indices.slice(i,i+3);
     if(tri.every(j=>raw.points[j][1]>48))indices.push(...tri);
   }
   const n=raw.points.length;
   // Join the shin to the heel centre. The overlap samples only the
   // straight shin strip, never a second copy of the forefoot.
   indices.push(26,n+1,20,n+1,n,20,n+2,n+5,n+4,n+2,n+4,n+3);
   const points=raw.points.concat([[0,25],[38,25],[0,6],[72,6],[72,45],[0,45]]);
   const weights=raw.weights.concat([[[1,1]],[[1,1]],[[2,1]],[[2,1]],[[2,1]],[[2,1]]]);
   const texture=textures[raw.texture];
   const mesh=meshData({...raw,points,indices,weights},texture);
   // The original foot is 39 texels high. Centre its heel at the socket.
   for(let i=n;i<n+6;i++)mesh.vertices[i].uv[1]+=(i<n+2?18:-6)/texture.size[1];
   out[key]=mesh;
 }
 return out;
}
// Pin a point in sprite pixels to the same deformed triangle as the renderer.
// The 05_03 knee caps are offset from both Unity transform origins.
function kneePin(node,x,y){
 const part=rig.draw.find(p=>p.node===node),raw=meshes[part.mesh];
 const mesh=meshData(raw,textures[raw.texture]);
 for(let i=0;i<mesh.indices.length;i+=3){
   const ids=mesh.indices.slice(i,i+3);
   const [[a,b],[c,d],[e,f]]=ids.map(j=>mesh.points[j]);
   const det=(c-a)*(f-b)-(e-a)*(d-b);
   if(Math.abs(det)<1e-8)continue;
   const u=((x-a)*(f-b)-(y-b)*(e-a))/det,v=((c-a)*(y-b)-(d-b)*(x-a))/det;
   const weights=[1-u-v,u,v];
   if(Math.min(...weights)<-1e-6)continue;
   return world=>{
     const pts=ids.map(j=>skinPoint(part,mesh.vertices[j],world));
     return [0,1].map(k=>pts.reduce((sum,p,j)=>sum+weights[j]*p[k],0));
   };
 }
 throw Error('Knee anchor outside mesh '+node);
}
const kneeCaps=[[22,kneePin(39,92,19),kneePin(42,19,224)],
                [26,kneePin(40,92,19),kneePin(41,19,222)]];
function seatKnees(p){
 const w=worldOf(rig,p).world;
 for(const [i,upper,lower] of kneeCaps){
   const a=upper(w),b=lower(w);
   // Move the thigh under the garment. Cancel that translation at the
   // calf bridge so that both the foot contact and shin angle are unchanged.
   for(const [j,sign] of [[i,1],[i+2,-1]]){
     const m=inverse(w[rig.nodes[j].parent]);
     const dx=b[0]-a[0],dy=b[1]-a[1];
     p[j].p[0]+=sign*(m[0]*dx+m[2]*dy);
     p[j].p[1]+=sign*(m[1]*dx+m[3]*dy);
   }
 }
}
function ninjaCast(t,planted=false,aligned=false,ankles=false,transfer=false,study=false,joined=study){
 const j=Math.max(1,eyeKeys.findIndex(k=>k[0]>=t)),a=eyeKeys[j-1],b=eyeKeys[j];
 let u=Math.min(1,(t-a[0])/(b[0]-a[0]));u=u*u*(3-2*u);
 const [,dx,dy,lean,nod,near,fore,far,wrist]=a.map((v,i)=>v+(b[i]-v)*u);
 const p=stockPose(rig,tracks.idle,0),world=()=>worldOf(rig,p).world;
 const breath=(1-Math.cos(t*Math.PI*2))*.65;
 const [,shift,drop,,,pitch]=castStance(t);
 p[3].p[0]+=(transfer?shift:dx*.23)/viewScale;
 p[3].p[1]-=(transfer?drop+.35:dy*.095+breath*.30+(aligned?-1.25:planted?3.2:-1.55))/viewScale;
 p[5].r-=lean;p[30].r+=lean-nod;p[38].r+=lean*.6;
 const direction=m=>Math.atan2(-m[1],m[0])/radians;
 for(const [id,target] of [[7,near],[16,far]])p[id-1].r+=direction(world()[id])-target;
 for(const [id,target] of [[8,fore],[17,wrist]]){
   const m=inverse(world()[id-1]),x=Math.cos(target*radians),y=-Math.sin(target*radians);
   p[id].r=Math.atan2(m[1]*x+m[3]*y,m[0]*x+m[2]*y)/radians-p[id+1].r-p[id+2].r;
 }
 // Solve both Unity leg chains from the animated pelvis to the support points.
 // Offset the short bridge bones so the actual thigh caps line up
 // with the calf meshes. Rotate the long segment at its own pivot.
 if(aligned){p[24].r=-20;p[28].r=-20}
 else if(planted)p[25].r+=45; // archived V2
 for(const [i,tx,ty] of (aligned?[[22,227,303],[26,282,303]]:planted?[[22,224,303],[26,290,303]]:[[22,216,303],[26,284,303]])){
   const pivot=i+(aligned?3:2);
   const w=world(),hip=screen(point(w[i],0,0)),knee=screen(point(w[pivot],0,0));
   const ankle=ankles05[i===22?0:1];
   // Include the ankle's lateral offset in the solved chain. The left
   // shoe is reflected below, so its bind offset must be reflected here.
   const socket=p[ankle.id].p;
   const foot=ankles?screen(point(w[i+3],socket[0],i===22?-socket[1]:socket[1])):
     screen(point(w[i+3],2.34,i===22&&!planted?.65:0));
   const A=Math.hypot(knee[0]-hip[0],knee[1]-hip[1]),B=Math.hypot(foot[0]-knee[0],foot[1]-knee[1]);
   if(study){
     // Place the two hip sockets under the tunic from fixed-length segments.
     // A signed direction for each segment allows the knee to cross neutral.
     const q=legPlan(t,i===22?0:1,A,B,true);
     p[i].p=point(inverse(w[rig.nodes[i].parent]),(q.hip[0]-origin)/viewScale,(ground-q.hip[1])/viewScale);
     const turn=Math.atan2(knee[1]-hip[1],knee[0]-hip[0])-q.thigh;
     p[i].r+=turn/radians;
     p[pivot].r+=(Math.atan2(foot[1]-knee[1],foot[0]-knee[0])-q.shin-turn)/radians;
     continue;
   }
   // Compensate for the transparent margin beyond the visible toe.
   const x=(transfer&&i===26?290:ankles&&i===26?296:tx)-hip[0],
         y=(ankles?(i===22?296.8:transfer?296.8-2.6*Math.sin(pitch*radians):289.25):ty)-hip[1];
   const bend=(planted&&i===22?-1:1)*Math.acos(Math.max(-1,Math.min(1,(x*x+y*y-A*A-B*B)/(2*A*B))));
   const phi=Math.atan2(y,x)-Math.atan2(B*Math.sin(bend),A+B*Math.cos(bend));
   const angle=Math.atan2(knee[1]-hip[1],knee[0]-hip[0]);
   p[i].r+=(angle-phi)/radians;
   p[pivot].r+=(Math.atan2(foot[1]-knee[1],foot[0]-knee[0])-angle-bend)/radians;
 }
 // 05_03 has no ankle joint. Mesh 42 includes the foot and is weighted
 // to 24 and 25. Mirror both across the shin, compensating the child
 // rotation to keep its axis and solved heel fixed.
 if(aligned)setFootFacing05(p,{left:-1,right:1});
 if(ankles){
   // V4 tipped onto the toe. V5 turns the shoe around its grounded heel.
   aimAnkle05(p,ankles05[0],0);
   aimAnkle05(p,ankles05[1],study?legPlan(t,1).pitch/radians:transfer?pitch:60);
 }
 if(joined)seatKnees(p);
 p[45].order=21;
 return p;
}
// Archived cast for both previous versions.
function eyeCast(t){
 const smooth=x=>{x=Math.max(0,Math.min(1,x));return x*x*(3-2*x)};
 const raise=smooth((t-.115)/.103)*(1-smooth((t-.94)/.136));
 const p=stockPose(rig,tracks.idle,t<.115?t:t<1.115?.115:t%1);
 if(!raise)return p;
 // Keep both contacts on the original ground plane during the hold.
 const dirs=[[23,121],[25,128],[27,55],[29,80]];
 const rest=worldOf(rig,p).world;
 const direction=m=>Math.atan2(-m[1],m[0])/radians;
 for(const [i,target] of dirs){
   const angle=direction(rest[i]);
   p[i-1].r+=direction(worldOf(rig,p).world[i])-angle-(target-angle)*raise;
 }
 p[30].r-=raise*4;
 p[6].r+=raise*11;
 p[8].r-=raise*6;
 const w=worldOf(rig,p).world;
 const angle=i=>Math.atan2(-w[i][1],w[i][0])/radians;
 p[15].r+=(angle(16)-19)*raise;
 const dir=(angle(19)*(1-raise)-109*raise)*radians;
 const m=inverse(worldOf(rig,p).world[16]),x=Math.cos(dir),y=-Math.sin(dir);
 p[17].r=Math.atan2(m[1]*x+m[3]*y,m[0]*x+m[2]*y)/radians-p[18].r-p[19].r;
 p[45].order=21;
 return p;
}
