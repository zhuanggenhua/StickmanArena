const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const observations=require('./observations.cjs')
const {project,gripFraction,length}=require('./project.cjs')
const {measure}=require('../../rig-preview/contact-study.cjs')
const {pt,span}=require('../../rig-preview/spartan-28.cjs')
const {checkPlanes,armShape}=require('../../rig-preview/arm-audit.cjs')
const file=path.join(__dirname,'sheet.js')
const historical=JSON.parse(fs.readFileSync(path.join(__dirname,'../study.js'),'utf8').trim().slice('window.STUDY='.length,-1))
const prevId='b7fc4f6ec575768d544a4a4754061ce73d747e95f9cb3a63725464a07277d831'
assert.equal(historical.body.binding.motion,prevId,'Comparison must use the frozen rejected take')
function previous(i){
  const row=historical.rows[i]
  assert.equal(row.id,i+20)
  const p=historical.poses[row.index].joints
  // The old diagram stored pivot 5. Reconstruct landmark 140 for both sheets.
  const theta=([x,y],[u,v])=>Math.atan2(y-v,x-u)
  const angle=.31*(theta(p.right[0],p.left[0])-theta(pt(31),pt(25)))
  const [x,y]=pt(140).map((v,j)=>v-pt(5)[j])
  const centre=[p.trunk[0][0]+x*Math.cos(angle)-y*Math.sin(angle),p.trunk[0][1]+x*Math.sin(angle)+y*Math.cos(angle)]
  return {trunk:[centre,...p.trunk.slice(1)],headTurn:angle*180/Math.PI,near:p.right,far:p.left,front:p.legR,rear:p.legL,
    air:p.air,shieldOnBack:!p.guard,shield:p.shield,spear:p.spear,
    layers:p.guard?['upper','body','far','head','shield','shaft','forearm','fist']:['shield','far','body','head','shaft','near','fist']}
}
const dist=([x,y],[u,v])=>Math.hypot(x-u,y-v)
function check(src,p){
 const m=measure(src,p),f=src.id
 const high=f>=59&&f<=80,raising=high||src.key===57
 assert.equal(p.air,f>=31&&f<81,'Unexpected support phase')
 assert.equal(p.trunk[2][0],0,'Horizontal hip drift')
 assert(p.shieldOnBack,'Unexpected shield swap')
 assert(m.sourceMiss<=3&&m.sourceRatio>0&&m.sourceRatio<1,'Check source fist against shaft')
 assert(m.miss<.001&&Math.abs(m.ratio-gripFraction)<.001,'Wrong grip')
 assert(Math.abs(dist(...p.spear)-length)<.001,'Weapon resized')
 assert(m.hidden===0,'Shaft behind limb beyond grip')
 assert(p.layers.indexOf('shaft')<p.layers.indexOf('fist'),'Fist behind pole')
 const planes=['shield','far','body','head','near','shaft','fist']
 assert.equal(p.layers.length,planes.length)
 checkPlanes(p.layers,planes.map(k=>[k]))
 assert(m.freeGap>10,'False second grip')
 assert(m.pitchError<3.1,'Shaft angle mismatch')
 if(!p.air)assert(Math.min(m.tipGap,m.buttGap)>0,'Weapon below foot plane')
 if(high){
   assert(m.crownGap>2.5,'Shaft crosses solid helmet in overhead hold')
   assert(p.trunk[0][0]-p.near[2][0]>45,'Raise wrist outside helmet silhouette')
 }
 // Allow the measured adaptation only during the transition past the large
 // helmet. Do not grant the same range of rotation to the landing.
 assert(m.headingError[0]<(raising?30:10)&&m.headingError[1]<10,'Upper or lower arm rotated away from source')
 assert(!m.reversesElbow&&m.bendError<(raising?36:12)&&m.reachError<(raising ? .12 : .055),'Elbow or reach mismatch')
 for(const [name,ids] of Object.entries({near:[31,34,142],far:[25,28,141],front:[42,44,137],rear:[37,39,138]})){
   const chain=p[name]
   for(let j=0;j<2;j++)assert(Math.abs(dist(chain[j],chain[j+1])-span(ids[j],ids[j+1]))<.001,'Bone length changed')
 }
 for(const leg of [p.front,p.rear]){
   assert(armShape(leg).bend>0,'Knee bends backwards')
   if(p.air)continue
   const raised=leg===p.rear&&f>=81&&f<84
   assert(leg[1][1]<-10,'Knee touches floor')
   assert(raised?leg[3][1]<-5:Math.abs(leg[3][1]+5)<.001,'Foot contact lost')
 }
 return m
}
const sheet=observations.map((src,i)=>{
 assert(fs.existsSync(path.join(__dirname,'../reference/'+src.id+'.webp')))
 const now=project(src),old=previous(i)
 try{return {src,old,now,metrics:check(src,now),prior:measure(src,old)}}
 catch(error){throw Error('F'+src.id+' '+error.message,{cause:error})}
})
if(require.main===module){
 const payload='window.POSE_BOARD='+JSON.stringify(sheet,(_,v)=>typeof v==='number'?+v.toFixed(5):v)+';\n'
 if(process.argv.includes('--check'))assert(fs.readFileSync(file,'utf8').replaceAll('\r\n','\n')===payload,'Stale pose sheet')
 else fs.writeFileSync(file,payload)
 console.log('84 source frames / '+sheet.filter(x=>x.src.key===x.src.id).length+' observed poses. No animation output.')
}
module.exports={sheet,check}
