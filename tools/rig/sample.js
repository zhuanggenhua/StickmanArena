// Preserve the original weighted bind coordinates. Only bone transforms,
// visibility and attachment order are sampled. No character frame atlas.
const images=[], parts=[], motions={}, sheets=new Map(), ids=new Map();
const png=c=>{images.push(c.toDataURL());return images.length-1};
const canvas=(w,h)=>Object.assign(document.createElement('canvas'),{width:w,height:h});
const atlas={};
for(const [id,tex] of Object.entries(textures)){
 const im=new Image(); im.src=tex.url; await im.decode();
 atlas[id]=im;
}
if(options.gi)atlas.gi=giMaterial(atlas[geometry[rig.draw.find(o=>o.node===35).mesh].texture]);
function partId({part,mesh}){
 if(ids.has(part.node))return ids.get(part.node);
 const name=mesh.texture;
 if(!sheets.has(name)){
   const im=atlas[name],c=canvas(im.width,im.height);
   c.getContext('2d').drawImage(im,0,0);sheets.set(name,png(c));
 }
 const id=parts.length;ids.set(part.node,id);
 parts.push({sheet:sheets.get(name),indices:mesh.indices,node:part.node,
   uv:mesh.vertices.map(v=>[v.uv[0],1-v.uv[1]]),
   weights:mesh.vertices.map(v=>v.weights.length?v.weights.map(w=>[part.targets[w.j],...w.xy,w.weight]):
    [[part.node,v.xy[0]*(part.flip[0]?-1:1),v.xy[1]*(part.flip[1]?-1:1),1]])});
 return id;
}
// Capture the approved accessory artwork once at 2x in its own local space.
const accessories=[];
function gear(f,mats,order){
 const a=attach(f),ctx=canvas(1,1).getContext('2d');
 let slot=0;
 function at([x,y],r,s,fn,sy=s){
   const bone=rig.nodes.length+slot;
   if(!accessories[slot]){
     const w=slot===0?896:320,h=320,c=canvas(w,h),pen=c.getContext('2d');
     pen.translate(w/2,h/2);pen.scale(2*s,2*sy);pen.lineCap=pen.lineJoin='round';fn(pen);
     const id=parts.length;
     parts.push({sheet:png(c),indices:[0,1,2,0,2,3],node:bone,
       uv:[[0,0],[1,0],[1,1],[0,1]],weights:[[-1,-1],[1,-1],[1,1],[-1,1]].map(([u,v])=>[[bone,u*w/4,v*h/4,1]])});
     accessories[slot]={id};
   }
   mats.push(Math.cos(r),Math.sin(r),-Math.sin(r),Math.cos(r),x-origin,y-ground);
   order.push(accessories[slot++].id);
 }
 at(a.right[0],-1.13+(a.right[1]-bind.right[1])*.45,.86,spearArt,.78);

 dress(ctx,a,true,at);
 order.unshift(order.splice(order.length-slot,1)[0]);
}

function sampleBones(p){
 const f=drawables(rig,p,geometry);
 const shown=options.gi?giPieces(f.pieces,true):f.pieces.filter(({part:{node:i}})=>i===2||i===5||(i>=47&&i<=54));
 const order=shown.map(partId),mats=[];
 for(const [a,b,c,d,x,y] of f.world)mats.push(a*viewScale,-b*viewScale,c*viewScale,-d*viewScale,x*viewScale,-y*viewScale);
 if(!options.gi)gear(f,mats,order);
 return [order,mats];
}
function add(name,count,pose,sourceName,loop=false){
 const data=[],orders=[];
 for(let k=0;k<count;k++){
   const [order,m]=sampleBones(pose(k/60,k));
   orders.push(order);data.push(...m);
 }
 if(!data.every(Number.isFinite))throw Error(name+' invalid bone');
 const raw=new Uint8Array(new Float32Array(data).buffer);
 let bytes='';
 for(let i=0;i<raw.length;i+=8192)bytes+=String.fromCharCode(...raw.slice(i,i+8192));
 motions[name]={source:sourceName,orders,frames:btoa(bytes),loop};
}
for(const [name,c] of Object.entries(options.clips)){
 const mapped={Running:'Run',Death:'Defeat',Hit:'Hurt'}[name]||name;
 add(mapped,Math.round(c.length*60),t=>stockPose(rig,c,t),c.name,['Idle','Walk','Running'].includes(name));
}
if(options.gi){
 add('Kaioken',144,t=>{
   const p=spiritPose(Math.min(t,1.5),kaiStudy(t,3.8));p[30].order=15;
   if(t<14/30){p[43].order=16;p[44].order=17;p[14].order=18;p[20].order=19;p[45].order=21;p[46].order=22}
   return p;
 },'kaiStudy (ground)');
 add('QiGong',72,(t,k)=>spiritPose(t,waveStudy(k/2)),'waveStudy 236S');
 add('yuanqidan',174,t=>spiritPose(t,spiritStudy(t)),'spiritStudy');
}
return {images,parts,motions,rig:rig.name,rate:60,paths:rig.nodes.map(n=>n.path),bones:rig.nodes.length+accessories.length};
