import {supply,buildBeam,groundSegment} from './beam.js?v=steady1'
const T=window.TournamentThree
export function makePass(renderer,world,fragmentShader,grains){
  const rt=new T.WebGLRenderTarget(1280,720)
  rt.texture.generateMipmaps=true
  rt.texture.minFilter=grains.minFilter
  const scene=new T.Scene()
  const fixed=new T.OrthographicCamera(-1.8,1.8,1.0125,-1.0125,.05,30)
  const uniforms={channels:{value:[1,1]},power:{value:1},height:{value:.67},grains:{value:grains},vp:{value:null},study:{value:false},eye:{value:null},clock:{value:0},span:{value:null}}
  const mat=new T.ShaderMaterial({uniforms,fragmentShader,vertexShader:`
    uniform mat4 vp;
    uniform bool study;
    varying vec3 pos;

    void main(){
      pos=position;
      gl_Position=study?projectionMatrix*modelViewMatrix*vec4(position,1.):vp*vec4(position,1.);
    }`})
  const geometry=new T.BufferGeometry()
  const mesh=new T.Mesh(geometry,mat)
  mesh.frustumCulled=false
  scene.add(mesh)
  function draw(i,progress,width,age,seconds,view,channels,segment){
    uniforms.channels.value=channels
    mesh.visible=progress>0&&supply(age)>0
    if(!mesh.visible&&view==="game"&&i!==89)return
    if(mesh.visible){
      const w=world[i]
      const shape=buildBeam(w,progress,width,age,i<89)
      segment.set(groundSegment(w,shape))
      if(!geometry.index)geometry.setIndex(shape.index)
      const attr=geometry.getAttribute('position')
      if(!attr)geometry.setAttribute('position',new T.Float32BufferAttribute(shape.position,3))
      else {attr.array.set(shape.position);attr.needsUpdate=true}
      uniforms.power.value=shape.power
      uniforms.height.value=shape.height
      uniforms.vp.value=w.vp
      uniforms.eye.value=w.eye
      uniforms.clock.value=seconds
      uniforms.span.value=[shape.start,shape.end]
      uniforms.study.value=view!=='game'
      if(view!=='game'){
        const focus=[(shape.start+shape.end)*.5,shape.height,0]
        fixed.zoom=Math.min(.78,3.3/(shape.end-shape.start))
        fixed.updateProjectionMatrix()
        const dir={side:[0,0,1],oblique:[.81,.46,.73],axis:shape.axis}[view]
        fixed.position.set(...focus.map((v,j)=>v+dir[j]*10))
        fixed.lookAt(...focus)
        uniforms.eye.value=dir
      }
    }
    renderer.setRenderTarget(rt)
    renderer.render(scene,fixed)
    renderer.setRenderTarget(null)
  }
  return {draw,map:rt.texture,dispose(){rt.dispose();geometry.dispose();mat.dispose()}}
}
