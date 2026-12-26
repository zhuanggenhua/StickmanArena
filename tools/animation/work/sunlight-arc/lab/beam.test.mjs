import {test} from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {buildBeam,groundSegment,supply,blastEnd} from './beam.js'
import {travel} from './flight.js'
const data=file=>JSON.parse(readFileSync(new URL('../../../outputs/sunlight-arc/cinematic/'+file,import.meta.url)))
const world=data('beam.json'),plate=data('manifest.json'),contact=plate.contact*60
const beam=i=>buildBeam(world[i],travel(i,contact),1,i-contact,i<89)
const dot=(a,b)=>a.reduce((sum,x,k)=>sum+x*b[k],0)
test('camera projects onto both independently recorded battle sockets',()=>{
  for(let i=80;i<=153;i++)for(const k of ['tip','target']){
    const w=world[i],c=[0,1,2,3].map(j=>dot([...w[k],1],w.vp.filter((_,p)=>p%4===j)))
    const [x,y]=plate.frames[i][k]
    assert(Math.hypot((1+c[0]/c[3])*640-x,(1-c[1]/c[3])*360-y)<.2)
  }
})
test('release and travel are independent of the blade',()=>{
  const a=beam(88)
  const altered=buildBeam({...world[88],tip:[-3,2,1]},travel(88,contact),1,88-contact,true)
  assert(a.power>0&&a.start<a.end)
  assert.deepEqual(a.position,altered.position)
  assert.equal(travel(89,contact),0)
  assert(travel(90,contact)<.2&&travel(91,contact)>.5)
  assert(beam(86).end<a.end&&a.end<world[88].target[0])
  assert(beam(91).end<world[91].target[0]&&beam(92).end>world[92].target[0])
  assert(beam(104).end>world[104].target[0]+2)
})

test('ground tracks the projected front and the reverse shot keeps a continuous feed',()=>{
  for(const i of [82,86,88,91,92,99,104]){
    const shape=beam(i), w=world[i]
    const [rear,,lead,y]=groundSegment(w,shape)
    const project=j=>dot([shape.end,0,0,1],w.vp.filter((_,k)=>k%4===j))
    assert(Math.abs(lead-640*(1+project(0)/project(3)))<.01)
    assert(Math.abs(y-360*(1-project(1)/project(3)))<.01)
    if(i>=91)assert(rear<0,'beam disconnected at F'+i)
  }
})

test('the sustained core fades in place throughout the camera pullback',()=>{
  const a=beam(104)
  for(let i=105;i<=153;i++){
    const b=beam(i)
    assert.equal(b.height,a.height,'vertical drift at F'+i)
    assert.equal(b.start,a.start,'release point drift at F'+i)
    // Compare the projected centre to the same world anchor in each shot.
    const v=world[i].vp
    const y=(x,h)=>360*(1-(x*v[1]+h*v[5]+v[13])/(x*v[3]+h*v[7]+v[15]))
    const heights=b.position.filter((_,k)=>k%3===1)
    const mid=(Math.min(...heights)+Math.max(...heights))/2
    assert(Math.abs(y(0,mid)-y(0,a.height))<.1,'bounds diverged from axis at F'+i)
  }
})

test('column narrows through detonation and dies with its last light',()=>{
  assert.equal(blastEnd,62)
  assert(beam(121).power<beam(104).power)
  assert(beam(145).power<beam(130).power)
  for(let i=110;i<=153;i++){
    const a=beam(i)
    assert(a.start<world[i].target[0]&&a.end>world[i].target[0]+2)
    assert(supply(i-contact)>0&&supply(i-contact)<=supply(i-1-contact))
  }
  assert.equal(supply(154-contact),0)
})
