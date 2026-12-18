// Source marks stay independent of the 05 skin, bind pose and animation.
const sealFrames=sealMarks.samples.map(m=>Math.round((m.at-sealMarks.samples[0].at)*60)+24);
function sealDrawing(m){
 const shoulder=(m.arms[0][1]+m.arms[1][1])/2;
 const pelvis=(m.legs[0][1]+m.legs[1][1])/2;
 const spread=(m.legs[1][2]-m.legs[0][2])/(pelvis-shoulder);
 const sink=Math.max(0,Math.min(1,(spread-.8)/.3));
 const sy=146+10*sink,hip=sy+68;
 const arms=m.arms.map(([sx,y,ex,ey,wx,wy,tx,ty],i)=>{
   const side=i*2-1;
   const up=Math.max(0,Math.min(1,(y-ey)/24));
   // Project against the larger 05 head. Preserve which hand leads,
   // contact and foreshortening as the hands descend in front of it.
   const wide=Math.abs(ex-sx)/Math.hypot(ex-sx,ey-y);
   const elbowX=255+side*Math.min(50,Math.max(13+wide*34,Math.abs(ex-625)*70/(pelvis-shoulder)));
   const elbowY=sy+(ey-y)*Math.min(1.18,38/Math.hypot(ex-sx,ey-y));
   const scale=69/(pelvis-shoulder);
   const wristX=255+(wx-625)*scale*(1+.30*up);
   const wristY=sy+(wy-shoulder)*scale*(1+.33*up);
   const fingerX=255+(tx-625)*scale*(1+.30*up);
   const fingerY=wristY+(ty-wy)*scale*(wy>shoulder?.80:.63);
   return [255+13*side,sy,elbowX,elbowY,wristX,wristY,fingerX,fingerY];
 });
 const legs=m.legs.map(([x,y,kx,ky,ax,ay,tx,ty],i)=>{
   const side=i*2-1;
   const reach=297-hip;
   const k=reach/(ay-y);
   return [255+side*2,hip,255+side*(12+Math.abs(kx-x)*k*1.6),hip+(ky-y)*k,
     255+side*32,297,255+side*46,303];
 });
 return {arms,legs,head:[255,sy-36]};
}
const sealDrawings=sealMarks.samples.map(sealDrawing);
function sealSample(t,raw=false){
 const f=t*60,keys=raw?sealMarks.samples:sealDrawings;
 let k=0;
 while(k+1<keys.length&&sealFrames[k+1]<=f+1e-6)k++;
 const a=keys[k],b=keys[k+1]||a;
 const u=Math.max(0,(f-sealFrames[k])/((sealFrames[k+1]||Infinity)-sealFrames[k]));
 const mix=(p,q)=>p.map((v,i)=>v+(q[i]-v)*u);
 const limbs=key=>a[key].map((line,i)=>mix(line,b[key][i]));
 return {head:mix(a.head,b.head),arms:limbs('arms'),legs:limbs('legs'),k};
}
// Outside the source shot only the project's blend and Idle exist. Show
// their actual projected joints instead of freezing a reference pose.
function sealTransition(world,pose){
 const arms=sealChains.map((c,i)=>{
   const elbow=screen(c.elbow(world)),palm=screen(c.palm(world));
   const tip=pose.sign?.[i]?.[1]||palm;
   const wrist=palm.map((v,j)=>v+.20*(elbow[j]-v));
   return [...screen(c.shoulder(world)),...elbow,...wrist,...tip];
 });
 const legs=kneeCaps.map(([,upper],i)=>{
   const m=world[ankles05[i].id],heel=screen(point(m,0,0));
   const toe=screen(point(m,.63,-.23));
   return [...screen(sealThighs[i](world)),...screen(upper(world)),...heel,...toe];
 });
 const shoulders=(arms[0][1]+arms[1][1])/2;
 return {arms,legs,head:[(arms[0][0]+arms[1][0])/2,shoulders-36]};
}
function drawSealStudy(ctx,t,raw=false,blend=null){
 const {head,arms,legs,k}=blend||sealSample(t,raw),m=sealMarks.samples[k]||{};
 const ink='#29252d',paper='#efe9dc';
 ctx.save();
 ctx.lineJoin=ctx.lineCap='round';
 function line(points,color,width=3,dashed=false){
   ctx.beginPath();ctx.strokeStyle=color;ctx.lineWidth=width;
   ctx.setLineDash(dashed?[5,5]:[]);
   for(let i=0;i<points.length;i+=2)ctx.lineTo(points[i],points[i+1]);
   ctx.stroke();ctx.setLineDash([]);
 }
 function circle(x,y,r,color,w=1.7){
   ctx.strokeStyle=color;ctx.fillStyle=paper;ctx.lineWidth=w;
   ctx.beginPath();ctx.arc(x,y,r,0,2*Math.PI);ctx.fill();ctx.stroke();
 }
 if(raw){ctx.translate(260,332);ctx.scale(.96,.96);ctx.translate(-625,-Math.max(legs[0][7],legs[1][7]))}
 else{ctx.translate(260,332);ctx.scale(1.04,1.04);ctx.translate(-255,-303)}
 const mid=lines=>[(lines[0][0]+lines[1][0])/2,(lines[0][1]+lines[1][1])/2];
 const ground=Math.max(legs[0][7],legs[1][7]);
 line([head[0]-91,ground,head[0]+91,ground],'#cabfae',1.3,true);
 line([...head,...mid(arms),...mid(legs)],ink,4);
 for(const pair of [arms,legs])line([...pair[0].slice(0,2),...pair[1].slice(0,2)],ink);
 for(const leg of legs){
   line(leg.slice(0,6),ink,3.6,m.smoke);
   line(leg.slice(4),ink,5,m.smoke);
   for(const j of [2,4])circle(leg[j],leg[j+1],3.6,ink);
 }
 circle(...head,raw?(mid(arms)[1]-head[1])*.84:36,ink,3.7);
 arms.forEach((arm,i)=>{
   const color=i?'#16699c':'#c5432a';
   line(arm.slice(0,6),paper,7);line(arm.slice(0,6),color,4.3);
   const [x,y,tx,ty]=arm.slice(4),px=tx+(x-tx)*.20,py=y+(ty-y)*.18;
   line([x,y,px,py,tx,ty],paper,6);
   line([x,y,px,py],color,6);line([px,py,tx,ty],color,3.2);
   for(const j of [0,2,4])circle(arm[j],arm[j+1],3.9,color);
 });
 ctx.restore();
}
