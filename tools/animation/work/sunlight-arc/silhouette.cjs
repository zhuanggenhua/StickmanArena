// Same lens, same pose, same stage. The difference isolates the receiving
// fighter for the brief inverse exposure during impact.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const {execFileSync}=require('node:child_process')
const [clean]=process.argv.slice(2)
const read=dir=>JSON.parse(fs.readFileSync(path.join(dir,'manifest.json')))
const a=read(clean)
const frames=a.frames.filter(f=>f.frame>=89&&f.frame<=116)
assert(a.clean&&frames.length===28)
const out=path.resolve(__dirname,'../../outputs/sunlight-arc/cinematic')
const plate=read(out)
for(const [j,f] of frames.entries()){
  const base=plate.frames[j+89]
  assert.equal(f.frame,j+89)
  for(const key of ['tip','target'])assert(f[key].every((n,k)=>Math.abs(n-base[key][k])<.1))
  assert.equal(f.zoom,base.zoom)
  assert(!f.matte&&fs.existsSync(path.join(clean,'empty-'+f.file)))
}
const input=prefix=>['-framerate','60','-start_number','89','-i',path.join(clean,prefix+'%04d.png')]
execFileSync('ffmpeg',['-v','error','-y',...input(''),...input('empty-'),'-filter_complex',
  "[0:v]format=gbrp[a];[1:v]format=gbrp[b];[a][b]blend=all_mode=difference:shortest=1,format=gray,lut=y='if(gt(val,17),255,0)',dilation,erosion,median=radius=1",
  '-frames:v','28','-start_number','89',path.join(out,'mask-%04d.png')])
for(const {file} of frames){
  const size=fs.statSync(path.join(out,'mask-'+file)).size
  assert(size>2000&&size<80000,'Check silhouette '+file)
}
