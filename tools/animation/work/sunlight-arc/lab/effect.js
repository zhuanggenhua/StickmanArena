import {makePass} from './beam-pass.js?v=steady1'
import {supply,blastEnd} from './beam.js?v=steady1'
import {travel} from './flight.js?v=steady1'
// Playback consumes the exact clean battle exposure and projected sockets.
// All time is derived from the exposure number. No accumulated particle state.
const T=window.TournamentThree
const source=async file=>{
  const response=await fetch(new URL(file,import.meta.url),{cache:'no-store'})
  if (!response.ok)throw Error('缺少材质 '+file)
  return response.text()
}
function noiseTexture(){
  const surf=document.createElement('canvas')
  surf.width=surf.height=256
  const ctx=surf.getContext('2d'),im=ctx.createImageData(256,256)
  let state=131408
  for(let j=0;j<im.data.length;j+=4){
    for(let i=0;i<3;i++){
      state=Math.imul(1664525,state)+1013904223|0
      im.data[j+i]=state>>>24
    }
    im.data[j+3]=255
  }
  ctx.putImageData(im,0,0)
  const tex=new T.CanvasTexture(surf)
  tex.wrapS=tex.wrapT=T.RepeatWrapping
  return tex
}
// Four vertices share the same particle id. The particle material reconstructs
// its position and tangent in 3D, including view-dependent size and defocus.
function particles(){
  const triangles=[],pos=[],uv=[]
  // Keep stable seeds for each emitter. The two showers at impact
  // retain their exact trajectories when the gathering budget changes.
  const emitters=[[0,456],[540,27],[744,112],[856,284],[1140,302],[2180,420]]
  for(const [first,count] of emitters)for(let n=first;n<first+count;n++){
    const k=pos.length/3
    for(const [x,y] of [[-1,-1],[1,-1],[1,1],[-1,1]]){
      pos.push(x,y,n)
      uv.push(x,y)
    }
    triangles.push(k,k+1,k+2,k,k+2,k+3)
  }
  const g=new T.BufferGeometry()
  g.setIndex(triangles)
  g.setAttribute('position',new T.Float32BufferAttribute(pos,3))
  g.setAttribute('uv',new T.Float32BufferAttribute(uv,2))
  return g
}
export async function createEffect(canvas,plate){
  if(!T||!plate.clean||plate.frames.length!==217||plate.id!=='040'||plate.width!==1280||
    plate.fps!==60||Math.ceil(plate.contact*plate.fps)!==92)throw Error('实机底片或挂点时序不匹配')
  const [field,vertexShader,fragmentShader,beamShader]=await Promise.all(['field.glsl','motes.vert','motes.frag','beam.frag'].map(source))
  const renderer=new T.WebGLRenderer({canvas,alpha:false,antialias:false,preserveDrawingBuffer:true})
  renderer.setSize(1280,720,false)
  let shaderError
  renderer.debug.onShaderError=(gl,_,vert,frag)=>{
    shaderError=new Error([gl.getShaderInfoLog(vert),gl.getShaderInfoLog(frag)].filter(Boolean).join('\n'))
  }
  const cam=new T.OrthographicCamera(-1,1,1,-1,.1,4)
  cam.position.z=1
  const scene=new T.Scene()
  const stage=new T.CanvasTexture(canvas)
  stage.generateMipmaps=false
  const silhouette=new T.CanvasTexture(canvas)
  silhouette.generateMipmaps=false
  const grains=noiseTexture()
  const volume=makePass(renderer,plate.world,beamShader,grains)
  const uniforms={recoilOn:{value:true},feed:{value:0},blastEnd:{value:blastEnd},groundOn:{value:true},floorPath:{value:new Float32Array(4)},valuesOnly:{value:false},beamMap:{value:volume.map},study:{value:false},reframe:{value:new Float32Array(3)},silhouette:{value:silhouette},court:{value:stage},grains:{value:grains},socket:{value:new Float32Array(4)},
    anchors:{value:new Float32Array(4)},timing:{value:new Float32Array(4)},tuning:{value:new Float32Array(3)},
    lens:{value:1},enabledFx:{value:new Float32Array(4)}}
  const quad=new T.Mesh(new T.PlaneGeometry(2,2),new T.ShaderMaterial({uniforms,depthTest:false,
    depthWrite:false,vertexShader:'varying vec2 st; void main(){st=uv;gl_Position=vec4(position.xy,0.,1.);}',fragmentShader:field}))
  const sparks=new T.Mesh(particles(),new T.ShaderMaterial({uniforms,depthTest:false,
    depthWrite:false,transparent:true,side:T.DoubleSide,blending:T.AdditiveBlending,vertexShader,fragmentShader}))
  sparks.material.forceSinglePass=true
  sparks.frustumCulled=false
  scene.add(quad,sparks)
  const contactFrame=plate.contact*plate.fps
  function paint({pose:i,phase,seconds},image,settings,mask){
    if(mask&&silhouette.image!==mask){silhouette.image=mask;silhouette.needsUpdate=true}
    const {hand,tip,target,foot,zoom}=plate.frames[i]
    if(stage.image!==image){stage.image=image;stage.needsUpdate=true}
    if(!(zoom>=1))throw Error('缺少摄影机倍率')
    uniforms.lens.value=zoom
    // Smooth the lens between sampled poses, never blend across a shot cut.
    const progress=travel(phase,contactFrame)
    const next=(i+1===89?null:plate.frames[i+1])||plate.frames[i]
    const u=phase-i
    const margin=Math.abs(phase-60*seconds)>.01?1+.045*Math.min(1,Math.max(0,(phase-14)/14),Math.max(0,(177-phase)/17)):1
    const scale=margin*(1+u*(next.zoom/zoom-1))
    const shift=foot.map((x,j)=>{
      const half=j===0?640:360
      const delta=(next.foot[j]-x)*u*margin-(scale-margin)*(x-half)
      return Math.min(half*(scale-1),Math.max(-half*(scale-1),delta))
    })
    uniforms.reframe.value.set([scale,...shift])
    uniforms.socket.value.set([...hand,...tip])
    uniforms.anchors.value.set([...foot,...target])
    uniforms.timing.value.set([phase,seconds,phase-contactFrame,progress])
    const {brightness=1,width=1,density=1,charge=true,recoil=true,beam=true,shock=true,ground=true,impact=true,sparks:show=true}=settings
    uniforms.tuning.value.set([brightness,width,density])
    uniforms.enabledFx.value.set([+charge,+(beam||shock||ground),+impact,+show])
    uniforms.groundOn.value=ground
    uniforms.recoilOn.value=recoil
    uniforms.feed.value=supply(phase-contactFrame)
    const view=settings.view||"game"
    uniforms.valuesOnly.value=view==="values"
    uniforms.study.value=view!=="game"&&view!=="values"
    // The crest expands just before the cut back to the receiver.
    const crest=phase<89?1+.29*Math.max(0,Math.min(1,(phase-85.8)/2.2)):1
    volume.draw(i,progress,width*crest,phase-contactFrame,seconds,view==="values"?"game":view,[+beam,+shock],uniforms.floorPath.value)
    sparks.visible=view==="game"&&show&&i>=15&&i<182&&density>0
    renderer.render(scene,cam)
    if(shaderError)throw shaderError
  }
  paint.dispose=()=>{
    for(const mesh of [quad,sparks]){mesh.geometry.dispose();mesh.material.dispose()}
    volume.dispose()
    silhouette.dispose();stage.dispose();uniforms.grains.value.dispose();renderer.dispose()
  }
  return paint
}
