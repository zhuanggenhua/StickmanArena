// The original arena renderer owns the HDR and bloom passes. Draw the
// tournament directly into its colour/depth attachments before particles.
async function originalWave(court){
 const {renderer,camera}=court,gl=renderer.getContext();
 const {WebGLRenderTarget,SRGBColorSpace}=TournamentThree;
 const source=await loadDragonSourceMeshes('side-meshes');
 if(!source)throw Error('未加载横版原材质');
 const rt=new WebGLRenderTarget(1920,800,{colorSpace:SRGBColorSpace});
 rt.isXRRenderTarget=true;
 let time,enabled,yaw,run,revision=0;
 const stage={scale:[.34,.43,.46],draw(){
   const target=gl.getParameter(gl.DRAW_FRAMEBUFFER_BINDING);
   renderer.resetState();
   renderer.setRenderTargetFramebuffer(rt,target);
   renderer.setRenderTarget(rt);
   renderer.render(court.scene,camera);
   renderer.setRenderTarget(null);
   renderer.resetState();
   gl.bindFramebuffer(gl.FRAMEBUFFER,target);
   gl.viewport(0,0,1920,800);
   gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL);
   gl.blendEquation(gl.FUNC_ADD);
 }};
 function init(){
   renderer.resetState();
   run=DragonBeamVolume.createStudy(renderer.domElement,()=>stage,source,true);
   renderer.resetState();
 }
 init();renderer.domElement.addEventListener('webglcontextrestored',init);
 const projection=camera.matrix.clone(),basis=projection.clone().makeScale(.01,-.01,-.01);
 function direct(cam){
   const zoom=1.84,focus=new TournamentThree.Vector3(.05,.60,0).project(cam);
   cam.near=.30;cam.far=37;
   cam.setViewOffset(1920*zoom,800*zoom,960*((1+focus.x)*zoom-1),(400*(1-focus.y)-208)*zoom-400,1920,800);
   projection.multiplyMatrices(cam.projectionMatrix,cam.matrixWorldInverse).multiply(basis);
   stage.matrix=projection.elements;
   stage.eye=[cam.position.x*100,-cam.position.y*100,-cam.position.z*100];
 }
 function update(t,hand,x,on,degrees){
   time=t;enabled=on;yaw=degrees;
   stage.anchor=[hand[0]*100,-hand[1]*100,-hand[2]*100];
   stage.groundAnchor=[x*100,-100*stage.scale[1]-.9,0];
 }
 function render(scene,cam){
   if(!enabled){revision++;renderer.render(scene,cam);return}
   renderer.resetState();
   run.draw(time,{x:stage.anchor[0],y:stage.anchor[1]},{yaw,sceneKey:revision});
   renderer.resetState();
 }
 function firstContact(gap){
   for(let i=0;i<120;i++){
     if(source.reach(i/60)*stage.scale[0]>=gap*100-12)return 2.4+i/60;
   }
   return Infinity;
 }
 return {direct,update,render,firstContact};
}
