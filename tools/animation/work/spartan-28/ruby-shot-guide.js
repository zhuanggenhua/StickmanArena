// 18_01 right-arm study. Source directions, target arm lengths, no solved joints.
function exRightGuide(id,root){
 if(!exSourceInk[id])return null;
 const v=exSourceInk[id][2].split('M')[3].trim().split(/[L ]+/).map(Number);
 const step=(p,j,len)=>{
  const dx=v[j+2]-v[j],dy=v[j+3]-v[j+1],d=Math.hypot(dx,dy);
  return [p[0]+dx*len/d,p[1]+dy*len/d];
 };
 const elbow=step(root,0,35);
 return [root,elbow,step(elbow,2,43)];
}
function drawExRight(ctx,g){
 if(!g)return;
 ctx.save();ctx.lineWidth=3;ctx.lineCap='round';ctx.strokeStyle='#c44922';
 ctx.beginPath();ctx.moveTo(...g[0]);ctx.lineTo(...g[1]);ctx.lineTo(...g[2]);ctx.stroke();
 for(const p of g){ctx.beginPath();ctx.arc(...p,4,0,7);ctx.fillStyle='#fff6d2';ctx.fill();ctx.stroke()}
 ctx.restore();
}
function drawSourceInk(ctx,id){
 const [x,y,body,legs,cloth,prop]=exSourceInk[id];
 ctx.save();ctx.lineWidth=5;ctx.lineCap='round';ctx.lineJoin='round';
 function pen(path,color){ctx.strokeStyle=color;ctx.stroke(new Path2D(path))}
 const parse=s=>s.split('M').slice(1).map(a=>a.trim().split(/[L ]+/).map(Number));
 const [spine,armA,armB]=parse(body),[left,right]=parse(legs);
 const pos=a=>a.slice(0,2).join(' '),end=a=>a.slice(-2).join(' ');
 pen(cloth,'#007e82');pen(prop,'#a12b44');
 pen('M'+pos(armA)+'L'+pos(spine)+' '+pos(armB)+' M'+pos(left)+'L'+end(spine)+' '+pos(right),'#224362');
 function dot(x,y,r,color){
  ctx.strokeStyle=color;ctx.fillStyle='#fff8ed';ctx.lineWidth=2.5;
  ctx.beginPath();ctx.arc(x,y,r,0,Math.PI*2);ctx.fill();ctx.stroke();
 }
 for(const [j,leg] of [left,right].entries()){
  const [hx,hy,tx,ty]=exFeet[id][j];
  const [a,b,k,l,u,v]=leg;
  ctx.lineWidth=5;
  pen(`M${a} ${b}L${k} ${l} ${u} ${v} ${hx} ${hy} ${tx} ${ty}`,'#242530');
  ctx.lineWidth=8;pen(`M${hx} ${hy}L${tx} ${ty}`,'#242530');
  dot(k,l,5,'#242530');dot(u,v,5,'#242530');
 }
 ctx.lineWidth=5;pen('M'+spine.join(' '),'#242530');
 for(const [arm,color] of [[armA,'#156797'],[armB,'#b43f23']]){
  ctx.lineWidth=5;pen('M'+arm.join(' '),color);
  dot(arm[0],arm[1],4,color);dot(arm[2],arm[3],5,color);
 }
 dot(spine[2],spine[3],5,'#242530');
 ctx.strokeStyle='#242530';ctx.lineWidth=5;
 ctx.beginPath();ctx.arc(x,y,24,0,2*Math.PI);ctx.stroke();
 pen('M'+(x+7)+' '+(y+1)+'l14 4','#224362');
 for(const arm of [armA,armB]){
  ctx.fillStyle='#fff0ba';ctx.strokeStyle='#71351b';ctx.lineWidth=3;
  ctx.beginPath();ctx.arc(...arm.slice(-2),7,0,2*Math.PI);ctx.fill();ctx.stroke();
 }
 ctx.restore();
}
