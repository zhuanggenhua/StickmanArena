const assert=require('node:assert/strict')
const fs=require('node:fs'),path=require('node:path')
const {idle,poses}=require('./poses.cjs')
const source=require('./reference/frames.json')
const preview=require('../rig-preview/preview.cjs').equipped('ninja')
const file=path.join(__dirname,'study.js')
const rows=[],track=[]
for(const [i,[id,ms]] of source.entries()){
  assert(!i||ms>source[i-1][1])
  assert(fs.existsSync(path.join(__dirname,'reference',id+'.webp')))
}
// 60 Hz player. Preserve the actual presentation timestamps and mark holds.
// No invented source cels between asynchronous captures.
for(let tick=0;tick<90;tick++){
  const t=source[0][1]+1000*tick/60
  const [id,ms,hair]=source.reduce((a,b)=>Math.abs(b[1]-t)<Math.abs(a[1]-t)?b:a)
  const index=id<16?0:id<18?1:id<71?2:id<73?1:id<76?3:id<78?1:0
  rows.push({id,ms,hair,index})
  if(track.at(-1)?.index===index)track.at(-1).ticks++
  else track.push({index,ticks:1})
}
const lift=rows.findIndex(r=>r.index===2),landing=rows.findIndex((r,i)=>i>lift&&r.index!==2)
const peak=rows.findIndex(r=>r.id===45)
// Only the world-space lift interpolates between measured airborne samples.
// A late capture must not turn into a double-speed camera jump. The reference
// panel still displays the original frame with its own timestamp.
const height=rows.map(({index,hair},i)=>{
  if(index!==2)return 0
  const ms=source[0][1]+1000*i/60
  const after=source.findIndex(row=>row[1]>=ms)
  const [,t0,h0]=source[after-1], [,t1,h1]=source[after]
  const y=i===peak||i===lift||i===landing-1?hair:h0+(h1-h0)*(ms-t0)/(t1-t0)
  // 1.26 model px per capture px, then convert to the stage's 1.90 scale.
  return (rows[lift].hair-y)*1.26/1.9
})
assert(lift<peak&&peak<landing&&height[peak]===Math.max(...height))
const motion=require('../martial-jump/motion.cjs')(poses,track,idle)
const study={label:'忍者舞装 · 001 原地跳',poses,rows,track,height,lift,landing,peak,closeCrop:.36}
const prefix='window.STUDY='
function run(){
  if(process.argv[2]==='--capture'){
    study.body=preview.capture(motion,process.argv[3],process.argv[4])
    fs.writeFileSync(file,prefix+JSON.stringify(study)+';\n')
  }else{
    const {body,...saved}=JSON.parse(fs.readFileSync(file,'utf8').trim().slice(prefix.length,-1))
    assert.deepEqual(saved,study)
    preview.check(body,motion)
  }
  console.log({track,lift,peak,landing})
}
if(require.main===module)run()
module.exports={study,motion}
