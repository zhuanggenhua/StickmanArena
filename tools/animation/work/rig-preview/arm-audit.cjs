// Inspect the authored mesh, not its rectangular sprite bounds. This is an
// area estimate at the capture scale, not a substitute for looking at a render.
const assert=require('node:assert/strict')
const path=require('node:path')
const {execFileSync}=require('node:child_process')
const length=([x,y],[u,v])=>Math.hypot(x-u,y-v)

function armShape([s,e,w]){
  const a=[e[0]-s[0],e[1]-s[1]],b=[w[0]-e[0],w[1]-e[1]]
  assert(length(s,e)>0&&length(e,w)>0,'Degenerate limb segment')
  return {
    reach:length(s,w)/(length(s,e)+length(e,w)),
    bend:Math.atan2(a[0]*b[1]-a[1]*b[0],a[0]*b[0]+a[1]*b[1])*180/Math.PI
  }
}
function compareArm(reference,actual,{reachTolerance,bendTolerance}){
  const src=armShape(reference),out=armShape(actual)
  const reachError=Math.abs(src.reach-out.reach)
  const bendError=Math.abs(src.bend-out.bend)
  assert(reachError<=reachTolerance,'Shoulder-wrist reach drift: '+reachError)
  assert(bendError<=bendTolerance,'Elbow bend drift: '+bendError)
  return {reachError,bendError}
}

function checkPlanes(order,planes){
  const depths=planes.map(nodes=>nodes.map(id=>order.indexOf(id)))
  assert(depths.flat().every(index=>index>=0),'Missing layer')
  for(let i=1;i<depths.length;i++){
    assert(Math.max(...depths[i-1])<Math.min(...depths[i]),'Unexpected draw order between planes '+(i-1)+' and '+i)
  }
}

// Pillow is already used by the rig tools. Only read the alpha channel of
// the bound sheets, once. No external Node modules or rendered images needed.
function readAlpha(file){
  const raw=execFileSync('python',['-B','-c',[
    'import sys,struct',
    'from PIL import Image',
    'with Image.open(sys.argv[1]) as im:',
    '    sys.stdout.buffer.write(struct.pack("<II",*im.size)+im.convert("RGBA").getchannel("A").tobytes())'
  ].join('\n'),file],{maxBuffer:32*1024*1024})
  return {width:raw.readUInt32LE(0),height:raw.readUInt32LE(4),alpha:raw.subarray(8)}
}
function mask(part,buf,texture,zoom){
  const {width,height,alpha}=texture
  const points=part.weights.map(weights=>weights.reduce(([x,y],[bone,u,v,a])=>{
    const val=i=>buf.readFloatLE(bone*24+i*4)
    return [x+zoom*a*(u*val(0)+v*val(2)+val(4)),y+zoom*a*(u*val(1)+v*val(3)+val(5))]
  },[0,0]))
  const pixels=new Set()
  for(let i=0;i<part.indices.length;i+=3){
    const ids=part.indices.slice(i,i+3)
    const [[ax,ay],[bx,by],[cx,cy]]=ids.map(j=>points[j])
    const [[u,v],[s,t],[m,n]]=ids.map(j=>part.uv[j])
    const det=(bx-ax)*(cy-ay)-(by-ay)*(cx-ax)
    if(!det)continue
    for(let y=Math.floor(Math.min(ay,by,cy));y<Math.max(ay,by,cy);y++)
    for(let x=Math.floor(Math.min(ax,bx,cx));x<Math.max(ax,bx,cx);x++){
      const dx=x+.5-ax,dy=y+.5-ay
      const f=(dx*(cy-ay)-dy*(cx-ax))/det,g=(dy*(bx-ax)-dx*(by-ay))/det
      if(f<0||g<0||g+f>1)continue
      const tx=Math.floor(width*(u*(1-f-g)+s*f+m*g))
      const ty=Math.floor(height*(v*(1-f-g)+t*f+n*g))
      if(alpha[ty*width+tx]>=128)pixels.add(y*65536+x)
    }
  }
  return pixels
}
function maskReader(rig,dir,zoom){
  const sheets=new Map()
  return (raw,slot)=>{
    const part=rig.parts[slot],id=part.sheet
    if(!sheets.has(id))sheets.set(id,readAlpha(path.join(dir,'sheet_'+id+'.png')))
    return mask(part,raw,sheets.get(id),zoom)
  }
}
// Observed visible boundary near a contact. Excluding the other end of a
// folded limb prevents a low knee from passing for a planted toe.
function soleReader(rig,dir,zoom=2){
  const pixels=maskReader(rig,dir,zoom)
  return (raw,slot,[ax,ay],radius)=>{
    let bottom=-Infinity
    for(const pixel of pixels(raw,slot)){
      const y=Math.round(pixel/65536),x=pixel-y*65536
      if(Math.hypot((x+.5)/zoom-ax,(y+.5)/zoom-ay)<=radius)bottom=Math.max(bottom,(y+1)/zoom)
    }
    assert(Number.isFinite(bottom),'Missing visible extremity')
    return bottom
  }
}
function coverageReader(rig,dir,zoom){
  const read=maskReader(rig,dir,zoom)
  return function coverage(raw,order,base,blockers,grip){
    const pixels=slot=>read(raw,slot)
    const start=order.indexOf(base)
    assert(start>=0&&blockers.every(id=>order.includes(id)),'Missing mesh')
    const visible=pixels(base)
    // Optional circular contact patch in model coordinates. Exclude only the
    // local grip, never the entire part that contains the hand or bracer.
    if(grip){
      const {point:[gx,gy],radius}=grip
      assert(radius>0&&Number.isFinite(gx)&&Number.isFinite(gy),'Invalid contact patch')
      for(const pixel of visible){
        const y=Math.round(pixel/65536),x=pixel-y*65536
        if(Math.hypot((x+.5)/zoom-gx,(y+.5)/zoom-gy)<=radius)visible.delete(pixel)
      }
    }
    const count=visible.size
    assert(count,'Empty base mesh')
    for(const id of blockers){
      if(order.indexOf(id)<=start)continue
      for(const pixel of pixels(id))visible.delete(pixel)
    }
    return 1-visible.size/count
  }
}
module.exports={armShape,compareArm,checkPlanes,coverageReader,soleReader}
