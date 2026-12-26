// Run with the isolated cinematic beam_geometry capture directory.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const dest=path.join(__dirname,'../../outputs/sunlight-arc/cinematic')
const read=folder=>JSON.parse(fs.readFileSync(path.join(folder,'manifest.json')))
const plate=read(dest),world={}
let error=0
for(const frame of read(process.argv[2]).frames){
  const i=parseInt(frame.file,10)
  if(i<80||i>153)continue
  const {vp}=frame.world
  for(const k of ['tip','target']){
    const p=[...frame.world[k],1]
    const [x,y,,w]=[0,1,2,3].map(row=>p.reduce((a,v,j)=>a+v*vp[4*j+row],0))
    const [u,v]=plate.frames[i][k]
    error=Math.max(error,Math.hypot((1+x/w)*640-u,(1-y/w)*360-v))
  }
  world[i]=frame.world
}
console.log('max projection error (px)',error)
assert.equal(Object.keys(world).length,74)
assert(error<.2)
fs.writeFileSync(path.join(dest,'beam.json'),JSON.stringify(world)+'\n')
