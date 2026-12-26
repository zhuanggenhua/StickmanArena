// 002 挡. The guide and the baked clip share one rigid 05_03 joint solution.
const assert=require('node:assert/strict')
const {readFileSync,writeFileSync}=require('node:fs')
const {join}=require('node:path')
const {execFileSync}=require('node:child_process')
const {guard,diagram,allTraces}=require('./trace.cjs')
const {adapt,plus,sub,ray,distance,rotate}=require('../martial-jump/adapt.cjs')
const {soleReader}=require('../rig-preview/arm-audit.cjs')
const bake=require('../martial-jump/motion.cjs')
const {validateMotion}=require('../rig-preview/preview.cjs')
const rig=require('../../../../assets/rigs/martial/rig.json')
const idle=require('../../../../assets/rigs/martial_idle.json')

const events={guard:12,contact:30,recoil:34,stable:42,release:48}
const last=60
const angle=(a,b)=>Math.atan2(b[1]-a[1],b[0]-a[0])*180/Math.PI
const mix=(a,b,k)=>a+(b-a)*k
function smooth(x){
  const t=Math.max(0,Math.min(1,x))
  return t*t*(3-2*t)
}
const rest=adapt({...guard,id:'neutral',facing:'front',target:{guard:true}})

function key(tick,low){
  const raised=smooth(tick/events.guard)*smooth((last-tick)/(last-events.release))
  const load=smooth((tick-events.contact)/(events.recoil-events.contact))*
             smooth((events.stable-tick)/(events.stable-events.recoil))
  const hip=plus(rest.trunk[2],[-2.5*raised-3*load,2*raised+4*load])
  const target={turn:-4*raised-5*load,nod:7*raised+8*load,hip,
    ground:[[-53,-54,...rest.legR[2],150],[46,-53,...rest.legL[2],30]]}
  if(!raised)target.guard=true
  // Project measured directions onto the game's long torso and high, round
  // head. Raise the elbow enough to put the fist at the temple. The rear
  // elbow is hidden. Open it outwards and bring the fist in to the belt.
  const [s,e,w]=guard.left
  const angles={
    left:low?[21-3*load,70+6*load]:[angle(s,e)-29-load*4,angle(e,w)+17-load*4],
    right:[129-3*load,34-2*load]
  }
  function guides(side){
    const [a,b,c]=rest[side]
    const elbow=plus(a,ray(mix(angle(a,b),angles[side][0],raised),distance(a,b)))
    return [a,elbow,plus(elbow,ray(mix(angle(b,c),angles[side][1],raised),distance(b,c)))]
  }
  return {id:'guard-'+tick,facing:'front',right:guides('right'),left:guides('left'),
    hidden:guard.hidden,target}
}

function solve(low=false){
  const keys=Array.from({length:last+1},(_,i)=>key(i,low))
  const joints=keys.map(k=>({...adapt(k),turn:k.target.turn,hidden:[],facing:'front'}))
  const motion=bake(keys,keys.map((_,index)=>({index,ticks:1})))
  // Only the forearm passes in front of the temple. Change depth while the
  // wrist is still clear of the head, not at the instant they intersect.
  for(let i=2;!low&&i<=last-2;i++){
    const order=motion.orders[i]
    const slot=rig.parts.findIndex(p=>p.node===45)
    assert.equal(slot,6)
    order.splice(order.indexOf(slot),1)
    order.push(slot)
  }
  validateMotion(motion)
  return {joints,motion}
}

// Measure the opaque middle of the equipped forearm on both sides of the
// elbow–palm axis. No new hit shape or per-outfit prop is drawn on the actor.
function forearmRadius(){
  const edge=soleReader(rig,join(__dirname,'../../../../assets/rigs/martial'),16)
  const [,elbow,hand]=rest.left,axis=angle(elbow,hand),mid=distance(elbow,hand)/2
  const slot=rig.parts.findIndex(p=>p.node===45),offset=19*24
  assert(rig.parts[slot].weights.flat().every(w=>w[0]===19))
  const side=flip=>{
    const raw=Buffer.from(idle.frames,'base64').subarray(0,rig.bones*24)
    for(const k of [0,8]){
      const j=offset+k
      const [a,b]=rotate([raw.readFloatLE(j),raw.readFloatLE(j+4)],flip-axis)
      raw.writeFloatLE(a,j)
      raw.writeFloatLE(b,j+4)
    }
    raw.writeFloatLE(0,offset+16)
    raw.writeFloatLE(0,offset+20)
    return edge(raw,slot,[flip?-mid:mid,0],6)
  }
  return (side(0)+side(180))/2
}

function prepare({joints,motion},radius){
  const script=join(__dirname,'../rig-preview/sample.py')
  const clip=JSON.parse(execFileSync('python',['-B','-X','utf8',script,'--prepare','martial'],
    {input:JSON.stringify(motion),maxBuffer:8*1024*1024,encoding:'utf8'}))
  assert.deepEqual(clip.cloth_weights,idle.cloth_weights)
  delete clip.cloth_weights
  clip.folded_frames=clip.folded_gi
  delete clip.folded_gi
  const guard_segments=joints.map(p=>[...p.left[1],...p.left[2],radius])
  return {...clip,outfit:'martial',rig:rig.rig,fps:60,...events,guard_segments}
}

function study({joints},low=solve(true)){
  const sourceTraces=allTraces()
  const hit=sourceTraces.j8Mqkb
  const anchors=[[0,0],[12,357],[30,890],[34,1015],[42,1265],[48,1515],[60,1857]]
  const frames=joints.map((p,tick)=>{
    const i=anchors.findIndex(([key])=>key>=tick)
    const [a,ta]=anchors[Math.max(i-1,0)],[b,tb]=anchors[i]
    const ms=tick===b?tb:mix(ta,tb,(tick-a)/(b-a))
    const file=Object.keys(hit).reduce((l,r)=>Math.abs(hit[l].timeMs-ms)<=Math.abs(hit[r].timeMs-ms)?l:r)
    const row=hit[file]
    const phase=tick===0||tick===last?'待机':tick<12?'抬臂':tick<30?'站防':tick===30?'接触':
      tick<35?'受力':tick<42?'回稳':tick<=48?'保持':'收势'
    const designed=(tick>0&&tick<12)||(tick>30&&tick<42)||(tick>48&&tick<60)
    const note=row.note+(designed?' 骨架过渡为设计补间。':'')
    return {...row,tick,phase,source:{clip:'j8Mqkb',file,timeMs:row.timeMs},
      joints:p,rigSvg:diagram(p,true),note,designed}
  })
  const lowFrames=frames.map((f,tick)=>{
    const p=low.joints[tick]
    return {...f,phase:f.phase==='抬臂'?'下格':f.phase,joints:p,rigSvg:diagram(p,true),
      note:'低位格挡是游戏适配，原片只展示护额。',designed:tick>0&&tick<60}
  })
  return {fps:60,frames,lowFrames,sourceTraces}
}

function build(check){
  const solved=solve(),low=solve(true),radius=forearmRadius()
  const data=study(solved,low)
  const clip={...prepare(solved,radius),low_guard:prepare(low,radius)}
  for(const [name,value] of [['../../../../assets/rigs/martial_guard.json',clip],['pose-study.json',data]]){
    const path=join(__dirname,name)
    const encoded=JSON.stringify(value)+'\n'
    if(check)assert(readFileSync(path,'utf8').replaceAll('\r\n','\n')===encoded,'Stale '+name)
    else writeFileSync(path,encoded)
  }
  console.log('002 martial guard · '+clip.orders.length+' frames · '+(check?'verified':'built'))
}
if(require.main===module)build(process.argv.includes('--check'))
module.exports={solve,study,forearmRadius}
