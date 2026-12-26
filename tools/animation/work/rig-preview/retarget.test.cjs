const {test}=require('node:test')
const assert=require('node:assert/strict')
const {mapChain,corrections}=require('./retarget.cjs')

const left=[[30,10],[15,10],[15,18]]
const root=[1,-6],lengths=[10,7]
function same(actual,expected){
  assert.equal(actual.length,expected.length)
  actual.forEach(([x,y],i)=>assert(Math.hypot(x-expected[i][0],y-expected[i][1])<1e-8))
}
test('an unadjusted drawing drives an attached chain at native lengths in either facing',()=>{
  const mirrored=mapChain(left,root,lengths,{mirrorX:true})
  same(mirrored,[root,[11,-6],[11,1]])
  same(mapChain(left,root,lengths,{mirrorX:false}),[root,[-9,-6],[-9,1]])
  const shifted=left.map(([x,y])=>[x*3+28,y*3-10])
  same(mapChain(shifted,root,lengths,{mirrorX:true}),mirrored)
  assert.deepEqual(corrections(left,mirrored,{mirrorX:true}),[])
})
test('approved pose migration stores local differences, preserving the other observed directions',()=>{
  const src=[...left,[18,22]],out=[root,[1,4],[1,11],[-2,15]]
  const delta=corrections(src,out,{mirrorX:true})
  assert.deepEqual(delta,[90])
  same(mapChain(src,root,[10,7,5],{mirrorX:true,delta}),out)
  const tilted=[[0,0],[-10,1]]
  assert.deepEqual(corrections(tilted,[[0,0],[-10,-1]],{mirrorX:false,step:1}),[12])
})
test('unresolved facing, missing geometry and mismatched lengths fail before baking',()=>{
  assert.throws(()=>mapChain(left,root,lengths,{}),/facing/)
  assert.throws(()=>mapChain([[0,0],[0,0]],root,[10],{mirrorX:true}),/estimate/)
  assert.throws(()=>mapChain(left,root,[10],{mirrorX:true}),/native length/)
  assert.throws(()=>mapChain(left,root,lengths,{mirrorX:true,delta:[NaN]}),/corrections/)
})
