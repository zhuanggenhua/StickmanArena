// Shared boundary between pose data and the equipped costume. Only the
// isolated production player can supply a render, including the neutral sample.
const assert=require('node:assert/strict')
const fs=require('node:fs')
const path=require('node:path')
const crypto=require('node:crypto')
const {execFileSync}=require('node:child_process')
const root=path.resolve(__dirname,'../../../..')
const asset=(name)=>path.join(root,'assets','rigs',name)
function equipped(outfit,{palmPass=false}={}){
  assert(['martial','ninja','spartan'].includes(outfit))
  const spartan=outfit==='spartan'
  assert(!palmPass||spartan,'This grip is specific to the 28_02 forearm')
  // [width, height, pixels/model unit, local floor row]. A jumping
  // weapon can extend below the moving actor even when clear of the stage.
  const viewport=spartan?[1200,800,2,660]:[768,960,3,900]
  const model=spartan?'spartan':'martial'
  const rig=require(asset(model+'/rig.json'))
  const idle=require(asset(outfit+'_idle.json'))
  const stride=6*rig.bones
  const neutral=Buffer.from(idle.frames,'base64').subarray(0,4*stride)
  const order=[...idle.orders[0]].sort((a,b)=>a-b)
  const digest=data=>crypto.createHash('sha256').update(data).digest('hex')
  const paths=[
    'assets/rigs/'+model+'/rig.json','assets/rigs/'+outfit+'_idle.json',
    ...(outfit==='ninja'?['assets/rigs/ninja_band.png','games/xubodang/shared/playback/track_jacket.gd']:[]),
    ...(spartan?['shield_inner.svg',...new Set(rig.parts.map(p=>'sheet_'+p.sheet+'.png'))]:
      ['gi_hair.svg','sheet_0.png','sheet_1.png','waist.json']).map(p=>'assets/rigs/'+model+'/'+p),
    'games/xubodang/shared/playback/rig_player.gd',
    ...['duel_body.gd','duel_body.tscn','martial_cloth.gdshader'].map(p=>'games/xubodang/classic/battle/'+p),
    'tools/rig/gi_skin.py', ...['capture.gd','sample.py','player.js'].map(p=>'tools/animation/work/rig-preview/'+p),
    ...(palmPass?['tools/animation/work/rig-preview/palm_capture.gd']:[])
  ]
  function fingerprint(p){
    const data=fs.readFileSync(path.join(root,p))
    return digest(p.endsWith('.png')?data:data.toString('utf8').replaceAll('\r\n','\n'))
  }
  function validateMotion(track){
    assert.equal(rig.rig,spartan?'28_02_PF':'05_03_PF')
    assert.deepEqual(Object.keys(track).sort(),['frames','loop','orders','seconds'],'An action may only supply poses, layers and timing')
    const raw=Buffer.from(track.frames,'base64')
    const count=track.orders.length
    assert(count>0&&Math.abs(count-track.seconds*rig.rate)<1e-6)
    assert.equal(raw.length,count*neutral.length)
    const floats=new Float32Array(raw.buffer,raw.byteOffset,raw.length/4)
    for(let i=0;i<count;i++){
      assert.deepEqual([...track.orders[i]].sort((a,b)=>a-b),order,'Missing or duplicate body layer')
      const offset=i*stride
      assert(floats.subarray(offset,offset+stride).every(Number.isFinite))
      // Rigid transforms preserve lengths, shear and handedness, including
      // the original non-uniform scale on some of the stock 05_03 bones.
      for(let j=0;j<stride;j+=6){
        const metric=k=>{
          const [a,b,c,d]=floats.subarray(k,k+4)
          return [a*a+b*b,c*c+d*d,a*c+b*d,a*d-b*c]
        }
        const ref=metric(j)
        assert(metric(offset+j).every((n,k)=>Math.abs(n-ref[k])<.002),
          'Changed bind shape at tick '+i+', bone '+j/6)
      }
    }
    for(const i of [0,count-1]){
      assert.deepEqual(track.orders[i],idle.orders[0])
      assert(raw.subarray(i*neutral.length,(i+1)*neutral.length).equals(neutral),'Entry/return must match equipped Idle')
    }
  }
  function binding(track){
    validateMotion(track)
    return {viewport,rig:rig.rig,player:'DuelBody',outfit,motion:digest(JSON.stringify(track)),
      sources:Object.fromEntries(paths.map(p=>[p,fingerprint(p)]))}
  }
  function check(body,track){
    assert(body?.binding && !body.parts && !body.textures,'Missing production samples or private costume data')
    assert.deepEqual(Object.keys(body).sort(),['binding','hashes','idle','images','l','r'],'Unexpected costume overrides')
    assert.deepEqual(body.binding,binding(track),'Stale pose, rig, binding, material or renderer. Recapture this motion.')
    const {images,hashes}=body
    assert.equal(images.length,hashes.length)
    images.forEach((uri,i)=>{
      assert(uri.startsWith('data:image/png;base64,'))
      assert.equal(digest(Buffer.from(uri.split(',')[1],'base64')),hashes[i])
    })
    for(const side of ['r','l']){
      const frames=body[side]
      assert.equal(frames.length,track.orders.length)
      assert(frames.every(id=>Number.isInteger(id)&&images[id]))
      for(const i of [0,frames.length-1]){
        assert.equal(hashes[frames[i]],body.idle[side],'Guard differs from production Idle')
      }
    }
  }
  function capture(track,exe,dir){
    const body={binding:binding(track),images:[],hashes:[],idle:{},r:[],l:[]}
    assert(exe,'Provide Godot console path after --capture')
    const tmp=fs.mkdtempSync(path.join(dir||require('node:os').tmpdir(),'rig-preview-'))
    console.log('Isolated sample output '+tmp)
    fs.writeFileSync(path.join(tmp,'viewport.json'),JSON.stringify(viewport))
    fs.writeFileSync(path.join(tmp,'motion.json'),JSON.stringify(track))
    if(palmPass){
      const shield=rig.parts.findIndex(part=>part.node===143)
      const clip={...track,shield_part:shield,shield_inner:track.orders.map(order=>order[0]===shield)}
      fs.writeFileSync(path.join(tmp,'clip.json'),JSON.stringify(clip))
      execFileSync('python',['-B','-X','utf8',path.join(root,'.agents/skills/godot-visual-validation/scripts/desktop.py'),
        '--godot',path.resolve(exe),'--project',root,'--script',path.join(__dirname,'palm_capture.gd'),
        '--log',path.join(tmp,'capture.log'),'--size','1280x720','--timeout','240','--',tmp,outfit],{cwd:root,stdio:'inherit'})
    }else{
      execFileSync('python',['-B','-X','utf8',path.join(__dirname,'sample.py'),path.resolve(exe),tmp,outfit],
        {cwd:root,stdio:'inherit'})
    }
    for(const side of ['r','l']){
      body.idle[side]=digest(fs.readFileSync(path.join(tmp,'idle-'+side+'.png')))
      for(let i=0;i<track.orders.length;i++){
        const png=fs.readFileSync(path.join(tmp,side+'-'+String(i).padStart(2,'0')+'.png'))
        const hash=digest(png)
        if(!body.hashes.includes(hash)){
          body.hashes.push(hash)
          body.images.push('data:image/png;base64,'+png.toString('base64'))
        }
        body[side].push(body.hashes.indexOf(hash))
      }
    }
    check(body,track)
    return body
  }
  return {capture,check,validateMotion}
}
module.exports={...equipped('martial'),equipped}
