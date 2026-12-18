// Numbered in the 30 Hz game-on shot. Project the back view into the
// established frontal rig. F16–24 are obscured, hold the F15 silhouette.
const kaiKeys=[
 // f, head, pelvis, near/far elbow and wrist, knees and ankle endpoints
 [0,[262,99],[253,201],[222,170,257,151],[298,168,328,148],[219,225,225,268,282,242,269,290]],
 [2,[262,99],[253,201],[222,170,257,151],[298,168,328,148],[219,225,225,268,282,242,269,290]],
 [3,[259,96],[253,199],[206,146,222,112],[311,146,294,111],[221,223,223,267,280,239,270,288]],
 [5,[254,85],[254,190],[220,91,247,59],[289,91,263,58],[226,224,230,271,271,235,276,282]],
 [8,[254,87],[254,191],[223,91,252,63],[286,91,257,62],[224,225,233,269,273,236,277,283]],
 [11,[254,102],[254,205],[222,108,251,77],[287,108,258,76],[220,237,227,280,277,242,281,288]],
 [12,[254,116],[254,218],[219,128,246,97],[290,128,262,97],[211,244,214,289,294,247,295,292]],
 [13,[254,127],[254,228],[213,150,236,116],[296,150,271,116],[204,245,207,291,303,250,301,292]],
 [14,[254,137],[254,235],[204,180,212,213],[306,180,298,213],[201,247,207,290,308,247,302,291]],
 [15,[254,143],[254,239],[203,192,218,225],[305,192,291,225],[201,249,207,291,308,249,302,292]],
 [24,[254,143],[254,239],[203,192,218,225],[305,192,291,225],[201,249,207,291,308,249,302,292]],
 [30,[254,130],[254,227],[201,184,217,217],[307,184,291,217],[203,240,207,284,306,240,302,285]],
 [54,[254,127],[254,224],[200,181,216,214],[308,181,292,214],[203,237,207,281,306,237,302,282]],
 [56,[254,127],[254,224],[200,181,216,214],[308,181,292,214],[203,237,207,281,306,237,302,282]],
 [59,[267,113],[253,212],[221,181,258,166],[298,161,324,137],[218,234,202,279,288,240,298,287]],
 // Project-specific stationary guard, no pursuit.
 [65,[261,102],[253,204],[221,175,256,158],[301,158,321,127],[224,232,219,277,286,243,289,288]]
];
function kaiStudy(t,stop){
 const age=Math.min(t,stop),f=age*30;
 const i=kaiKeys.findLastIndex(k=>k[0]<=f),a=kaiKeys[i],b=kaiKeys[i+1]||a;
 const u=b===a?0:sealEase(a[0],b[0],f);
 const mix=k=>a[k].map((v,j)=>v+(b[k][j]-v)*u);
 const head=mix(1),hip=mix(2),l=mix(5);
 const drift=-3.8*Math.sin(Math.max(0,age-65/30)*Math.PI*2/1.42);
 const blend=1-sealEase(stop,stop+.48,t);
 const arms=[3,4].map((key,n)=>{
   const [ex,ey]=mix(key);
   // Rotate through the elbow rather than collapsing the forearm when
   // the palms switch from above to below the shoulder in one frame.
   const polar=([x,y,wx,wy])=>[Math.atan2(wy-y,wx-x),Math.hypot(wx-x,wy-y)];
   const [start,r]=polar(a[key]),[end,r2]=polar(b[key]);
   const angle=start+u*Math.atan2(Math.sin(end-start),Math.cos(end-start));
   const x=ex+Math.cos(angle)*(r+u*(r2-r)),y=ey+Math.sin(angle)*(r+u*(r2-r));
   return [head[0]+(n?17:-17),head[1]+38+drift,ex,ey+drift,x,y+drift,x,y+drift];
 });
 head[1]+=drift;hip[1]+=drift;
 // Grounded activation. Let the knees take the compression while both
 // ankle contacts stay on the same plane as the standing wave pose.
 const legs=[0,4].map(k=>{
   const side=k?1:-1,ax=254+side*48;
   const kneeX=254+side*(33+Math.max(0,hip[1]-204)*.62);
   return [hip[0]+side*3,hip[1],kneeX,(hip[1]+297)/2-5,ax,297,ax+13*side,302];
 });
 return {head,hip,arms,legs,k:-1,blend,planted:true};
}
