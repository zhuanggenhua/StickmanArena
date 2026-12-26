// Rebuild with Node 22.15+ from the private project checkout. No engine export.
const {writeFileSync,readFileSync}=require('node:fs')
const assert=require('node:assert/strict')
const {join}=require('node:path')
const {cel}=require('./source.cjs')
const {adapt,midpoint,rotate,plus,sub,mul,ray,distance}=require('./adapt.cjs')
const {frames,track,height,touch,motion,land,offset}=require('./trajectory.cjs')
const right='#ff965b',left='#48d5da',ink='#101923',white='#edf3fa',grey='#9eb4c5',gold='#ffe2a5'
const fmt=n=>+n.toFixed(2)
const pt=p=>p.map(fmt).join(',')
const svg=(s,w=320,h=355)=>'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 '+w+' '+h+'" width="'+w+'" height="'+h+'">'+s+'</svg>'
const line=(a,b,color,w,dash=false)=>'<path d="M'+pt(a)+'L'+pt(b)+'" stroke="'+color+'" stroke-width="'+w+'" stroke-linecap="round" '+(dash?'stroke-dasharray="4 6"':'')+'/>'
const dot=([x,y],r,fill,stroke='none',w=0)=>'<circle cx="'+fmt(x)+'" cy="'+fmt(y)+'" r="'+r+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+w+'"/>'
const word=(x,y,t,size=13,c=grey,anchor='middle')=>'<text x="'+x+'" y="'+y+'" font-family="Microsoft YaHei, sans-serif" font-size="'+size+'" text-anchor="'+anchor+'" fill="'+c+'">'+t+'</text>'
const poly=(points,fill,stroke='none',w=1)=>'<polygon points="'+points.map(pt).join(' ')+'" fill="'+fill+'" stroke="'+stroke+'" stroke-width="'+w+'"/>'
const tag=(c,x,y,scale,alpha=1)=>'<image xlink:href="'+c.src+'" x="'+fmt(x-c.x*scale)+'" y="'+fmt(y-c.y*scale)+'" width="'+fmt(c.w*scale)+'" height="'+fmt(c.h*scale)+'" opacity="'+alpha+'" style="image-rendering:pixelated" image-rendering="pixelated"/>'
function board(f,mode){
  const isRig=mode==='rig',isTrace=mode==='trace',air=!!f.target.air
  const p=isRig?adapt(f):f
  const z=isRig?1.188:2.17,base=isRig?[0,0]:[60,140]
  const xy=q=>plus([160,326],mul(sub(q,base),z))
  const points=name=>p[name].map(xy)
  const [head,neck,hip]=points('trunk')
  let s=line([160,14],[160,338],'#324657',1,true)
  s+=line([22,326],[298,326],air?'#425869':'#617687',1.4,air)
  s+=line([155,326],[165,326],grey,1.5)+line([160,321],[160,331],grey,1.5)
  const guides='<g class="axis">'+s+'</g>'
  s=''
  const finish=()=>svg(guides+'<g class="travel"></g><g class="figure">'+s+'</g>')
  if(!isRig)s+=tag(cel(f.id),160,326,z,isTrace?.41:1)
  if(mode==='original')return finish()
  const segment=(a,b,col,width,dashed=false)=>line(a,b,ink,width+3,dashed)+line(a,b,col,width,dashed)
  const joint=(a,col,r=5)=>dot(a,r,ink,col,2.2)
  const limb=(name,col)=>{
    const chain=points(name), leg=name.startsWith('leg')
    let path=leg?segment(hip,chain[0],col,isRig?5:3):''
    const hidden=i=>f.hidden.includes(name+'.'+i)&&!(isRig&&f.target.guard)
    for(let i=0;i<chain.length-1;i++){
      const dashed=hidden(i)
      path+=segment(chain[i],chain[i+1],col,isRig?(leg?7:6):3.8,dashed)
    }
    if(leg){
      const [ankle,toe]=chain.slice(2)
      // Mark the sole separately. Only the rear toe contacts in the kneeling poses.
      const kneel=f.id.startsWith('11,')&&name==='legR'
      let heel=plus(ankle,[name==='legR'?5:-5,0])
      if(air)heel=plus(ankle,mul(sub(ankle,toe),.22))
      else if(!kneel)heel[1]=326
      path+=poly([ankle,toe,heel],col)+line(heel,toe,col,3)
      if(!air)path+=line(kneel?[toe[0]-4,329]:[heel[0],329],[toe[0]+(kneel?4:0),329],gold,3)
    }
    for(let i=0;i<chain.length;i++){
      if(i===0&&leg)continue
      const final=i===chain.length-1
      if(final)path+=dot(chain[i],leg?3.3:isRig?7:4.7,col,ink,1.4)
      else path+=joint(chain[i],col,isRig?5:4)
    }
    return path
  }
  const R=points('right')[0],L=points('left')[0]
  const a=p.nod||0
  const trunk=()=>{
    const waist=plus(mul(neck,.18),mul(hip,.82))
    const axis=mul(sub(L,R),.32)
    let shape=''
    if(isRig){
      shape+=poly([R,L,plus(hip,axis),sub(hip,axis)],'#30495c','#6690a4',1.5)
      shape+=line(sub(waist,axis),plus(waist,axis),'#8ca9bb',5)
      // V denotes the visible front of the gi; no detached shoulder controls.
      const collar=plus(neck,mul(sub(hip,neck),.30))
      for(const side of [-1,1])shape+=line(plus(neck,mul(axis,side*.92)),collar,gold,2.4)
    }
    shape+=segment(hip,neck,white,3.1)+segment(neck,head,white,3.1)+segment(R,L,'#c6d7e4',2.3)
    shape+=joint(hip,white,5)+joint(neck,white,3.5)
    const rad=isRig?34.9:21
    shape+=dot(head,rad,isRig?'#23384a':'none',ink,5)+dot(head,rad,'none',white,2.6)
    const direction=isRig?a+5:Math.atan2(head[0]-neck[0],neck[1]-head[1])*180/Math.PI*.33
    const side=ray(direction,rad)
    shape+=line(plus(head,mul(side,.4)),plus(head,side),white,2.7)
    if(isRig)shape+=line(plus(head,mul(side,.69)),plus(plus(head,mul(side,.69)),ray(direction+90,12)),grey,1.7)
    return shape
  }
  const nearLeft=['41,0','41,1','41,8','41,9'].includes(f.id)
  if(!nearLeft)s+=limb('left',left)
  s+=limb('legR',right)+limb('legL',left)+trunk()+limb('right',right)
  if(nearLeft)s+=limb('left',left)
  if(f.hidden.includes('left.0')){
    const elbow=points('left')[1]
    s+='<g opacity=".77">'+line(L,elbow,left,2.5,true)+joint(L,left,3.4)+'</g>'
  }
  return finish()
}
function effect(){
  let s='',tick=0
  const events=land
  for(const [i,row] of events.entries()){
    const x=94+169*i,c=cel(row.id)
    s+='<g data-ring="'+i+'" role="button" tabindex="0" aria-label="薄环第 '+(i+1)+' 帧，触地后 '+(tick+1)+' 拍"><rect x="'+(x-81)+'" y="12" rx="8" width="162" height="220"/>'
    s+=line([x-81,119],[x+81,119],'#496276',1)
    s+=tag(c,x,119,.95)+word(x,49,'17100,'+i,16,white)+word(x,183,'+'+(tick+1)+' 拍',16,left)
    s+=word(x,213,'持续 '+row.ticks+' 拍',14)
    tick+=row.ticks
    s+='</g>'
    if(i<6)s+=line([x+84,32],[x+84,224],'#344758',1)
  }
  assert.equal(tick,10)
  return svg(s,1200,250)
}
const poses=frames.map(f=>({id:f.id,phase:f.phase,note:f.note,joints:adapt(f),original:board(f,'original'),trace:board(f,'trace'),rig:board(f,'rig')}))
// helpers.cns supplies the facing-relative pivot, state 52 the delay. Both the
// original boards and WebGL consume these native axes and the same exposure list.
const landing={
  first:touch+1, offset,
  cels:land.map(({id})=>{
    const sprite=cel(id)
    return {...sprite,board:tag(sprite,160+offset*2.17,326,2.17)}
  }),
  sequence:land.flatMap((row,i)=>Array(row.ticks).fill(i))
}
assert.deepEqual(landing.sequence,[0,1,2,3,4,4,5,5,6,6])
assert.equal(landing.first,51)
const preview=require('../rig-preview/preview.cjs')
const file=join(__dirname,'study.js')
const prefix='// Generated by build.cjs. Private review only.\nwindow.STUDY='
const capture=require.main===module && process.argv[2]==='--capture'
const prior=capture?null:readFileSync(file,'utf8').replaceAll('\r\n','\n')
const body=capture?preview.capture(motion,process.argv[3],process.argv[4]):
  JSON.parse(prior.slice(prefix.length).trim().slice(0,-1)).body
preview.check(body,motion)
const study={fps:60,poses,track,height,touch,landing,fx:effect(),body,
 source:'https://network.mugenguild.com/balthazar/hyperdbz/character-info.html?name=Goku',
 timing:'Team Z2 · Goku Z2 普通垂直跳　/　60 拍每秒。起跳 4 拍、腾空 40 拍、落地 10 拍，首尾各加 6 拍戒备。原始帧来自角色包，位移与节奏按 AIR 和控制文件推算。三栏可切换完整起落与局部定轴，方便比对脚底和手臂。',
 fxNote:'17100 落地薄环在触地后一拍出现，向身后偏移 11 单位，7 张原帧共 10 拍。网页将薄环投到擂台地面，按原层级置于人物后方。切到斜视可检查透视。起跳控制中的 15999 是空帧。'}
const output=prefix+JSON.stringify(study,(_,v)=>typeof v==='number'?+v.toFixed(6):v)+';\n'
if(capture)writeFileSync(file,output)
else assert(prior===output,'Saved comparison differs from the current source')
console.log('DuelBody · 05_03 · both guards match native samples, '+body.images.length+' unique renders')
console.log('Jump 001: '+poses.length+' unique poses, '+track.length+' exposures, 54 + 12 ticks')
module.exports={study,motion,svg,word,line,dot,tag,board}
