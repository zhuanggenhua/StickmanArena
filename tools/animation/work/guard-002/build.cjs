// Authored guard tracks. Reuse equipped 05_03 and 28_02 neutral transforms.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const {adapt,plus,ray,distance}=require('../martial-jump/adapt.cjs')
const bake=require('../martial-jump/motion.cjs')
const {pose28,pt,rot}=require('../rig-preview/spartan-28.cjs')
const {angles}=require('../rig-preview/motion-fit.cjs')
const assets=path.resolve(__dirname,'../../../../assets/rigs')
const ninja=require(assets+'/ninja_idle.json')
const spartan=require(assets+'/spartan_idle.json')
const events={guard:12,contact:30,recoil:34,stable:42,release:48}
const mix=(a,b,t)=>a+(b-a)*t
const ease=x=>{x=Math.min(1,Math.max(0,x));return x*x*(3-2*x)}
const ticks=Array.from({length:61},(_,i)=>i)
const raised=i=>ease(i/12)*ease((60-i)/12)
const load=i=>ease((i-30)/4)*ease((42-i)/8)
const idle={id:'ready',facing:'front',target:{guard:true},
  right:[[0,0],[0,1],[0,2]],left:[[1,0],[1,1],[1,2]]}
const rest=adapt(idle,null,ninja)
const arm=(chain,a,b,k)=>{
  const [p,q,r]=chain,[u,v]=angles(chain)
  const elbow=plus(p,ray(mix(u,a,k),distance(p,q)))
  return [p,elbow,plus(elbow,ray(mix(v,b,k),distance(q,r)))]
}
function hands(low){
  // The near fist comes inside the silhouette. The leading forearm takes
  // the blow. Keep the rear hand up when intercepting a lower strike.
  const keys=ticks.map(i=>{
    const k=raised(i),r=load(i)
    return {id:'guard'+i,facing:'front',
      left:arm(rest.left,low?42:18+r*6,low?13-r*7:-89-r*8,k),
      right:arm(rest.right,39+r*4,-81-r*4,k),
      target:{turn:k*4-r*7,nod:k*9+r*5,guard:k===0,
        hip:[-2*k-4*r,-84+6*k+4*r],
        ground:[[-14,-54,...rest.legR[2],150],[61,-56,...rest.legL[2],30]]}}
  })
  const poses=keys.map(key=>adapt(key,null,ninja))
  const motion=bake(keys,ticks.map(index=>({index,ticks:1})),ninja)
  for(const i of ticks)if(i>=4&&i<=56){
    const order=motion.orders[i]
    order.splice(order.indexOf(6),1)
    order.splice(order.indexOf(11),0,6)
  }
  return {poses,clip:{...motion,guard_segments:poses.map(p=>[...p.left[1],...p.left[2],5.28])}}
}
const right=angles([31,34,142].map(i=>pt(i)))
const left=angles([25,28,141].map(i=>pt(i)))
function shield(low){
  const samples=ticks.map(i=>{
    const k=raised(i),r=load(i)
    // The tip stays low and outside the forward foot. The left palm and
    // shield centre are the same socket, including on impact and recovery.
    return pose28({values:[-64+7*k+5*r,k*9-9*r,
      mix(right[0],154,k)+r*9,mix(right[1],68,k)+r*13,...left,...pt(138),...pt(137),0,0],
      shieldTarget:[65+9*k-18*r,-122-(low?-9:20)*k+5*r],
      slope:mix(rot(136),21,k)-r*6,rest:k===0,lift:0,backShield:false})
  })
  const poses=samples.map(p=>p.joints)
  const clip={orders:samples.map(p=>p.order),loop:false,seconds:61/60,
    frames:Buffer.concat(samples.map(p=>p.raw)).toString('base64'),
    shield_inner:ticks.map(()=>false),shield_part:spartan.shield_part,
    // The opaque ellipse of sheet_9, in the original 160-unit shield quad.
    guard_segments:poses.map(p=>[...p.shield,39,48,rot(143)*Math.PI/180,0])}
  return {clip,poses}
}
function build(outfit,low){
  const {clip,poses}=(outfit==='ninja'?hands:shield)(low)
  const base=outfit==='ninja'?ninja:spartan
  const data=Buffer.from(clip.frames,'base64'), stride=data.length/61
  const frame=i=>data.subarray(i*stride,(i+1)*stride)
  const original=Buffer.from(base.frames,'base64').subarray(0,stride)
  for(const i of [0,60]){
    assert.deepEqual(clip.orders[i],base.orders[0])
    for(let b=0;b<stride;b+=4)assert(Math.abs(frame(i).readFloatLE(b)-original.readFloatLE(b))<.001,'idle mismatch '+outfit+' '+b)
  }
  for(const i of [30,42,48])assert(frame(i).equals(frame(12)))
  assert(!frame(34).equals(frame(30)))
  for(const p of poses){
    for(const leg of ['legL','legR'])assert(distance(p[leg][2],poses[0][leg][2])<.001)
    if(outfit==='spartan')assert(distance(p.left[2],p.shield)<.001)
  }
  return {poses,clip:{...clip,...events,outfit,rig:outfit==='ninja'?'05_03_PF':'28_02_PF',fps:60}}
}
if(require.main===module)for(const outfit of ['ninja','spartan']){
  const {clip,poses}=build(outfit,false),low=build(outfit,true)
  const file=path.join(assets,outfit+'_block.json'),data=JSON.stringify({...clip,low_guard:low.clip})+'\n'
  if(process.argv.includes('--check'))assert(fs.readFileSync(file,'utf8').trim()===data.trim(),file)
  else fs.writeFileSync(file,data)
  console.log(outfit,clip.orders.length,clip.guard_segments[30],low.clip.guard_segments[30])
}
module.exports={build}

