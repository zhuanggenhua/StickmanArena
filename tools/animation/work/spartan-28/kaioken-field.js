// Preserve the project's WebGL2 particle and bloom pipeline. One 05 pixel
// covers .0052 court units and the old aura mask spans 151.2 effect units.
function kaiField(court,art,settings){
 const T=TournamentThree,{renderer,camera}=court,gl=renderer.getContext();
 const rt=new T.WebGLRenderTarget(1920,800,{colorSpace:T.SRGBColorSpace});
 rt.isXRRenderTarget=true;
 const mask=document.createElement('canvas');mask.width=mask.height=512;
 const ctx=mask.getContext('2d'),unit=.0104;
 const basis=camera.matrix.clone().makeScale(unit,-unit,-unit);
 basis.setPosition(0,0,5*unit);
 const projection=camera.matrix.clone();
 let time=0,on=false,run,revision=0;
 const field={scene:{fighterFrame:()=>mask},draw(){
   const fb=gl.getParameter(gl.DRAW_FRAMEBUFFER_BINDING);
   renderer.resetState();
   renderer.setRenderTargetFramebuffer(rt,fb);
   renderer.setRenderTarget(rt);
   renderer.render(court.scene,camera);
   renderer.setRenderTarget(null);renderer.resetState();
   gl.bindFramebuffer(gl.FRAMEBUFFER,fb);gl.viewport(0,0,1920,800);
   gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL);
   gl.blendEquation(gl.FUNC_ADD);
   gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL,false);
   gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);
 }};
 const effect=AnimeTrioEffects.kaioken;
 function init(){
   renderer.resetState();
   run=DragonBeamVolume.createStudy(renderer.domElement,()=>field,(gl,compile)=>{
     const draw=effect.create(gl,compile,settings);
     return ()=>draw(time,field);
   },true);
   renderer.resetState();
 }
 init();renderer.domElement.addEventListener('webglcontextrestored',init);
 function direct(cam){
   const zoom=field.right[2]?1.31:1.60,focus=new T.Vector3(.04,.74,0).project(cam);
   const [x,y]=on?effect.sample(time,settings).cameraOffset:[0,0];
   cam.near=.30;cam.far=37;
   cam.setViewOffset(1920*zoom,800*zoom,960*((1+focus.x)*zoom-1)+x*2,(400*(1-focus.y)-208)*zoom-400+y*2,1920,800);
   projection.multiplyMatrices(cam.projectionMatrix,cam.matrixWorldInverse).multiply(basis);
   field.matrix=projection.elements;
 }
 function update(t,enabled,yaw){
   time=t;on=enabled;revision++;
   field.right=[Math.cos(yaw*radians),0,Math.sin(yaw*radians)];
   if(!on)return;
   // The source shader samples alpha at (0.5,150.78/151.2) from the feet.
   ctx.clearRect(0,0,512,512);
   const scale=512/(151.2*2);
   ctx.drawImage(art,(151.2-origin)*scale,(301.56-304)*scale,W*scale,H*scale);
 }
 function render(scene,cam){
   if(!on){renderer.render(scene,cam);return}
   renderer.resetState();
   run.draw(time,{x:settings.casterX,y:0},{sceneKey:revision});
   renderer.resetState();
 }
 return {direct,update,render};
}
