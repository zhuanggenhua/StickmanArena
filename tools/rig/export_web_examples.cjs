// Execute the supplied source at its authored review rate. Record actor
// holds and non-character draw calls, never a flattened arena or actor.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto');
const {pathToFileURL,fileURLToPath}=require('node:url');
const {loadImage,createCanvas}=require('@napi-rs/canvas');
const root=path.resolve(__dirname,'../..'),dir='tools/animation/vfx-web/outputs/remaining/',out='tools/animation/work/spartan-28/web_example_assets/';
const digest={},rel=p=>path.relative(root,p).replaceAll('\\','/');
function mark(p){
  digest[p]=crypto.createHash('sha256').update(fs.readFileSync(path.join(root,p))).digest('hex');return p;
}
const context=createCanvas(1,1).getContext('2d'),white=()=>[1,0,0,1,0,0];
let frames,ops,mode,code;
const ctx={
  save(){context.save()},restore(){context.restore()},translate(x,y){context.translate(x,y)},
  scale(x,y){context.scale(x,y)},rotate(t){context.rotate(t)},
  drawImage(image,...args){
    const m=context.getTransform(),matrix=[m.a,m.b,m.c,m.d,m.e,m.f];
    const name=path.basename(image.path,'.webp');
    if(code==='002'&&['idle','guard','crossbow-up','crossbow-up-empty'].includes(name)){
      actor(m.e,m.f+155*(367/384-.5),name,{flip:m.a<0,common:true});
      return;
    }
    if(args.length===4)args.unshift(0,0,image.width,image.height);
    ops.push({sprite:mark(image.path),matrix,args});
  }
};
function actor(x,y,pose,opt={}){
  const flip=opt.flip?-1:1;
  ops.push({actor:pose,common:!!opt.common,alpha:opt.alpha??1,x,y,flip});
}
class RawImage{
  set src(value){
    this.path=rel(fileURLToPath(value));
    this.promise=loadImage(path.join(root,this.path)).then(im=>{
      this.naturalWidth=this.width=im.width;this.height=im.height;this.complete=true;this.onload?.();
    });
  }
  decode(){return this.promise}
}
const w={window:null,URL,Image:RawImage,document:{currentScript:{src:pathToFileURL(path.join(root,dir+'common.js')).href}}};
w.window=w;
w.substitutionSmoke=(_,x,y,age)=>{
  if(age<0||age>.715)return ()=>{};
  function layer(group){
    const i=Math.floor(age*60);
    ops.push({sprite:mark('assets/presentation/fx/substitution/'+group+'.png'),matrix:white(),
      args:[336*(i%8),288*Math.floor(i/8),336,288,x-168,y-144,336,288]});
  }
  layer('back');return ()=>layer('front');
};
(async()=>{
 for(const file of ['common.js','anime.js'])vm.runInNewContext(fs.readFileSync(path.join(root,mark(dir+file)),'utf8'),w);
 await Promise.all([w.commonReady,w.animeReady]);
 for(const file of ['player.js','moves.js','art/poses.json','art/crossbow-up.webp','art/crossbow-up-empty.webp','stage.webp','substitution.js','idle.webp','charge.webp','attack.webp'])mark(dir+file);
 for(const file of ['assets/rigs/martial_remaining_web.json','assets/presentation/fx/remaining-ninja/source.json',
   'assets/presentation/fx/anime-static/source.json','tools/rig/bake_web_examples.py','tools/rig/export_web_examples.cjs',
   out+'common.json',out+'crossbow-up.png',out+'crossbow-up-empty.png'])mark(file);
 const cases={};
 for(const [id,option] of [['002','miss'],['110','hit'],['133','hit'],['133','miss']]){
   code=id;mode=option;
   const fps=id==='110'?60:30,duration=id==='110'?2.65:4;frames=[];
   for(let i=0;i<=duration*fps;i++){
     ops=[];const state={ctx,x:270,y:330,target:680,mode,fighter:actor};
     (code==='002'?w.drawCommon:w.drawAnime)(state,code,i/fps);
     frames.push({time:i/fps,ops});
   }
   cases[id+'-'+mode]={id,mode,fps,duration,frames};
 }
 fs.writeFileSync(path.join(root,out+'examples.json'),JSON.stringify({sources:digest,cases}));
 console.log('WEB_EXAMPLE_EXPORT_OK',Object.entries(cases).map(([k,c])=>[k,c.frames.length]));
})().catch(e=>{console.error(e);process.exitCode=1});
