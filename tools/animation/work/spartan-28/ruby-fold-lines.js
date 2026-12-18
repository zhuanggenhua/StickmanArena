// Independent pose drawing in preview pixels. Frame, wrist, tilt, near and
// far elbows, shoulder height. The rigid prop determines the second grip.
const foldKeys=[
 [0,264,188,-46,218,170,256,189,145],
 [12,264,185,-46,217,167,256,186,143],
 [16,262,182,-42,216,164,254,185,142],
 [20,259,181,-28,215,160,251,183,141],
 [23,258,184,-13,215,158,253,183,141],
 [26,261,188,-4,217,161,265,182,140],
 [30,264,189,0,218,163,274,179,140],
 [32,266,188,0,219,165,276,179,141],
 [37,270,179,0,221,169,268,182,141],
 [39,271,177,0,222,170,267,182,142],
 [48,271,179,0,222,173,268,184,144]
];
function foldDrawing(i,parts){
 const j=foldKeys.findIndex(k=>k[0]>=i),a=foldKeys[Math.max(0,j-1)],b=foldKeys[j];
 const u=(i-a[0])/(b[0]-a[0]||1);
 const [,x,y,r,nx,ny,fx,fy,h]=a.map((v,k)=>v+(b[k]-v)*u);
 const t=parts.draws[0].transform,[px,py]=point(t,-8,0);
 const c=2.9*Math.cos(r*Math.PI/180),s=2.9*Math.sin(r*Math.PI/180);
 const transform=[c,s,-s,c,x-c*px+s*py,y-s*px-c*py];
 const goals=[[x,y],point(transform,...point(t,12,0))];
 return {i,parts,transform,goals,elbows:[[nx,ny],[fx,fy]],h};
}
function drawFoldLines(ctx,{goals,elbows,h}){
 ctx.save();ctx.lineCap='round';ctx.lineJoin='round';ctx.lineWidth=3;
 function line(color,...pts){
  ctx.strokeStyle=color;ctx.beginPath();for(const p of pts)ctx.lineTo(...p);ctx.stroke();
  for(const p of pts){
   ctx.beginPath();ctx.arc(...p,3,0,Math.PI*2);ctx.fillStyle='#fff';ctx.fill();ctx.stroke();
  }
 }
 const hip=[253,216],ink='#38333c';
 line('#736e70',hip,[272,243],[273,297],[283,297]);
 line(ink,[254,h-1],hip,[251,249],[218,292],[227,300]);
 ctx.beginPath();ctx.arc(254,h-36,36,0,Math.PI*2);ctx.stroke();
 line('#087080',[259,h+6],elbows[1],goals[1]);
 line('#bc3824',[248,h+6],elbows[0],goals[0]);
 ctx.restore();
}
