// Bo: source exposures 80,65,220,140 ms. The last few ms of a hold
// lead into the next gesture. Idle is outside the copied action.
const boStart=2,release=boStart+.145;
const boKeys=[
 // time, hip delta, lean, head, near arm, far arm, heels, rear pitch
 [-.13,0,0,0,0,124,84,76,41,215,276,46],
 [0,0,14,6,3,114,24,67,120,201,290,0],
 [.045,0,14,6,3,114,24,67,120,201,290,0],
 [.080,0,18,9,4,128,69,68,33,198,296,0],
 [.103,0,18,9,4,128,69,68,33,198,296,0],
 [.145,7,27,21,9,134,19,-4,-4,191,307,0],
 [.325,7,27,21,9,134,19,-4,-4,191,307,0],
 [.365,-3,11,4,1,135,75,68,20,207,284,0],
 [.505,-3,11,4,1,135,75,68,20,207,284,0],
 [.67,0,0,0,0,124,84,76,41,215,276,46]
];
function boPose(t){
 const age=t-boStart;
 if(age<-.13||age>=.67)return stockPose(rig,tracks.idle,age<0?(age+2.13)%1:age-.67);
 return solve05Keys(boKeys,age);
}
function solve05Keys(keys,age){
 const j=Math.max(1,keys.findIndex(k=>k[0]>=age)),a=keys[j-1],b=keys[j];
 const q=(age-a[0])/(b[0]-a[0]),u=q*q*(3-2*q);
 const [,dx,dy,lean,nod,near,fore,far,wrist,rear,front,pitch]=a.map((v,i)=>v+(b[i]-v)*u);
 const p=stockPose(rig,tracks.idle,0),world=()=>worldOf(rig,p).world;
 p[3].p[0]+=dx/viewScale;p[3].p[1]-=dy/viewScale;
 p[5].r-=lean;p[30].r+=lean-nod;p[38].r+=lean*.6;
 for(const [i,ang] of [[7,near],[16,far]]){
   const m=world()[i];p[i-1].r+=Math.atan2(-m[1],m[0])/radians-ang;
 }
 for(const [i,ang] of [[8,fore],[17,wrist]]){
   const m=inverse(world()[i-1]),x=Math.cos(ang*radians),y=-Math.sin(ang*radians);
   p[i].r=Math.atan2(m[1]*x+m[3]*y,m[0]*x+m[2]*y)/radians-p[i+1].r-p[i+2].r;
 }
 for(const [i,ankle,x,y] of [[22,ankles05[0],rear,297-8*pitch/46],[26,ankles05[1],front,297]]){
   const w=world(),at=k=>screen(point(w[k],0,0)),h=at(i),k=at(i+3),f=at(ankle.id);
   const A=Math.hypot(k[0]-h[0],k[1]-h[1]),B=Math.hypot(f[0]-k[0],f[1]-k[1]);
   const X=x-h[0],Y=y-h[1],bend=Math.acos(Math.max(-1,Math.min(1,(X*X+Y*Y-A*A-B*B)/(2*A*B))));
   const phi=Math.atan2(Y,X)-Math.atan2(B*Math.sin(bend),A+B*Math.cos(bend));
   const thigh=Math.atan2(k[1]-h[1],k[0]-h[0]);
   p[i].r+=(thigh-phi)/radians;
   p[i+3].r+=(Math.atan2(f[1]-k[1],f[0]-k[0])-thigh-bend)/radians;
   aimAnkle05(p,ankle,i===22?180-pitch:0);
 }
 seatKnees(p);return p;
}

function releasePoint(geo){
 const arm=drawables(rig,boPose(release),geo).pieces.find(o=>o.part.node===45);
 const tip=arm.vertices.map(screen).reduce((a,b)=>a[0]>b[0]?a:b);
 return {reach:(tip[0]-254)*.52,y:330+(tip[1]-304)*.52};
}
