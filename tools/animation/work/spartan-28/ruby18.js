const {rig,clip,dress,garment,textures,meshes}=source,el=id=>document.getElementById(id);
const geometry=Object.fromEntries(Object.entries(meshes).map(([k,m])=>[k,meshData(m,textures[m.texture])]));
const capeIds=[41,42,49];

// Local costume materials. Keep source alpha, UVs, bind poses and weights.
function material(image,paint) {
 const c=document.createElement('canvas');
 c.width=image.width;c.height=image.height;
 const ctx=c.getContext('2d');
 ctx.drawImage(image,0,0);
 const im=ctx.getImageData(0,0,c.width,c.height),d=im.data;
 for(let i=0;i<d.length;i+=4) {
   if(!d[i+3])continue;
   const col=paint(i/4%c.width,Math.floor(i/4/c.width),d[i],d[i+1],d[i+2]);
   if(col)d.set(col,i);
 }
 ctx.putImageData(im,0,0);
 return c;
}
function capeColor(id) {
 const color={41:[151,9,35],42:[223,17,40],49:[246,33,49]}[id];
 return (x,y,r,g,b)=>{
   const shade=Math.min(1,b/(id===41?64:86));
   return color.map((v,i)=>[19,7,14][i]*(1-shade)+v*shade);
 };
}
// 24_02 supplies the outside silhouette. Sample only the white opening of
// 26_01: no donor face, horns or bones are drawn. Both use a 520 x 458 slot.
const hoodMount=matrix([.32,-.29],0,[1.055,1.055]);
function hoodMaterial(cloth,opening,hair) {
 const c=document.createElement('canvas');
 c.width=cloth.width;c.height=cloth.height;
 const ctx=c.getContext('2d',{willReadFrequently:true});
 const pixels=(im,x,y)=>{
  ctx.clearRect(0,0,c.width,c.height);
  ctx.drawImage(im,x,y);
  return ctx.getImageData(0,0,c.width,c.height).data;
 };
 const mask=pixels(opening,-7,9),outer=pixels(cloth,0,0);
 const hole=i=>mask[i+3]>128 && mask[i]>150;
 // Keep the ink width constant in source texels, independent of the player zoom.
 const edge=Array.from({length:20},(_,n)=>{
  const angle=n*Math.PI/10;
  return 4*(Math.round(13*Math.cos(angle))+c.width*Math.round(13*Math.sin(angle)));
 });
 // The fringe shares the hood's mesh and aperture, including its UV origin.
 // Transform the head-local hair rectangle into the 24_02 sprite once.
 const mesh=geometry[source.hood.mesh],local=inverse(hoodMount);
 const [cx,cy]=point(local,.435-1/32,-.56);
 const w=83/32*mesh.ppu/1.055,h=94/32*mesh.ppu/1.055;
 ctx.clearRect(0,0,c.width,c.height);
 ctx.drawImage(hair,c.width*mesh.pivot[0]+cx*mesh.ppu-w/2,
  c.height*(1-mesh.pivot[1])-cy*mesh.ppu-h/2,w,h);
 const fringe=material(c,(x,y)=>hole((y*c.width+x)*4)?null:[0,0,0,0]);
 const hood=material(cloth,(x,y,r)=>{
   const i=(y*c.width+x)*4;
   if(hole(i))return [0,0,0,0];
   if(edge.some(d=>outer[i+d+3]<128||hole(i+d)))return [13,5,10];
   // The donor strap belongs to its mask. Fade it out toward the temple
   // rather than leaving a cut edge on the hood. Keep the lower folds.
   if(y>266 && mask[i+3]>128 && mask[i]<17)return [64,5,17];
   const clamp=v=>Math.min(1,Math.max(0,v));
   const folds=clamp((y-228)/52)*Math.max(clamp((176-x)/44),clamp((y-352)/35));
   const shade=folds*clamp((100-r)/85);
   return [233-122*shade,16-11*shade,42-19*shade];
 });
 return {hood,fringe};
}
function foldColor(x,y,r,g,b) {
 const shade=Math.min(1,Math.max(0,(b-9)/41));
 return (y>830?[122,7,27]:[232,19,44]).map((v,i)=>[13,5,10][i]*(1-shade)+v*shade);
}
function hoodPieces(frame,raised) {
 const rigid=(part,model,texture,order)=>{
  const mesh=geometry[part.mesh];
  return {part,mesh:{...mesh,texture},vertices:mesh.vertices.map(v=>point(model,...v.xy)),order};
 };
 if(raised){
  // Disc centre (.435,-.56) in the 18_01 head slot. The rim must sit
  // in front of node 27, with the original white head visible through it.
  const model=compose(frame.world[27],hoodMount);
  const layers=[rigid(source.hood,model,'redHood',11)];
  if(el('hair').checked)layers.push(rigid(source.hood,model,'hoodFringe',10.4));
  return layers;
 }
 return source.folds.map(p=>{
  const {p:pos,r,s}=p.rest;
  return rigid(p,compose(frame.collar||frame.world[41],matrix(pos,r,s)),'redFolds',p.node===58?9:11);
 });
}
// Register the artwork in the garment's rest UVs. Keep the original skinning.
function mapCloth(mesh,texture,uv){
 return {...mesh,texture,vertices:mesh.vertices.map((v,i)=>({...v,uv:uv(...mesh.points[i])}))};
}
const skirt=mapCloth(geometry[dress.mesh],'rubyDress',(x,y)=>[x/204,y/368]);
function sleeveOn(item){
 const {mesh,part}=item,fore=part.node>=37;
 const [,,w,h]=mesh.rect;
 const coat=mapCloth(mesh,'rubySleeve',(x,y)=>[
  fore ? -.18+1.18*x/w : .16+.84*x/w,
  y/h
 ]);
 // Expand only the garment across the arm, leaving the original hand exposed.
 const a=armCap(item,true),b=armCap(item,false);
 const dx=b[0]-a[0],dy=b[1]-a[1],len=Math.hypot(dx,dy);
 const vertices=item.vertices.map(([x,y])=>{
  const d=((y-a[1])*dx-(x-a[0])*dy)/(len*len)*.58;
  return [x-dy*d,y+dx*d];
 });
 return {part,mesh:coat,vertices,sleeve:true};
}
// Local preview only. Derive all anchors from the live 18_01 pose.
function plantedPoint(socket,a,foot){
 const heel=point(socket,2.34,0),scale=Math.hypot(socket[0],socket[1]);
 const [x,y]=point(inverse(socket),...a);
 const w=Math.min(1,Math.max(0,(x-1.755)/.397));
 const c=Math.cos(foot.pitch),s=Math.sin(foot.pitch);
 const b=[heel[0]+scale*foot.side*(c*y+s*(2.34-x)),heel[1]+scale*(c*(2.34-x)-s*y)];
 const shin=foot.side<0?point(socket,x,-y):a;
 return shin.map((v,i)=>v+w*(b[i]-v));
}
function trialLook(frame,pieces){
 const head=frame.world[27],hood=el('cape').checked&&el('hood').checked;
 const square=[[0,0],[1,0],[1,1],[0,1]];
 function add(texture,order,vertices,uv=square){
  pieces.push({part:{node:texture},vertices,order,mesh:{texture,indices:[0,1,2,0,2,3],vertices:uv.map(p=>({uv:p}))}});
 }
 function face(texture,order,x,y,w,h){
  add(texture,order,square.map(([u,v])=>point(head,.435+(x+w*(u-.5))/32,-.56+(y+h*(v-.5))/32)));
 }
 if(el('eyes').checked)face('rubyEyes',10.2,hood?5:7,-11,hood?37:45,hood?14:16);
 if(el('hair').checked&&!hood)face(el('cape').checked?'rubyTucked':'rubyHair',10.4,-1,0,112,107);
 if(el('boots').checked)for(const node of [33,34]){
  // Like 28_03's separate Layer 9 attachments, bind each boot to leg00202.
  // The 18_01 sole lies 2.34 units along local X; local Y points to the toes.
  const leg=frame.pieces.find(o=>o.part.node===node);
  const socket=frame.world[leg.part.targets[1]];
  if(frame.planted){
   // Keep the shin bound to the original joint. Pivot the toe at the heel.
   const boot=(u,v)=>plantedPoint(socket,point(socket,2.3724-v*2.20428,.025+(u*77-15.4)*.0162),frame.feet[node-33]);
   const rows=[0,.1,.16,.22,.28,1];
   for(let j=1;j<rows.length;j++){
    const uv=square.map(([u,v])=>[u,rows[j-1+v]]);
    add('rubyBoots',4.2,uv.map(a=>boot(...a)),uv);
   }
   continue;
  }
  const vertices=square.map(([u,v])=>point(socket,
   2.3724-v*2.20428,.025+(u*77-15.4)*.0162));
  add('rubyBoots',4.2,vertices);
 }
 if(!el('pants').checked)return;
 for(const n of [31,32]){
  const limb=frame.pieces.find(o=>o.part.node===n);
  function center(top){
   const pts=limb.vertices.filter((p,i)=>top?limb.mesh.points[i][1]>110:limb.mesh.points[i][1]<30);
   return [0,1].map(k=>pts.reduce((v,p)=>v+p[k],0)/pts.length);
  }
  const a=center(true),b=center(false),dx=b[0]-a[0],dy=b[1]-a[1],len=Math.hypot(dx,dy);
  const uv=[],vertices=[];
  for(const [u,v] of square){
   const along=u*1.46-.23,side=(v-.5)*.31/len;
   vertices.push([a[0]+along*dx-side*dy,a[1]+along*dy+side*dx]);
   uv.push([u,v]);
  }
  add('rubyPants',4.15,vertices,uv);
 }
}
function outfit(frame,time=frame.i/60) {
 const pieces=frame.pieces.map(item=>{
   const id=item.part.node;
   if(frame.planted&&(id===33||id===34)){
    const ankle=frame.world[item.part.targets[1]];
    return {...item,vertices:item.vertices.map(v=>plantedPoint(ankle,v,frame.feet[id-33]))};
   }
   if(capeIds.includes(id))return {...item,mesh:{...item.mesh,texture:'red'+id}};
   return item;
 });
 if(el('dress').checked) {
   // Original 05_03 garment chain under body02. The numbered slots are local to the garment.
   const pose=stockPose(garment,garment,time);
   const donor=worldOf(garment,pose).world;
   const root=compose(frame.world[5],inverse(donor[5]));
   const world=donor.map(m=>compose(root,m));
   const mesh=geometry[dress.mesh];
   const vertices=mesh.vertices.map(v=>skinPoint(dress,v,world));
   pieces.push({part:dress,mesh:skirt,vertices,order:4.5});
   for(const item of frame.pieces)if([35,36,37,38].includes(item.part.node))pieces.push(sleeveOn(item));
 }
 const depth={41:0,49:1,42:2,35:3,36:5,37:4,38:8,27:10};
 if(el('cape').checked)pieces.push(...hoodPieces(frame,el('hood').checked));
 trialLook(frame,pieces);
 const order=o=>o.part===dress?4.5:(depth[o.part.node]??o.order)+(o.sleeve ? .1 : 0);
 return pieces.filter(o=>el('cape').checked||!capeIds.includes(o.part.node)).sort((a,b)=>order(a)-order(b));
}
// The hand end of each skinned forearm is at u=0. Sample both corners after skinning.
// Round caps are inset from the sprite ends by half the stroke width.
// The stock elbow bone origin is not the centre of either visible cap.
function armCap(piece,proximal){
 const {mesh,vertices}=piece;
 const [, ,w,h]=mesh.rect;
 const edge=x=>{
  const ends=vertices.filter((v,i)=>Math.abs(mesh.points[i][0]-x)<1);
  return [0,1].map(k=>ends.reduce((sum,p)=>sum+p[k],0)/ends.length);
 };
 const l=edge(0),r=edge(w),u=proximal?1-h/(2*w):h/(2*w);
 return l.map((v,k)=>v+(r[k]-v)*u);
}
function palm(frame,node,inset=node===38 ? .25 : .04) {
 const {mesh,vertices}=frame.pieces.find(o=>o.part.node===node);
 const end=vertices.filter((_,i)=>mesh.points[i][0]<1);
 const elbow=point(frame.world[node===38?8:14],0,0);
 // Leave the near fist in front of the shaft. Both fractions are fixed in arm space.
 return screen([0,1].map(k=>elbow[k]*inset+(1-inset)*end.reduce((sum,p)=>sum+p[k],0)/end.length));
}
function hold(ctx,frame,scythe) {
 const [x,y]=palm(frame,38),[u,v]=palm(frame,37);
 ctx.save();ctx.translate((x+u)/2,(y+v)/2);
 ctx.rotate(Math.atan2(v-y,u-x));ctx.scale(-.155,.155);
 ctx.imageSmoothingQuality='high';
 ctx.drawImage(scythe,-1090,-213);ctx.restore();
}
function overlay(ctx,f) {
 ctx.save();ctx.lineWidth=1.7;
 for(const chain of [[6,7,8,10],[12,13,14,16],[19,20,21,22],[23,24,25,26],[4,5,27],[43,44,45,46,47,48],[50,51,52,53,54],[55,56,57,58]]) {
   if(chain[0]>40&&!el('cape').checked&&f.goals)continue;
   ctx.strokeStyle=chain[0]>40?'#ffb730':'#159bcf';
   const pts=chain.map(i=>screen(point(f.world[i],0,0)));
   ctx.beginPath();pts.forEach(p=>ctx.lineTo(...p));ctx.stroke();
   ctx.fillStyle='#fff';
   for(const p of pts){ctx.beginPath();ctx.arc(...p,2.7,0,Math.PI*2);ctx.fill();ctx.stroke()}
 }
 ctx.fillStyle='#66ff99';
 if(f.goals){
  ctx.strokeStyle='#66ff99';
  for(const n of [35,36,37,38]){
   const piece=f.pieces.find(o=>o.part.node===n);
   ctx.beginPath();ctx.moveTo(...screen(armCap(piece,true)));
   ctx.lineTo(...screen(armCap(piece,false)));ctx.stroke();
  }
 }
 for(const n of [37,38]){ctx.beginPath();ctx.arc(...palm(f,n,f.goals ? .09 : undefined),3.5,0,Math.PI*2);ctx.fill()}
 ctx.restore();
}
async function init(){
 if(self!==top)document.querySelector('header').style.display='none';
 let intervals=[];
 // @wardrobe-loader
 const motion=source.scythe ? null : await createFold();
 const scythe=new Image();
 if(!motion){scythe.src=source.scythe;await scythe.decode();}
 for(const id of capeIds) {
   const part=rig.draw.find(p=>p.node===id);
   atlas['red'+id]=material(atlas[meshes[part.mesh].texture],capeColor(id));
 }
 const hoodLayers=hoodMaterial(atlas[meshes[source.hood.mesh].texture],atlas[source.opening],atlas.rubyHair);
 atlas.redHood=hoodLayers.hood;
 atlas.hoodFringe=hoodLayers.fringe;
 atlas.redFolds=material(atlas[meshes[source.folds[0].mesh].texture],foldColor);
 const renderer=new Renderer(off,atlas);
 const [left,right]=Array.from(document.querySelectorAll('canvas'),c=>{const ctx=c.getContext('2d');ctx.scale(2,2);return ctx});
 let running=true,t=0,previous=performance.now();
 function draw(){
  const f=motion ? motion.poseAt(t) : drawables(rig,stockPose(rig,clip,t),geometry);
  for(const ctx of [left,right])ctx.clearRect(0,0,W,H);
  if(motion)motion.reference(right,f);
  else {renderer.paint(f);right.drawImage(off,0,0,W,H);}
  const armed=el('gear').checked;
  const dressed=outfit(f,t);
  const foreground=o=>o.part.node===38||(f.nearSleeve&&o.part.node===36);
  renderer.paint({pieces:armed?dressed.filter(o=>!foreground(o)):dressed});
  left.drawImage(off,0,0,W,H);
  if(armed){
   if(motion)motion.equipment(left,f);else hold(left,f,scythe);
   renderer.paint({pieces:dressed.filter(foreground)});
   left.drawImage(off,0,0,W,H);
  }
  if(motion&&el('sketch').checked)motion.guide(left,f);
  if(el('bones').checked)for(const ctx of motion?[left]:[left,right])overlay(ctx,f);
  if(motion)return motion.update(f);
 // @wardrobe-controls
 for(const id of ['bones','dress','gear','cape','hood','hair','eyes','pants','boots'])el(id).onchange=()=>{
   el('hood').disabled=!el('cape').checked;
   draw();
 };
 if(motion){
  el('sketch').onchange=draw;
  return motion.play(seconds=>{t=seconds;draw()});
 }
 // @wardrobe-playback
