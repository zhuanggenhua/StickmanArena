// Bake only model-space transforms and draw order. The reference and the
// stage consume the same approved exposures, including repeated drawings.
const fs=require('node:fs'), path=require('node:path'), assert=require('node:assert/strict')
const {createHash}=require('node:crypto')
const {sheet}=require('./board/build.cjs')
const {pt,rot,angle,modelPerHeight,ends,span}=require('../rig-preview/spartan-28.cjs')
const {checkPlanes,soleReader}=require('../rig-preview/arm-audit.cjs')
const {solve2}=require('../rig-preview/motion-fit.cjs')
const player=require('../rig-preview/preview.cjs').equipped('spartan',{palmPass:true})
const rig=require('../../../../assets/rigs/spartan/rig.json')
const idle=require('../../../../assets/rigs/spartan_idle.json')
const run=Buffer.from(require('../../../../assets/rigs/spartan_run.json').frames,'base64')
const rest=Buffer.from(idle.frames,'base64').subarray(0,rig.bones*24)
const slot=n=>rig.parts.findIndex(p=>p.node===n)
const bottom=soleReader(rig,path.resolve(__dirname,'../../../../assets/rigs/spartan'),2)
const planes=[[143],[52,54,141],[47,50,138],[48,49,137],[2,5,139,140],[51,53,142],[136]].map(nodes=>nodes.map(slot))
const order=planes.flat()
const rad=Math.PI/180
const add=([x,y],[a,b])=>[x+a,y+b], sub=([x,y],[a,b])=>[x-a,y-b]
const turn=([x,y],a)=>[x*Math.cos(a*rad)-y*Math.sin(a*rad),x*Math.sin(a*rad)+y*Math.cos(a*rad)]
const direction=(a,b)=>angle(sub(b,a))
const offset=(p,a,len)=>add(p,turn([len,0],a))
const distance=(a,b)=>Math.hypot(...sub(a,b))
const file=path.join(__dirname,'action.js')
const sha=data=>createHash('sha256').update(data).digest('hex')
const boardFile=fs.readFileSync(path.join(__dirname,'board/sheet.js'),'utf8').replaceAll('\r\n','\n')
const boardId=sha(boardFile)
const snapshot=JSON.parse(boardFile.trim().slice('window.POSE_BOARD='.length,-1))
assert.deepEqual(snapshot,JSON.parse(JSON.stringify(sheet,(_,v)=>typeof v==='number'?+v.toFixed(5):v)),'Review board changed')
function bake(p){
  const raw=Buffer.from(rest)
  // Apply rigid deltas to the original bases. Never derive scales from artwork.
  function place(id,origin,degrees){
    const j=id*24
    for(const k of [0,8]){
      const [x,y]=turn([rest.readFloatLE(j+k),rest.readFloatLE(j+k+4)],degrees)
      raw.writeFloatLE(x,j+k)
      raw.writeFloatLE(y,j+k+4)
    }
    raw.writeFloatLE(origin[0],j+16)
    raw.writeFloatLE(origin[1],j+20)
  }
  const lean=direction(p.far[0],p.near[0])-direction(pt(25),pt(31))
  const torso=id=>add(p.trunk[2],turn(sub(pt(id),pt(4)),lean))
  for(const id of [4,139])place(id,torso(id),lean)
  place(5,torso(5),p.headTurn)
  place(140,p.trunk[0],p.headTurn)
  for(const [name,u,v,w] of [['near',31,34,142],['far',25,28,141],['front',42,44,137],['rear',37,39,138]]){
    const [root,joint,end]=p[name]
    const upper=direction(root,joint)-direction(pt(u),pt(v))
    const lower=direction(joint,end)-direction(pt(v),pt(w))
    for(const [id,base,a] of [[u,root,upper],[v,joint,lower]]){
      place(id,base,a)
      place(id-1,add(base,turn(sub(pt(id-1),pt(id)),a)),a)
    }
    // 137/138 contain only the shin guards. Treat them like the bracers.
    // Pointing them along the toe guide peels the armour off the calf.
    place(w,end,lower)
  }
  place(143,p.shield,lean+rot(4)-rot(4,run)+rot(143,run)-rot(143))
  // Move the rigid shaft along its own axis. Do not scale it or change the
  // hand pivot to account for the different grip on the original artwork.
  place(136,offset(p.spear[0],p.pitch,-ends[0]),p.pitch-rot(136))
  return raw
}
function read(raw){
  const at=id=>pt(id,raw)
  return {right:[31,34,142].map(at),left:[25,28,141].map(at),
    legR:[42,44,137].map(at),legL:[37,39,138].map(at),
    trunk:[at(140),add(at(25),sub(at(31),at(25)).map(x=>x/2)),at(4)],
    spear:ends.map(d=>offset(at(136),rot(136,raw),d)),shield:at(143)}
}
// There is no independently articulated toe mesh on 28_02. Project the
// actual sole onto the floor during support only. Keep the surveyed sheet
// unchanged and report contact corrections separately from baking error.
function supportFit(guide){
  if(guide.air)return guide
  const p={...guide}
  for(const [name,u,v,w,mesh] of [['front',42,44,137,49],['rear',37,39,138,50]]){
    if(name==='rear'&&guide.key>=81&&guide.key<84)continue
    const [root,,ankle]=guide[name]
    const lengths=[span(u,v),span(v,w)]
    // Keep one stationary lead ankle within reach of the deepest extension.
    const target=[name==='front'?60:ankle[0],ankle[1]]
    for(let i=0;i<6;i++){
      p[name]=solve2(root,lengths,target.slice(),-1)
      const y=bottom(bake(p),slot(mesh),target,16)
      if(Math.abs(y)<=.5)break
      target[1]-=y
    }
    assert(distance(p[name][2],ankle)<11,'Excess support correction F'+p.key)
  }
  return p
}
function validate(p,raw,draw,lift){
  checkPlanes(draw,planes)
  const j=read(raw)
  const errors=[distance(j.shield,p.shield)]
  for(const [key,name] of Object.entries({right:'near',left:'far',legR:'front',legL:'rear',trunk:'trunk',spear:'spear'})){
    j[key].forEach((q,i)=>errors.push(distance(q,p[name][i])))
  }
  const drift=Math.max(...errors)
  assert(drift<.001,'Pose differs from supported pose at F'+p.key+': '+drift)
  if(!p.air){
    assert(Math.abs(bottom(raw,slot(49),j.legR[2],16))<=.5,'Lead sole F'+p.key)
    if(p.key<81||p.key>=84)assert(Math.abs(bottom(raw,slot(50),j.legL[2],16))<=.5,'Rear sole F'+p.key)
    if(p.key>=81&&p.key<84)assert(bottom(raw,slot(50),j.legL[2],16)<-5,'Rear foot planted early')
    assert(bottom(raw,slot(47),j.legL[1],16)<-2,'Knee touches down before foot')
  }else{
    for(const [mesh,chain] of [[49,j.legR],[50,j.legL]]){
      assert(lift*modelPerHeight-bottom(raw,slot(mesh),chain[2],16)>1,'Airborne foot clips floor F'+p.key)
    }
  }
  const clearance=lift*modelPerHeight-Math.max(...j.spear.map(v=>v[1]))-5
  assert(clearance>0,'Spear below stage at F'+p.key)
  return {j,drift,clearance}
}
const poses=[],track=[],rows=[],height=[],frames=[rest],orders=[idle.orders[0]]
for(const {src,now} of sheet){
  const u=(src.id-30)/(81-30)
  const h=now.air?+(4*u*(1-u)*151).toFixed(3):0
  const fitted=supportFit(now),raw=bake(fitted),{j,drift,clearance}=validate(fitted,raw,order,h)
  const soleAdjustment=Math.max(...['front','rear'].map(k=>distance(fitted[k][2],now[k][2])))
  if(src.key===src.id){
    poses.push({id:src.id,joints:j,support:{front:now.front[3],rear:now.rear[3]}})
    track.push({index:poses.length-1,ticks:0})
  }else assert(frames.at(-1).equals(raw),'Hold changed at F'+src.id)
  track.at(-1).ticks++
  rows.push({id:src.id,index:poses.length-1,drift,clearance,soleAdjustment})
  height.push(h)
  frames.push(raw)
  orders.push(order)
}
// Two calibration samples, outside the 84-frame reference interval, check
// native Idle pixel identity in both directions. They never replace a key.
frames.push(rest)
orders.push(idle.orders[0])
const motion={frames:Buffer.concat(frames).toString('base64'),orders,seconds:frames.length/rig.rate,loop:false}
player.validateMotion(motion)
const study={boardId,poses,track,rows,height,modelPerHeight,lift:11,peak:36,landing:61,closeCrop:.51,
  label:'斯巴达舞装 · 背盾原地跳'}
function verify(body){
  player.check(body,motion)
  require('node:child_process').execFileSync('python',['-B','-X','utf8',path.join(__dirname,'check_samples.py')],
    {input:JSON.stringify({...study,body}),stdio:['pipe','inherit','inherit']})
  for(const side of ['l','r']){
    for(let i=0;i<rows.length;i++){
      if(rows[i].id!==poses[rows[i].index].id)assert.equal(body[side][i+1],body[side][i],'Hold pixels changed')
    }
  }
}
if(require.main===module){
  const prefix='window.SPARTAN_JUMP='
  if(['--capture','--stage'].includes(process.argv[2])){
    // Camera, root lift and effect changes can reuse identical signed poses.
    const body=process.argv[2]==='--capture'?player.capture(motion,process.argv[3],process.argv[4]):
      JSON.parse(fs.readFileSync(file,'utf8').trim().slice(prefix.length,-1)).body
    verify(body)
    fs.writeFileSync(file,prefix+JSON.stringify({...study,body})+';\n')
  }else{
    const {body,...saved}=JSON.parse(fs.readFileSync(file,'utf8').trim().slice(prefix.length,-1))
    assert.deepEqual(saved,study)
    verify(body)
  }
  console.log('Spartan 001: 84 exposures, 40 poses, both facings. Max drift',Math.max(...rows.map(r=>r.drift)),
    'minimum tip/tail clearance',Math.min(...rows.map(r=>r.clearance)))
}
module.exports={study,motion,validate,bake,order,frames,supportFit}
