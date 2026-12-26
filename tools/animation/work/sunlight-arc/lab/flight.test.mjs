import {mapSamples,animationReference} from './reference.js'
import {buildBeam} from './beam.js'
import {makeClock} from './pacing.js'
import {test} from 'node:test'
import assert from 'node:assert/strict'
import {readFileSync,existsSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
import {fileURLToPath} from 'node:url'
import {join} from 'node:path'
import {travel,releaseFrame} from './flight.js'

const folder=new URL('../../../outputs/sunlight-arc/',import.meta.url)
const data=file=>JSON.parse(readFileSync(new URL(file,folder)))
const plate=data('cinematic/manifest.json')
test('production reference selection respects both sides of the cut and eruption',()=>{
  const source=data('studies/sources.json').find(r=>r.id==='glowArcade')
  const refs=mapSamples(source,217)
  const landmarks=[[86,9.7],[88,9.84],[89,9.94],[90,10.55],[91,10.62],[92,10.78],[109,11.78],[110,12.39]]
  for(const [i,t] of landmarks)assert.equal(refs[i].t,t,'reference F'+i)
  if(process.env.ARC_RENDER_DIR){
    const log=join(process.env.ARC_RENDER_DIR,'..','times.json')
    if(existsSync(log))for(const [tick,i,stamp,url] of JSON.parse(readFileSync(log))){
      assert.equal(Number(new URL(url).searchParams.get('t')),refs[i].t,'rendered pair tick '+tick)
      if(tick===makeClock(true,contact).marks[110])assert.equal(i,110)
    }
  }
})
test('animation frames cover the flash, burst, crest and clearing without moving combat cues',()=>{
  const film=animationReference(data('times.json'))
  const refs=mapSamples(film,plate.frames.length)
  for(const [i,t] of [[42,41.25],[43,64],[78,88.5],[92,90.5],[109,91.5],[110,92],[130,98],[145,100]]){
    assert.equal(refs[i].t,t)
    assert(existsSync(new URL(refs[i].file,folder)))
  }
  assert(refs[216].hold.includes('定格'))
  if(!process.env.ARC_RENDER_DIR)return
  const report=join(process.env.ARC_RENDER_DIR,'..','anime-times.json')
  if(!existsSync(report))return
  const timeline=JSON.parse(readFileSync(report))
  const game=JSON.parse(readFileSync(join(process.env.ARC_RENDER_DIR,'..','times.json')))
  assert.equal(timeline.length,game.length)
  timeline.forEach(([tick,i,stamp,url],k)=>{
    assert.deepEqual([tick,i],game[k].slice(0,2))
    assert(url.startsWith(film.url))
    assert.equal(Number(new URL(url).searchParams.get('t')),refs[i].t)
  })
})
test('alternate angles stay on their own cut and link to captured frames',()=>{
  const clips=data('studies/angles.json')
  assert.deepEqual(clips.map(c=>c.id),['range','lateral','cross'])
  for(const clip of clips){
    const mapped=mapSamples(clip,plate.frames.length)
    for(const [i,stamp] of clip.keys)assert.equal(mapped[i].t,stamp)
    for(const [i,s] of clip.samples.entries()){
      assert(!i||s.t>clip.samples[i-1].t)
      assert(s.file.startsWith(clip.id+'/'))
      assert(existsSync(new URL('studies/'+s.file,folder)))
    }
  }
})
const contact=plate.fps*plate.contact
const world=data('cinematic/beam.json')
const front=(i,progress)=>{
  const w=world[i],x=buildBeam(w,progress,1,i-contact).end
  const row=k=>w.vp[k]*x+w.vp[4+k]*.67+w.vp[12+k]
  return (1+row(0)/row(3))*640
}
test('continuous push, advancing front, reverse cut to the receiver',()=>{
  const {frames}=plate
  assert.equal(frames.length,217)
  const {marks}=makeClock(true,contact)
  for(let i=1;i<=74;i++){
    const a=frames[i-1],b=frames[i]
    assert(b.zoom>=a.zoom&&b.zoom-a.zoom<.02&&b.zoom<1.46,'abrupt lens change F'+i)
    assert(Math.hypot(...b.foot.map((p,j)=>p-a.foot[j]))<8,'cut during charge F'+i)
    assert(b.tip[1]>0&&b.foot[1]<720,'lost blade or legs F'+i)
  }
  assert.equal(marks[80],240)
  assert(frames[84].foot[0]>0&&frames[84].target[0]>1280)
  assert(frames[89].foot[0]<0&&frames[89].target[0]>520&&frames[89].target[0]<1050)
  const w=data('cinematic/beam.json')
  assert(w[84].eye[0]>2&&w[89].eye[0]<0)
  for(let i=89;i<=116;i++)assert(existsSync(new URL('cinematic/mask-'+frames[i].file.replace('.webp','.png'),folder)))
  assert.equal(frames.at(-1).zoom,1)
  const arcade=data('studies/sources.json').find(x=>x.id==='glowArcade')
  for(const t of [9.35,9.58,9.76,9.94,10.62,10.78,12.39])assert(arcade.samples.some(s=>s.t===t))
  const fgo=data('studies/sources.json').find(x=>x.id==='glowFgo')
  assert.equal(fgo.samples.length,24)
  assert(fgo.keys.every(([i,t],j)=>fgo.samples[j].t===t&&(!j||fgo.keys[j-1][0]<i)))
})
test('contact fires once on frame 92 without stopping the beam',()=>{
  assert.equal(Math.ceil(contact),92)
  assert.equal(travel(releaseFrame,contact),0)
  assert.equal(travel(contact,contact),1)
  assert(travel(91,contact)<1&&travel(92,contact)>1)
  assert(front(88,travel(88,contact))<plate.frames[88].target[0])
  for(const i of [99,104,108])assert(front(i,travel(i,contact))>plate.width,'exit at F'+i)
  const old=Math.min(1,travel(104,contact))
  assert(front(104,old)<plate.width,'old clamped front must fail the exit check')
})
test('presentation leaves room for gathering and explosion without slowing the strike',()=>{
  const {marks,samples}=makeClock(true,contact)
  const compact=makeClock(false,contact)
  assert.equal(samples.length,601)
  assert.equal(compact.last,216)
  assert(compact.samples.every((s,i)=>s.pose===i&&s.phase===i))
  assert(marks.every((t,i)=>samples[t].phase===i&&samples[t].pose===i))
  assert(samples.every((s,i)=>!i||s.phase>samples[i-1].phase))
  assert.equal(marks[74]-marks[38],162)
  assert.equal(marks[80]-marks[74],18)
  assert.equal(marks[121]-marks[92],120)
  assert.equal(samples.findIndex(s=>s.phase>=contact),marks[92])
})
// At the first tick of a pose there is no sub-frame camera shift.
// For held ticks use an explicit clean capture with the same camera.
function cleanFrame(i,long,tick){
  const frame=plate.frames[i]
  const file=fileURLToPath(new URL('cinematic/'+frame.file,folder))
  if(!long)return readFrame(file)
  const captured=join(process.env.ARC_RENDER_DIR,'..','clean'+tick+'.png')
  if(existsSync(captured))return readFrame(captured)
  assert.equal(tick,makeClock(true,contact).marks[i],'need same-tick clean capture')
  const scale=1+.045*Math.min(1,(i-14)/14,(177-i)/17)
  const source=readFrame(file),out=Buffer.alloc(source.length)
  for(let y=0;y<720;y++)for(let x=0;x<1280;x++){
    const a=640+(x-639.5)/scale-.5,b=360+(y-359.5)/scale-.5
    const u=a%1,v=b%1
    for(let k=0;k<3;k++){
      const j=3*(Math.floor(b)*1280+Math.floor(a))+k
      out[3*(y*1280+x)+k]=Math.round((1-v)*((1-u)*source[j]+u*source[j+3])+v*((1-u)*source[j+3840]+u*source[j+3843]))
    }
  }
  return out
}
// Raw frames exported by the isolated preview. Check the core across the
// outermost columns and require contrast to rule out whole-screen flash.
if(process.env.ARC_RENDER_DIR){
  const pathAt=(n,ext)=>join(process.env.ARC_RENDER_DIR,String(n).padStart(4,'0')+ext)
  const clockEnd=makeClock(true,contact).last
  const long=existsSync(pathAt(clockEnd,'.jpg'))
  const clock=makeClock(long,contact)
  const ticks=[41,50,54,71,74,86,88,99,104,108,110,121,130].map(f=>clock.marks[f])
  // Recheck the windup inside a held pose, with a moving camera.
  if(long)ticks.push(clock.marks[71]+2)
  for(const tick of ticks)test('rendered focal hierarchy and contrast F'+clock.samples[tick].pose+' tick '+tick,()=>{
    const i=clock.samples[tick].pose
    const file=pathAt(tick,long?'.jpg':'.png')
    const bytes=readFrame(file)
    const bright=(x,y)=>{
      const k=3*(y*1280+x)
      return bytes[k]>235&&bytes[k+1]>213&&bytes[k+2]>148
    }
    if(i<=74){
      const clean=cleanFrame(i,long,tick)
      const scale=long?1.045:1
      const {hand,tip,zoom}=plate.frames[i]
      const hx=640+(hand[0]-640)*scale,hy=360+(hand[1]-360)*scale
      const tx=640+(tip[0]-640)*scale,ty=360+(tip[1]-360)*scale
      const dx=tx-hx,dy=ty-hy,len=Math.hypot(dx,dy)
      let far=0,darkened=0,warm=0
      // Budget the illuminated area outside the character, not just the
      // number of emitters. A single blurred quad can cover a whole tile.
      let spill=0,blade=0
      // Count occupied patches too: a couple of large spots cannot
      // substitute for distributed fine particles across the arena.
      // Sample four grid origins. A glint at a tile corner would
      // otherwise count as four glare patches as the camera moves.
      const tiles=new Uint16Array(4*41*23)
      const flecks=new Uint16Array(40*23)
      for(let y=0;y<720;y++)for(let x=0;x<1280;x++){
        const k=3*(y*1280+x)
        const dr=bytes[k]-clean[k],dg=bytes[k+1]-clean[k+1],db=bytes[k+2]-clean[k+2]
        const along=((x-hx)*dx+(y-hy)*dy)/len
        const across=Math.abs((x-hx)*dy-(y-hy)*dx)/len
        if(along>0&&along<len){
          if(across<10*zoom&&bright(x,y)&&dg>15)blade++
          if(across>16*zoom&&across<55*zoom&&dr>22&&dg>10)warm++
        }
        if(Math.abs(x-hx)>125*zoom*scale){
          if(Math.abs(x-hx)>320*zoom&&clean[k+1]>75){
            far++
            if(dg< -32)darkened++
          }
          const lit=dg>65&&dr>=-12&&bytes[k]>154&&bytes[k+1]>110
          if(lit){
            spill++
            for(let q=0;q<4;q++){
              const row=(y+((q&2)?16:0))>>5
              const col=(x+((q&1)?16:0))>>5
              tiles[(q*23+row)*41+col]++
            }
          }
          // On pale stone even pure white cannot add 65 green levels.
          // Require a visible gold colour shift as well as the local rise.
          const pale=clean[k+1]>150&&dg>Math.max(23,.52*(255-clean[k+1]))&&dr>=0&&bytes[k]>195
          if((lit||pale)&&dg-db>10)flecks[(y>>5)*40+(x>>5)]++
        }
      }
      assert(far>10000&&darkened<far*.03,'unmotivated blackout at F'+i+' fraction '+darkened/far)
      if(i>=71){
        assert(warm>750&&blade>650,'lost windup light at F'+i+' warm '+warm+' blade '+blade)
        return
      }
      assert(spill<5500&&tiles.filter(n=>n>115).length/4<=8,'peripheral glow dominates F'+i+' area '+spill)
      const occupied=flecks.filter(n=>n>=4).length
      const glow=flecks.filter(n=>n>=28).length
      assert(occupied>=32&&glow>=9,'sparse gathering F'+i+' patches '+occupied+', lit '+glow)
      assert(blade>900,'lost charge on the raised sword '+blade)
      return
    }
    if(i===110||i===121||i===130){
      // Compare the feed with the far side after ignition. A visible exit is
      // required before the flash (through F108), not through the fireball.
      let top=0,left=0,right=0
      for(let y=0;y<150;y+=3)for(let x=480;x<960;x+=3)top+=+bright(x,y)
      for(let y=240;y<540;y++)for(let x=10;x<60;x++){
        left+=+bright(x,y)
        right+=+bright(1279-x,y)
      }
      assert(top>380&&left>55*50,'lost blast or incoming core '+[top,left])
      assert(right<left*.54,'outgoing core cuts across explosion '+[left,right])
      if(i!==130)return
      // Compare off-axis zones around the raised impact. The previous
      // column alone does not have a bright rim with a warm exterior.
      const {target,zoom}=plate.frames[i]
      const cx=target[0],cy=target[1]-70*zoom
      let rim=0,amber=0,inside=0,outside=0
      for(let y=0;y<720;y+=3)for(let x=0;x<1280;x+=3){
        if(Math.abs(x-cx)<100*zoom)continue
        const r=Math.hypot(x-cx,y-cy)/zoom
        if(r>=130&&r<178){inside++;rim+=+bright(x,y)}
        if(r>=186&&r<217){
          const k=3*(y*1280+x)
          outside++
          amber+=+(bytes[k]>215&&bytes[k+1]>95&&bytes[k+2]<120)
        }
      }
      assert(rim/inside>.32&&amber/outside>.25,'missing bright expanding rim or golden falloff')
      return
    }
    if(i===86){
      let white=0
      for(let y=60;y<660;y+=2)for(let x=460;x<1040;x+=2){
        const k=3*(y*1280+x)
        if(Math.min(...bytes.subarray(k,k+3))>=235)white++
      }
      assert(white<.26*87000,'near-white area hides front detail')
      return
    }
    if(i===88){
      // A tall advancing crest with enough negative space for the caster.
      const count=x=>Array.from({length:720},(_,y)=>bright(x,y)).filter(Boolean).length
      assert(Math.max(...[500,650,800,950,1100].map(count))>360,'crest too small')
      assert(count(15)<200,'entire scene flashed')
      return
    }
    for(const x of [6,1273]){
      let longest=0,run=0
      for(let y=0;y<720;y++){
        run=bright(x,y)?run+1:0
        longest=Math.max(longest,run)
      }
      assert(longest>155,'missing through-flow at '+x)
    }
    // Measure the sky away from the eruption. Compare the 5th–95th
    // percentile range to the plate, even when the sky is already bright.
    const contrast=rgb=>{
      const green=[]
      for(let y=0;y<140;y+=4)for(let x=0;x<510;x+=4)green.push(rgb[3*(1280*y+x)+1])
      green.sort((a,b)=>a-b)
      return green[Math.floor(green.length*.95)]-green[Math.floor(green.length*.05)]
    }
    const clear=contrast(cleanFrame(i,long,tick))
    assert(clear>20&&contrast(bytes)>.55*clear,'lost sky contrast before the flash')
    if(i===108){
      const flash=readFrame(pathAt(clock.marks[109],long?'.jpg':'.png'))
      assert(contrast(flash)<.55*clear,'F109 must distinguish flash from through-flow')
    }
  })
}
test('F23 rendered blade has metal on both sides of the grip-to-tip axis',()=>{
  const dir=process.env.ARC_RENDER_DIR
  const long=dir&&existsSync(join(dir,'0600.jpg'))
  const frame=plate.frames[23]
  const file=dir?join(dir,long?String(makeClock(true,contact).marks[23]).padStart(4,'0')+'.jpg':'0023.png')
    :fileURLToPath(new URL('cinematic/'+frame.file,folder))
  const bytes=readFrame(file)
  const scale=long?1+.045*9/14:1
  const [x,y]=frame.hand,dx=frame.tip[0]-x,dy=frame.tip[1]-y,len=Math.hypot(dx,dy)
  // Probe the rendered bevels, independent of the geometry used by Godot.
  for(const s of [.45,.56,.65,.76]){
    const offsets=[]
    for(let u=-20;u<=20;u++){
      const px=Math.round(640+(x+s*dx+u*dy/len-640)*scale)
      const py=Math.round(360+(y+s*dy-u*dx/len-360)*scale)
      const k=3*(py*1280+px)
      const r=bytes[k],g=bytes[k+1],b=bytes[k+2]
      if(r>176&&g>128&&(g-b>39||g>205))offsets.push(u)
    }
    // Only the contiguous metal crossing the grip axis belongs to the blade.
    const middle=offsets.indexOf(0)
    assert(middle>=0,'blade centre missing at '+s)
    const connected=offsets.filter((u,j)=>u===j-middle)
    assert(connected.length>=12&&connected.length<=23,'blade missing or blown out at '+s)
    assert(Math.abs(connected[0]+connected.at(-1))<=4,'off-axis blade at '+s)
  }
})
function readFrame(file){
  const bytes=execFileSync('ffmpeg',['-v','error','-i',file,'-pix_fmt','rgb24','-f','rawvideo','-'],{maxBuffer:4*1280*720})
  assert.equal(bytes.length,3*1280*720)
  return bytes
}
if(process.env.ARC_RENDER_DIR&&existsSync(join(process.env.ARC_RENDER_DIR,'..','axis.png'))){
  const layer=name=>readFrame(join(process.env.ARC_RENDER_DIR,'..',name+'.png'))
  test('F86 circular cross section',()=>{
    const axis=layer('axis')
    // The floor clips the lower half. Compare upper and lateral radii.
    const radius=(dx,dy)=>{
      for(let r=0;r<320;r++)if(axis[3*((360+dy*r)*1280+640+dx*r)]<140)return r
      return 320
    }
    const radii=[radius(1,0),radius(-1,0),radius(0,-1)]
    assert(Math.min(...radii)>90&&Math.max(...radii)<Math.min(...radii)*1.18,'axial radii '+radii)
  })
  if(existsSync(join(process.env.ARC_RENDER_DIR,'0600.jpg')))test('rearward release and continuous supply until blast clears',()=>{
    function delta(id,tick){
      const a=layer(id+tick),b=layer('none'+tick)
      let count=0,sx=0,right=0
      for(let y=0;y<720;y+=2)for(let x=0;x<1280;x+=2){
        const k=3*(1280*y+x)+1
        if(a[k]-b[k]>35){count++;sx+=x;if(x>1240)right++}
      }
      return {count,x:sx/count,right}
    }
    const a=delta('recoil',246),b=delta('recoil',250)
    assert(a.count>1000&&b.count>1000&&b.x<a.x-60,'backwash must travel left')
    // A handful of thin streaks can also move left. Count broad lit rows
    // above the floor, using the clean plate to exclude highlights.
    function spread(tick){
      const a=layer('recoil'+tick),b=layer('none'+tick)
      let rows=0
      for(let y=0;y<460;y++){
        let width=0
        for(let x=0;x<510;x++){
          const k=3*(y*1280+x)+1
          width+=+(a[k]-b[k]>65)
        }
        if(width>95)rows++
      }
      return rows
    }
    const opened=spread(246),peak=spread(250),tail=spread(254)
    assert(opened>180&&peak>opened&&tail<peak*.6,'rear pressure face must open and disperse '+[opened,peak,tail])
    const sizes=[367,408,450,504,524].map(n=>delta('beam',n))
    for(let i=1;i<=3;i++){
      assert(sizes[i].count<sizes[i-1].count&&sizes[i].right>200,'lost taper or exit '+i)
    }
    assert.equal(sizes.at(-1).count,0)
    // Subtract the unlit plate. Compare the median core row against a
    // fixed point reprojected with the camera of this pose, not last frame.
    for(const pose of [121,130,145]){
      const tick=makeClock(true,contact).marks[pose]
      const lit=layer('beam'+tick),clean=layer('none'+tick)
      const v=world[pose].vp
      const projected=j=>.1*v[j]+.67*v[4+j]+v[12+j]
      const x0=Math.round(640+640*1.045*projected(0)/projected(3))
      const y0=360-360*1.045*projected(1)/projected(3)
      const rows=[]
      for(let y=0;y<720;y++){
        let core=0
        for(let x=x0-36;x<x0+36;x++){
          const k=3*(1280*y+x)
          if(lit[k]>235&&lit[k+1]>216&&lit[k+2]>143&&lit[k]-clean[k]>5)core++
        }
        if(core>20)rows.push(y)
      }
      assert(rows.length>12&&Math.abs(rows[rows.length>>1]-y0)<15,'core drift F'+pose+' expected '+y0+' measured '+rows[rows.length>>1])
    }
  })
  if(existsSync(join(process.env.ARC_RENDER_DIR,'0600.jpg')))test('F91 independent pressure and floor, F104 front clears the frame',()=>{
    function lit(name){
      const rgb=layer(name),clean=layer('clean'+name.slice(-3))
      let n=0,sx=0,sy=0
      for(let y=0;y<720;y+=2)for(let x=0;x<1280;x+=2){
        const k=3*(y*1280+x)
        if(rgb[k+1]-clean[k+1]>45&&rgb[k+1]>160&&rgb[k]>210){n++;sx+=x;sy+=y}
      }
      return {n,x:sx/n,y:sy/n}
    }
    const body=lit('beam287'),wave=lit('shock287'),floor=lit('ground287')
    assert(wave.n>2000&&body.n>5000&&wave.x>body.x+100)
    assert(floor.n>500&&floor.y>body.y+110)
    assert(lit('shock337').n<100&&lit('beam337').n>10000)
  })
}
