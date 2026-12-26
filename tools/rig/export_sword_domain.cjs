// Offline sampling of the seven independent studies in sword-domain.html.
// Keep source world tips and painter order. No #arena or movie frames are inputs.
'use strict';
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),assert=require('node:assert/strict');
const {createHash}=require('node:crypto'),{gzipSync}=require('node:zlib');
const {createCanvas,loadImage,Path2D}=require('@napi-rs/canvas');
const root=path.resolve(__dirname,'../..'),web=path.join(root,'tools/animation/vfx-web/outputs');
const out=path.join(root,'tools/animation/work/spartan-28/sword_domain_candidate_assets');
fs.mkdirSync(out,{recursive:true});
const sha=b=>createHash('sha256').update(b).digest('hex'),sources={};
function source(file){
 const p=path.join(web,file),buf=fs.readFileSync(p);
 sources[path.relative(root,p).replaceAll('\\','/')]=sha(buf);
 return buf.toString();
}
function once(text,needle,change){
 assert.equal(text.split(needle).length,2,needle);
 return text.replace(needle,change);
}
const studies={
 'silver-swarm':['swarm&fx=silver',8.65],'legacy':['wanjian',6.4],'legacy-swarm':['swarm',8.65],
 'myriad':['myriad',5.05],wave:['fate',11.45],classic:['fate&domain=classic',9.1],wash:['fate&domain=wash',11.45],
};
const demo=source('sword-domain-v2/player.js');
const common=source('sword-domain/data.js')+'\n'+source('sword-domain-v2/references.js');
const swarm=once(source('sword-domain-v2/swarm.js'),'return {reset,clear,command,status,events,paint};',
 'return {reset,clear,command,status,events,paint,frame};');
const myriad=once(source('sword-domain/swords.js'),'globalThis.swordVfx={','globalThis.swordVfx={swarm,splitBlades,swarmBlade,secondaryBlade,');
const silver=source('sword-domain-v2/silver-flow.js');
const fate=source('sword-domain-v2/fate.js');
const shared={};shared.window=shared;vm.runInNewContext(common,shared);
const src=shared.swordData.art;
const options={casterX:320,targetX:660,mirror:false,hit:true};
function bytes(url){assert(url.startsWith('data:image/'));return Buffer.from(url.split(',')[1],'base64')}
function png(name,img){
 const canvas=createCanvas(img.width,img.height);canvas.getContext('2d').drawImage(img,0,0);
 fs.writeFileSync(path.join(out,name+'.png'),canvas.toBuffer('image/png'));
}
const blank=createCanvas(1,1).getContext('2d');
const rgba=new Map();
function parseColor(style){
 if(!rgba.has(style)){
   blank.clearRect(0,0,1,1);blank.fillStyle=style;blank.fillRect(0,0,1,1);
   const pixel=blank.getImageData(0,0,1,1).data;
   rgba.set(style,[...pixel].map(v=>v/255));
 }
 return rgba.get(style);
}
// Only reusable local, authored shapes go into this sheet. Effects remain
// vertex strips, particles and individually posed weapons in Godot.
class Atlas{
 constructor(){
   this.size=4096;this.image=createCanvas(this.size,this.size);this.ctx=this.image.getContext('2d');
   this.x=1;this.y=1;this.row=0;this.cells=new Map();
   this.solid=this.add('white',8,8,(c)=>{c.fillStyle='white';c.fillRect(0,0,8,8)});
 }
 add(key,w,h,draw){
   if(this.cells.has(key))return this.cells.get(key);
   assert(w>0&&h>0&&w<700&&h<700,[key,w,h].join(' '));
   if(this.x+w+1>=this.size){this.y+=this.row+4;this.row=0;this.x=1}
   assert(this.y+h+1<this.size,'atlas exhausted: '+key);
   const box=[this.x,this.y,w,h];this.x+=w+4;this.row=Math.max(this.row,h);
   const c=this.ctx;c.save();c.translate(...box.slice(0,2));c.beginPath();c.rect(0,0,w,h);c.clip();draw(c);c.restore();
   this.cells.set(key,box);return box;
 }
 save(key){
   fs.writeFileSync(path.join(out,key+'.png'),this.image.toBuffer('image/png'));
 }
}
class Gradient {
 constructor(type,args){this.type=type;this.args=args;this.stops=[]}
 addColorStop(u,color){this.stops.push([u,color])}
}
function cross(a,b,c){return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])}
function triangulate(v){
 const result=[],left=v.map((_,i)=>i);
 const sense=Math.sign(v.reduce((s,p,i)=>s+cross([0,0],p,v[(i+1)%v.length]),0));
 while(left.length>3){
   const n=left.length;let index=-1;
   for(let j=0;j<n;j++){
     const a=left[(j+n-1)%n],b=left[j],c=left[(j+1)%n];
     if(cross(v[a],v[b],v[c])*sense<0)continue;
     if(left.some(i=>i!==a&&i!==b&&i!==c&&cross(v[a],v[b],v[i])*sense>1e-7&&cross(v[b],v[c],v[i])*sense>1e-7&&cross(v[c],v[a],v[i])*sense>1e-7))continue;
     result.push(a,b,c);index=j;break;
   }
   // Degenerate ribbon folds are represented by successive triangle pairs.
   if(index<0){for(let j=2;j<n;j++)result.push(left[0],left[j-1],left[j]);return result}
   left.splice(index,1);
 }
 return result.concat(left);
}
const ID=[1,0,0,1,0,0];
function world(x,y,z){const k=1+z*.00062;return [490+(x-490)/k,(314+z*.265-y)/k,z]}
class Batch {
 constructor(atlas,pass){
  this.atlas=atlas;this.pass=pass;this.stream=[];this.indices=[];this.stack=[];this.canvas={};
  this.m=ID.slice();this.globalAlpha=1;this.lineWidth=1;this.depth=0;this.bindings=[];
 }
 save(){this.stack.push([this.m.slice(),this.globalAlpha,this.lineWidth,this.fillStyle,this.strokeStyle,this.clipRect])}
 restore(){[this.m,this.globalAlpha,this.lineWidth,this.fillStyle,this.strokeStyle,this.clipRect]=this.stack.pop()}
 translate(x,y){const m=this.m;m[4]+=m[0]*x+m[2]*y;m[5]+=m[1]*x+m[3]*y}
 scale(x,y){const m=this.m;m[0]*=x;m[1]*=x;m[2]*=y;m[3]*=y}
 rotate(t){const [a,b,c,d,x,y]=this.m,s=Math.sin(t),v=Math.cos(t);this.m=[a*v+c*s,b*v+d*s,c*v-a*s,d*v-b*s,x,y]}
 beginPath(){this.points=[];this.closed=false}
 closePath(){this.closed=true}
 moveTo(x,y){this.points.push([x,y])}
 lineTo(x,y){this.moveTo(x,y)}
 rect(x,y,w,h){this.points=[[x,y],[x+w,y],[x+w,y+h],[x,y+h]];this.closed=true}
 clip(){assert.equal(this.points.length,4);this.clipRect=[...this.points[0],...this.points[2]]}
 arc(x,y,r,start,end){this.ellipse(x,y,r,r,0,start,end)}
 ellipse(x,y,w,h,a,start,end){
  const n=24;
  for(let i=0;i<n;i++){const t=start+(end-start)*i/n;this.lineTo(x+w*Math.cos(t),y+h*Math.sin(t))}
 }
 createLinearGradient(...args){return new Gradient('linear',args)}
 createRadialGradient(...args){return new Gradient('radial',args)}
 emit(points,tint,uv,order){
  const [a,b,c,d,ox,oy]=this.m,i0=this.stream.length/9;
  const color=[...tint];color[3]*=this.globalAlpha;if(color[3]<=0)return;
  for(let i=0;i<points.length;i++){
    const [x,y]=points[i],p=world(a*x+c*y+ox,b*x+d*y+oy,this.depth);
    this.stream.push(...p,...(uv?uv[i]:[4,4]),...color);
  }
  for(const j of order)this.indices.push(i0+j)
 }
 fillRect(x,y,w,h){this.rect(x,y,w,h);this.fill()}
 fill(){
  const p=this.points,style=this.fillStyle;if(p.length<3)return;
  if(typeof style==='string'){this.emit(p,parseColor(style),null,triangulate(p));return}
  const radial=style.type==='radial',w=radial?64:8,h=64;
  const [x,y,r,x1,y1,r1]=style.args;
  if(radial)assert(x===x1&&y===y1);
  else assert(x===r);
  const [s,t]=this.atlas.add(JSON.stringify([style.type,style.stops,radial?r/r1:0]),w,h,c=>{
   const g=radial?c.createRadialGradient(32,32,32*r/r1,32,32,32):c.createLinearGradient(0,0,0,h);
   for(const v of style.stops)g.addColorStop(...v);
   c.fillStyle=g;c.fillRect(0,0,w,h)
  });
  const uv=p.map(([u,v])=>radial?[s+32+(u-x)*32/r1,t+32+(v-y)*32/r1]:[s+4,t+h*(v-y)/(x1-y)]);
  this.emit(p,[1,1,1,1],uv,triangulate(p))
 }
 stroke(){
  const p=this.points;
  for(let i=1;i<p.length+Number(this.closed);i++){
   const [x,y]=p[i-1],[u,v]=p[i%p.length],d=Math.hypot(u-x,v-y);if(!d)continue;
   const r=this.lineWidth*.5/d,dx=(y-v)*r,dy=(u-x)*r;
   this.emit([[x+dx,y+dy],[x-dx,y-dy],[u-dx,v-dy],[u+dx,v+dy]],parseColor(this.strokeStyle),null,[0,1,2,2,3,0])
  }
 }
 sprite([s,t,sw,sh],x,y,w=sw,h=sh){
  let l=x,r=x+w,b=y+h,a=y;
  if(this.clipRect){const [x0,y0,x1,y1]=this.clipRect;l=Math.max(x0,x);r=Math.min(r,x1);a=Math.max(y0,y);b=Math.min(y1,b)}
  if(l>=r||a>=b)return;
  const points=[[l,a],[r,a],[r,b],[l,b]];
  this.emit(points,[1,1,1,1],points.map(([u,v])=>[s+sw*(u-x)/w,t+sh*(v-y)/h]),[0,1,2,2,3,0])
 }
 drawImage(image,x,y,w,h){
  if(image.external)return;
  if(!this.atlas.byImage)this.atlas.byImage=new Map();
  const map=this.atlas.byImage;
  if(!map.has(image))map.set(image,this.atlas.add('img'+map.size,image.width,image.height,c=>c.drawImage(image,0,0)));
  this.sprite(map.get(image),x,y,w,h)
 }
}

// Emulate only the WebGL transfer calls. Vertices and shader text are from the authored renderer.
function silverFlow(ctx){
 let data;const draws=[];
 const gl=new Proxy({
   getShaderParameter:()=>true,getProgramParameter:()=>true,
   bufferData:(target,value)=>{data=value.slice()},
   drawArrays:()=>draws.push(data),
 },{get:(o,k)=>k in o?o[k]:k===k.toUpperCase()?k:(()=>{})});
 ctx.document={createElement:()=>({external:true,getContext:()=>gl})};
 vm.runInNewContext(silver,ctx);
 return {gpu:ctx.createSilverFlow({}),draws}
}
// The source draws these by joint, not as a skeleton atlas. Preserve each
// independently authored part in local space, plus its transform, ID and order.
function paintBone(name,fn,c,args){
 if(!(c instanceof Batch))return fn(c,...args);
 const anchor=typeof args[0]==='object'?args[0]:{x:args[0],y:args[1]};
 const x=anchor.x,y=anchor.y;
 assert(Number.isFinite(x+y),name);
 // The actor now uses the live original 05_03 rig. Only original weapons
 // are standalone pixel parts; original limb/face/sash images are not drawn.
 if(name!=='falchion'){c.bindings.push([name,x,y,c.stream.length/9,'rig']);return;}
 const n=220,mid=n/2,buffer=createCanvas(n,n),g=buffer.getContext('2d');
 g.translate(mid-x,mid-y);fn(g,...args);
 const a=g.getImageData(0,0,n,n).data;
 let l=n,t=n,r=-1,b=-1;
 for(let i=3;i<a.length;i+=4)if(a[i]){
   const j=i>>2,v=j%n,h=Math.floor(j/n);
   l=Math.min(l,v);t=Math.min(t,h);r=Math.max(r,v);b=Math.max(b,h)
 }
 assert(r>=0&&l>0&&t>0&&r<n-1&&b<n-1,name);
 const w=r+1-l,h=b+1-t,key=name+sha(g.getImageData(l,t,w,h).data);
 const rect=c.atlas.add(key,w,h,cc=>cc.drawImage(buffer,l,t,w,h,0,0,w,h));
 c.bindings.push([name,x,y,c.stream.length/9,...rect]);
 c.sprite(rect,x+l-mid,y+t-mid);
}
function packFrame(v){
 const n=v.stream.length/9;
 assert(Number.isInteger(n)&&v.stream.every(Number.isFinite));
 const f=new Float32Array(n*9);
 for(let i=0;i<n;i++){
   const j=i*9;
   f[3*i]=v.stream[j];f[3*i+1]=v.stream[j+1];f[3*i+2]=v.stream[j+2];
   f[3*n+2*i]=v.stream[j+3]/4096;f[3*n+2*i+1]=v.stream[j+4]/4096;
   for(let k=0;k<4;k++)f[n*5+4*i+k]=v.stream[j+5+k];
 }
 return Buffer.concat([Buffer.from(f.buffer),Buffer.from(new Int32Array(v.indices).buffer)])
}
function bufferSilver(batch,gpu){
 for(const draw of gpu.draws.splice(0)){
  for(let i=0;i<draw.length;i+=8){
   batch.indices.push(batch.stream.length/9);
   batch.stream.push(...world(draw[i],draw[i+1],draw[i+4]),draw[i+2]*4096,draw[i+3]*4096,...draw.subarray(i+4,i+8));
  }
 }
}
function sourceGL(fragment){
 // Preserve both color equations, including sampling the already-rendered
 // fighters for the second pass. Godot SCREEN_UV increases down the viewport.
 return 'shader_type canvas_item;\nrender_mode unshaded;\n'+fragment
 .replace(/^#version 300 es/,'').replace(/precision highp float;/,'')
 .replace('uniform sampler2D stageTex,realmTex;', 'uniform sampler2D stageTex:hint_screen_texture,filter_linear,repeat_disable;\nuniform sampler2D realmTex:filter_linear,repeat_disable;')
 .replace('uniform float boundary,clock,flip,origin,foreground;', ['boundary','clock','flip','origin','foreground'].map(k=>'uniform float '+k+';').join('\n'))
 .replace('out vec4 color;', 'vec2 source_uv(vec2 pos){return vec2(pos.x,1.0-pos.y);}')
 .replace('mat2(1.57,-1.19,1.19,1.57)','mat2(vec2(1.57,-1.19),vec2(1.19,1.57))')
 .replace(/texture\((stageTex|realmTex),([^;]+)\)\.rgb;/g,'texture($1,source_uv($2)).rgb;')
 .replace('void main()','void fragment()').replace('gl_FragCoord.xy/sz','vec2(UV.x,1.0-UV.y)')
 .replace('color=vec4(base,1.);','COLOR=vec4(base,1.);')+'\n'
}
function sourceSilver(){
 const frag=silver.split('compile(gl.FRAGMENT_SHADER,`#version 300 es')[1].split('`);')[0];
 return frag.replace(/^[\s\S]*?void main\(\)\{/,`shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D steel:filter_linear_mipmap,repeat_disable;
uniform float side;
varying vec4 v;
void vertex(){v=CUSTOM0;}
void fragment(){vec2 uv=UV;`).replace('outColor=vec4(min(c,vec3(1.))*a,a);','ALBEDO=min(c,vec3(1.)); ALPHA=a;')+'\n'
}
async function build(key){
 const [move,duration]=studies[key],domain=move.startsWith('fate'),rain=key==='myriad';
 const mode=domain?'fate':rain?'rain':key==='legacy'?'current':'swarm',classic=key==='classic';
 const cfg=vm.runInNewContext(demo.slice(demo.indexOf('const modes='),demo.indexOf('const labels='))+'modes.'+mode,{classic,window:shared});
 assert.equal(cfg.end,duration);
 const commands=cfg.demo.map(([at,key])=>({at,key})),ctx={Path2D,URLSearchParams,options:()=>options,
   log:commands,classic,caster:320,location:{search:'?move='+move},document:{createElement:()=>createCanvas(1,1)},
   Image:require('@napi-rs/canvas').Image,fateFieldAssets:shared.fateFieldAssets,paintBone,
   hardwareHost:{draw:()=>true,canvas:{external:true}},worldTexture:null};
 ctx.window=ctx;
 const atlas=new Atlas();
 let gpu,sim,ember;
 if(domain){
   let script=once(fate,'let hardware;','let hardware=hardwareHost;globalThis.sourceFragment=frag;');
   const targetHands=JSON.parse(fs.readFileSync(path.join(out,'fate-hands.json'),'utf8'));
   ctx.targetHandsAt=age=>targetHands.hands[Math.max(0,Math.min(1640,Math.round(age*1000)))];
   script=once(script,'function poseHands(s){','function sourcePoseHands(s){');
   script=once(script,'  function bladePoint(hand,u){',`  function poseHands(s){
     const original=sourcePoseHands(s),adapted=targetHandsAt(s.action==='melee'?s.age:0);
     return original.map((h,j)=>({...h,p:point(adapted[j][0],adapted[j][1])}));
   }
   function bladePoint(hand,u){`);
   script=once(script,"    line(c,sh,point(p[4],p[5]+5),'#131017',5);",'');
   for(const name of ['leg','glove','sash','torso','drawHead','fist','falchion']){
    script=once(script,'function '+name+'(c,','function '+name+'(c,...args){return paintBone("'+name+'",raw_'+name+',c,args)} function raw_'+name+'(c,');
   }
   const field=demo.slice(demo.indexOf('const clamp=n=>'),demo.indexOf('function capable'));
   vm.runInNewContext(script+'\n'+field,ctx);
   await ctx.fateField.ready;
   ember=await loadImage(bytes(src.ember));
   fs.writeFileSync(path.join(out,key+'.gdshader'),sourceGL(ctx.sourceFragment));
   if(process.env.DOMAIN_SHADER_ONLY)return;
 }else if(rain){
   vm.runInNewContext(once(myriad,'for(const {s,echo,state,z} of sorted){','for(const {s,echo,state,z} of sorted){ctx.depth=z;'),ctx);
   assert.equal(ctx.swordVfx.swarm.length,37);assert.equal(ctx.swordVfx.splitBlades.length,29);
 }else{
   if(key==='silver-swarm')gpu=silverFlow(ctx);
   vm.runInNewContext(once(swarm,'for(const {s,now,ribbon,resting} of current.visible){',
     'for(const {s,now,ribbon,resting} of current.visible){ctx.depth=now.p.z;'),ctx);
   const conf={...options,gpu:gpu?.gpu,renewSingle:mode==='current'};
   sim=ctx.SwordSwarm.create(conf);
   sim.reset(conf,commands[0].at);
   for(const e of commands.slice(1))assert(sim.command(e.key,e.at,options).ok,'command refused: '+e.key);
 }
 const fd=fs.openSync(path.join(out,key+'.bin'),'w'),frames=[];
 let offset=0;
 for(let i=0;i<=Math.ceil(duration*30);i++){
   const time=Math.min(i/30,duration),s=domain?ctx.fieldAt(time):null;
   const rec={time,parts:[],caster:s?.casterX??320,cell:0,hurt:false,flash:false};
   if(domain){
     Object.assign(rec,{action:s.action,age:s.age,boundary:s.boundary,actor_offset:ctx.fateField.actorOffset(s)});
     rec.rig_frame=s.action==='melee'?Math.max(0,Math.min(1640,Math.round(s.age*1000))):0;
     rec.actualHands=ctx.targetHandsAt(s.action==='melee'?s.age:0);
     rec.hurt=(ctx.fateField.events[s.action]?.contacts??[]).some(x=>s.age>=x&&s.age<x+.19)
   }else if(rain){
     rec.cell=time<1.94?Math.min(15,Math.floor(time*24)):Math.min(56,16+Math.floor((time-1.94)*24));
     const impact=[3.29,3.59,3.92].findLast(x=>time>=x&&time<x+.35);
     rec.hurt=impact!==undefined;rec.flash=rec.hurt&&time-impact<.057
   }else if(time>=commands[0].at){
     rec.cell=Math.min(15,Math.floor((time-commands[0].at)*24));
     rec.hurt=sim.events(time-.22,time).some(e=>e.type==='hit');
     rec.status=sim.status(time);rec.tips=sim.frame(time).visible.map(({s,now})=>[s.id,now.p.x,now.p.h,now.p.z]);
   }
   for(const pass of domain?['background','back','actor','front']:['ground','back','front']){
     const c=new Batch(atlas,pass);
     if(domain){
       if(pass==='actor'){ctx.fateField.drawCaster(c,s,ember);rec.joints=c.bindings}
       // The full realm at the end of the wipe is bound directly in Godot.
       else if(pass!=='background'||s.boundary<.9998)ctx.fateField.paint(c,{...s,pass});
     }else if(rain){
       if(pass==='ground'&&time>2.44&&time<4.83){
         const shade=Math.min(1,(time-2.44)/.58)*Math.min(1,(4.83-time)/.51);
         c.save();c.translate(660,305);c.scale(1,.43);
         const g=c.createRadialGradient(0,0,12,0,0,306);
         g.addColorStop(0,'rgba(28,45,68,'+.36*shade+')');g.addColorStop(.63,'rgba(36,50,66,'+.23*shade+')');g.addColorStop(1,'transparent');
         c.fillStyle=g;c.fillRect(-306,-306,612,612);c.restore()
       }
       ctx.swordVfx.paint(c,time,{...options,move:'myriad',pass});
     }else if(time>=commands[0].at){
       sim.paint(c,time,{...options,pass});
       if(gpu)bufferSilver(c,gpu)
     }
     assert.equal(c.stack.length,0);
     if(!c.stream.length)continue;
     const batches=[];
     if(domain&&pass==='actor'){
       const blades=c.bindings.filter(v=>v[0]==='falchion');assert.equal(blades.length,2);
       const front=new Set();
       for(const j of (s.action==='melee'&&s.age>=.248&&s.age<=.463?[0,1]:[1]))
         for(let k=0;k<4;k++)front.add(blades[j][3]+k);
       for(const name of ['actor_back','actor_front']){
         const indices=[];
         for(let j=0;j<c.indices.length;j+=3){
           const tri=c.indices.slice(j,j+3),kind=front.has(tri[0]);
           assert(tri.every(v=>front.has(v)===kind));
           if(kind===(name==='actor_front'))indices.push(...tri);
         }
         if(indices.length)batches.push([name,{stream:c.stream,indices}]);
       }
     }else batches.push([pass,c]);
     for(const [name,batch] of batches){
       const raw=packFrame(batch),buf=gzipSync(raw,{level:2});
       fs.writeSync(fd,buf);
       rec.parts.push([name,offset,buf.length,raw.length,batch.stream.length/9]);offset+=buf.length;
     }
   }
   frames.push(rec);
 }
 fs.closeSync(fd);if(!gpu)atlas.save(key);
 const name='sword-domain.html?move='+move;
 const info={key,duration,entry:name,fps:30,mode,commands,frames,sources,version:1,sha256:sha(fs.readFileSync(path.join(out,key+'.bin')))};
 fs.writeFileSync(path.join(out,key+'.json'),JSON.stringify(info));
 console.log(key,frames.length,'samples',atlas.cells.size,'local shapes',offset,'bytes');
}
async function main(){
 for(const name of ['stage','blade','stick-target-idle','stick-target-hurt','stick-target-hurt-flash'])png(name,await loadImage(bytes(src[name])));
 png('world',await loadImage(bytes(shared.fateFieldAssets.world)));
 fs.writeFileSync(path.join(out,'silver.gdshader'),sourceSilver());
 for(const key of process.argv.length>2?process.argv.slice(2):Object.keys(studies))await build(key)
}
main().catch(e=>{console.error(e.stack);process.exitCode=1});
