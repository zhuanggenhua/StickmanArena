// RO 0: ready, 1: load, 2–3: high, 4–7: low. The intermediate
// contacts and the return via rrb202_09 are our own stick-figure guides.
// tick, hip, shoulder, centre of grip, near/far elbow, cape lag (degrees).
const singleKeys=[
 [0,254,228,254,149,267,175,222,176,285,174,0],
 [3,252,229,251,150,264,174,219,176,284,174,2],
 [7,246,231,236,153,259,154,205,168,271,163,9],
 [12,242,228,226,151,258,130,194,151,251,127,17],
 [14,242,228,226,151,258,130,194,151,251,127,17],
 [16,247,230,239,152,275,126,205,146,266,129,12],
 [18,254,233,262,155,297,137,244,183,298,164,-6],
 [20,262,236,278,159,312,163,263,190,313,146,-22],
 [22,265,238,282,161,305,174,264,191,317,146,-31],
 [26,264,238,281,161,304,174,263,191,316,146,-35],
 [29,263,236,279,159,300,174,261,189,314,144,-29],
 [37,258,230,263,152,284,178,239,181,296,148,-10],
 [44,255,228,255,149,269,175,223,177,286,172,3],
 [48,254,228,254,149,267,175,222,176,285,174,0]
];
function singlePlan(i,angle){
 const j=singleKeys.findIndex(k=>k[0]>=i),a=singleKeys[Math.max(0,j-1)],b=singleKeys[j];
 const u=(i-a[0])/(b[0]-a[0]||1);
 const [,x,y,s,t,g,h,e,f,l,r,lag]=a.map((v,k)=>v+u*(b[k]-v));
 const along=d=>[g+d*Math.cos(angle),h+d*Math.sin(angle)];
 return {i,angle,hip:[x,y],shoulder:[s,t],center:[g,h],goals:[along(-22),along(22)],elbows:[[e,f],[l,r]],lag};
}
function singleGuide(ctx,k){
 ctx.save();ctx.lineWidth=3;ctx.lineCap='round';ctx.lineJoin='round';
 function path(color,...ps){
  ctx.strokeStyle=color;ctx.beginPath();for(const p of ps)ctx.lineTo(...p);ctx.stroke();
 }
 const {hip,shoulder:s,elbows:e,goals:g,center,angle}=k;
 path('#254056',[210,298],[hip[0]-28,hip[1]+22],hip,[hip[0]+27,hip[1]+22],[283,298]);
 path('#254056',hip,s);ctx.beginPath();ctx.arc(s[0]+(s[0]-hip[0])*.48,s[1]-44,36,0,7);ctx.stroke();
 path('#197c88',s,e[1],g[1]);path('#ab4023',s,e[0],g[0]);
 ctx.translate(...center);ctx.rotate(angle);ctx.scale(1,k.face||1);path('#851235',[-126,0],[115,0],[113,42],[96,78],[65,108]);
 ctx.restore();
}
