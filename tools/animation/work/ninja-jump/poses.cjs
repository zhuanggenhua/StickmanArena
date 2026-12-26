// Training, facing right. Points in the source crop beginning at x=11,
// y=measured hair landmark (frames.json column 3). Leg with thigh pouch = R.
// Coordinates taken on captures 14,16,44,74. Helpers never drive the wardrobe.
const idle=require('../../../../assets/rigs/ninja_idle.json')
const {adapt}=require('../martial-jump/adapt.cjs')
const assert=require('node:assert/strict')
const poses=[]
function pose(id,trunk,right,left,legR,legL,target,hidden){
  const source={id,trunk,right,left,legR,legL,target,hidden,facing:'front'}
  const joints=adapt(source,null,idle)
  poses.push({...source,joints})
}
const planted=[[-15,-45,-68,-10,150],[64,-42,73,-10,30]]
pose('guard',[[134,24],[131,58],[135,120]],
 [[111,67],[85,92],[77,112]],[[147,69],[161,99],[177,114]],
 [[122,124],[116,155],[86,192],[70,202]],[[146,124],[172,149],[170,191],[191,201]],
 {guard:true},['left.1'])
pose('load',[[139,26],[130,54],[119,96]],
 [[111,57],[84,73],[89,96]],[[159,63],[175,81],[184,97]],
 [[109,100],[102,128],[90,159],[74,168]],[[130,102],[155,128],[152,158],[179,169]],
 {hip:[0,-69],turn:-1,nod:9,ground:planted},['right.0','legR.0'])
pose('flight',[[140,27],[127,54],[118,109]],
 [[103,61],[79,85],[70,102]],[[159,52],[183,59],[201,69]],
 [[112,113],[115,149],[101,195],[115,209]],[[133,111],[166,126],[143,157],[160,174]],
 {hip:[0,-120],turn:2,nod:6,air:[[85,106,62],[9,127,51]]},['left.0'])
pose('sink',[[135,25],[120,43],[108,78]],
 [[100,44],[72,64],[64,80]],[[152,42],[175,47],[183,61]],
 [[102,79],[95,101],[86,127],[69,135]],[[120,78],[151,93],[154,123],[179,133]],
 {hip:[-2,-56],turn:9,nod:14,ground:planted},['legR.0','legL.0','left.1'])
const air=poses[2]
for(const p of [air,air.joints]){
  assert(p.legL[1][1]<p.legR[1][1] && p.legL[2][1]<p.legR[2][1])
  assert(p.left[2][0]>p.left[0][0] && p.right[2][0]<p.right[0][0])
}
module.exports={idle,poses}
