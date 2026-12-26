// Decode the original, project-supplied AIR and SFF, not the neighboring reskin trial.
// File provenance: 2e3f343:tools/animation/vfx-web/outputs/remaining/ki-reskin-video-v2/controlled/source/
// Same axes, RLE8 and palette rules as the project's controlled/render_reference.py.
const {execFileSync}=require('node:child_process')
const {readFileSync,existsSync}=require('node:fs')
const {join}=require('node:path')
const {createHash}=require('node:crypto')
const {crc32,deflateSync}=require('node:zlib')
const assert=require('node:assert/strict')
function source(ext,objectId,sha256) {
  const path=join(__dirname,'../../vfx-web/outputs/remaining/ki-reskin-video-v2/controlled/source/goku.'+ext)
  let raw=existsSync(path)?readFileSync(path):execFileSync('git',['cat-file','blob',objectId],{cwd:__dirname,maxBuffer:15e6})
  if(ext==='air') raw=Buffer.from(raw.toString('latin1').replace(/\r?\n/g,'\r\n'),'latin1')
  assert.equal(createHash('sha256').update(raw).digest('hex'),sha256,'Source changed, recheck cel registrations')
  return raw
}
const b=source('sff','15cfd626e30b59f25b3c629db2fd0a6b41e565f6','77551e2476e28537feab06ee4a7c54f8172ec46ab7eab703757b140d3e92714e')
const air=source('air','158812a6aab6ee17206b6cf8e524fa377d9a3520','43509d9c198bf4bd3c4bcab35db98c25a5ab10381fe37a3c82830c67613838b2').toString('latin1')
const [so,count,po,,lo,,to]=Array.from({length:7},(_,i)=>b.readUInt32LE(36+i*4)), entries={}
for(let i=0;i<count;i++){
  const at=so+28*i
  entries[b.readInt16LE(at)+','+b.readInt16LE(at+2)]=at
}
function u32(n){const out=Buffer.alloc(4); out.writeUInt32BE(n); return out}
function chunk(name,bytes=Buffer.alloc(0)){
  const data=Buffer.concat([Buffer.from(name),bytes])
  return Buffer.concat([u32(bytes.length),data,u32(crc32(data))])
}
function cel(id){
  const entry=entries[id], x=b.readInt16LE(entry+8), y=b.readInt16LE(entry+10)
  // Linked SFF sprites share compressed pixels but retain their own pivot.
  let j=entry
  while(b.readUInt32LE(j+20)===0){
    const link=so+28*b.readUInt16LE(j+12)
    assert(link<j,'Invalid SFF link: '+id)
    j=link
  }
  const w=b.readUInt16LE(j+4), h=b.readUInt16LE(j+6)
  const pal=lo+b.readUInt32LE(po+16*b.readUInt16LE(j+24)+8)
  const start=(b.readUInt16LE(j+26)&1?to:lo)+b.readUInt32LE(j+16), end=start+b.readUInt32LE(j+20)
  assert.equal(b[j+14],2); assert.equal(b[j+15],8)
  const bytes=Buffer.alloc(h*(4*w+1))
  let k=0
  for(let i=start+4;i<end;){
    let v=b[i++],n=1
    if((v&192)===64){n=v&63;v=b[i++]}
    while(n--){
      if(k%(4*w+1)===0) k++
      b.copy(bytes,k,pal+4*v,pal+4*v+3)
      bytes[k+3]=v?255:0
      k+=4
    }
  }
  assert.equal(k,bytes.length)
  const header=Buffer.concat([u32(w),u32(h),Buffer.from([8,6,0,0,0])])
  const png=Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',header),chunk('IDAT',deflateSync(bytes)),chunk('IEND')])
  return {id,w,h,x,y,src:'data:image/png;base64,'+png.toString('base64')}
}
function action(n){
  const segment=air.split('[Begin Action '+n+']')[1].split('[Begin Action ')[0]
  const rows=[];let loop
  for(const line of segment.split(/\r?\n/)){
    if(/^Loopstart/i.test(line)) loop=rows.length
    const m=line.match(/^\s*(\d+),(\d+),\s*0,0,\s*(-?\d+)\s*$/)
    if(m)rows.push({id:m[1]+','+m[2],ticks:Number(m[3]),action:n})
  }
  return {rows,loop}
}
// Normal jump only. Team Z2 GokuZ2/chars60 states/constants.cns, override.cns
// states 40, 50, 52. AIR -1 holds to the state transition. AIR 44 loops from
// 41,8. The controller estimate deliberately excludes input cancels and hitstop.
const altitude=n=>10*n-.51*n*(n-1)/2
function sequence(){
  let change=0,contact=1
  while(-10+.51*change<=-2) change++
  while(altitude(contact)>0) contact++
  const still={...action(0).rows[0],info:'待机对照 · 单格'}
  const track=[still,...action(40).rows]
  for(const [a,budget] of [[41,change],[44,contact-1-change]]){
    const {rows,loop}=action(a)
    let i=0, left=budget
    while(left>0){
      if(i===rows.length)i=loop
      const row=rows[i++]
      const ticks=row.ticks===-1?left:Math.min(row.ticks,left)
      assert(ticks>0)
      track.push({...row,ticks,info:row.ticks===-1?'保持到速度换段':ticks<row.ticks?'触地截断循环':a===44&&i>loop?'下落循环':'空中 · 定轴'})
      left-=ticks
    }
  }
  track.push(...action(47).rows,still)
  return track
}
module.exports={sequence,cel,action,altitude}
