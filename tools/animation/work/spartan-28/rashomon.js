// Times follow the project V8 cast. Angles are screen directions on 05_03.
const castKeys=[
 // time, hip dx/dy, torso lean, near arm, far arm, rear thigh/calf, front thigh/calf, head, hem
 [0,0,0,0,124,84,76,41,91,138,52,91,0,0],
 [.046,0,0,0,124,84,76,41,91,138,52,91,0,0],
 [.10,1,24,31,158,56,122,8,103,149,21,77,13,14],
 [.147,1,24,31,158,56,122,8,103,149,21,77,13,14],
 [.211,4,43.4,61,78,88,240,137,96,174,-15,83,26,28],
 [.373,4,43.4,61,78,88,240,137,96,174,-15,83,26,28],
 [.405,3,39,46,96,77,174,103,103,161,1,78,19,26],
 [.455,1,15,17,132,68,85,62,102,143,33,83,6,18],
 [.505,0,0,0,124,84,76,41,91,138,52,91,0,0]
];
function summon(t){
 const idle=stockPose(rig,tracks.idle,t>.505?((t-.505)*2/1.995)%1:0);
 if(t<=.046||t>=.505)return idle;
 const j=castKeys.findIndex(k=>k[0]>=t),a=castKeys[j-1],b=castKeys[j];
 let u=(t-a[0])/(b[0]-a[0]);u=u*u*(3-2*u);
 const [,dx,dy,lean,upper,lower,far,back,thigh,shin,front,calf,nod,hem]=a.map((v,i)=>v+(b[i]-v)*u);
 const p=idle;
 p[3].p[0]+=dx/viewScale;p[3].p[1]-=dy/viewScale;
 p[5].r-=lean;p[30].r+=lean-nod;p[38].r+=hem*.45;
 const world=()=>worldOf(rig,p).world;
 for(const [i,angle] of [[7,upper],[16,far],[23,thigh],[25,shin],[27,front],[29,calf]]){
   const m=world()[i];p[i-1].r+=Math.atan2(-m[1],m[0])/radians-angle;
 }
 for(const [i,angle] of [[8,lower],[17,back]]){
   const m=inverse(world()[i-1]),x=Math.cos(angle*radians),y=-Math.sin(angle*radians);
   const local=Math.atan2(m[1]*x+m[3]*y,m[0]*x+m[2]*y)/radians;
   p[i].r=local-p[i+1].r-p[i+2].r;
 }
 for(const i of [22,26]){
   const w=world(),hip=screen(point(w[i],0,0)),knee=screen(point(w[i+2],0,0));
   const end=screen(point(w[i+3],2.34,i===22?.65:0));
   const x=(i===22?220.42:274.45+Math.min(1,dy/24)*29)-hip[0], y=(i===22?303.46:302.97)-hip[1];
   const A=Math.hypot(hip[0]-knee[0],hip[1]-knee[1]),B=Math.hypot(knee[0]-end[0],knee[1]-end[1]),C=Math.hypot(x,y);
   const bend=Math.acos(Math.max(-1,Math.min(1,(C*C-A*A-B*B)/(2*A*B))));
   const phi=Math.atan2(y,x)-Math.atan2(B*Math.sin(bend),A+B*Math.cos(bend));
   const angle=Math.atan2(knee[1]-hip[1],knee[0]-hip[0]);
   p[i].r+=(angle-phi)/radians;
   p[i+2].r+=(Math.atan2(end[1]-knee[1],end[0]-knee[0])-angle-bend)/radians;
 }
 return p;
}
