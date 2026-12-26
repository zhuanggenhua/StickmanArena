// Display unmodified, transparent samples from the equipped DuelBody. No
// wardrobe code lives in the action. The diagnostic guide has its own layer.
async function createRigActor(T,scene,study,units) {
  const {body,poses,track}=study;
  if (body?.binding.player!=='DuelBody' || body.r.length!==study.height.length ||
      body.l.length!==study.height.length) throw Error('角色采样与动作时序不一致');
  const [width,height,zoom,base]=body.binding.viewport;
  const images=await Promise.all(body.images.map(async src=>{
    const img=new Image();
    img.src=src;
    await img.decode();
    if(img.naturalWidth!==width || img.naturalHeight!==height)throw Error('角色采样尺寸不匹配');
    return img;
  }));
  const keys=track.flatMap(s=>Array(s.ticks).fill(poses[s.index]));
  const root=new T.Group();
  scene.add(root);
  const geometry=new T.PlaneGeometry(width/zoom,height/zoom);
  geometry.translate(0,(base-height/2)/zoom,0);
  function layer(source,order) {
    const map=new T.CanvasTexture(source);
    map.colorSpace=T.SRGBColorSpace;
    const mesh=new T.Mesh(geometry,new T.MeshBasicMaterial({
      map,transparent:true,depthWrite:false,fog:false,toneMapped:false
    }));
    mesh.renderOrder=order;
    root.add(mesh);
    return mesh;
  }
  const costume=layer(images[body.r[0]],100);
  const overlay=document.createElement('canvas');
  overlay.width=width; overlay.height=height;
  const guide=layer(overlay,101);
  const ctx=overlay.getContext('2d');
  ctx.lineJoin='round';ctx.lineCap='round';
  let lastPose;
  function draw(pose,facing) {
    ctx.setTransform(zoom*facing,0,0,zoom,width/2,base);
    ctx.clearRect(-width/(2*zoom),-base/zoom,width/zoom,height/zoom);
    for(const [name,color] of [['trunk','#fff'],['legL','#48d5da'],['legR','#ff965b'],['left','#48d5da'],['right','#ff965b']]){
      const points=pose[name];
      ctx.beginPath();
      for(const [x,y] of points)ctx.lineTo(x,y);
      for(const [ink,w] of [['#0b1726',5.5],[color,2.6]]){
        ctx.strokeStyle=ink;ctx.lineWidth=w;ctx.stroke();
      }
      for(const [x,y] of points){
        ctx.beginPath();ctx.arc(x,y,3.8,0,2*Math.PI);
        ctx.fillStyle=color;ctx.fill();ctx.strokeStyle='#0b1726';ctx.lineWidth=1.6;ctx.stroke();
      }
    }
    guide.material.map.needsUpdate=true;
  }
  function show(t,{height,facing,bones,camera}){
    const shot=keys[t],index=(facing<0?body.l:body.r)[t];
    const map=costume.material.map;
    if(map.image!==images[index]){
      map.image=images[index];
      map.needsUpdate=true;
    }
    root.scale.setScalar(units);
    root.position.set(0,height,0);
    root.rotation.y=Math.atan2(camera.position.x,camera.position.z);
    guide.visible=bones;
    const poseKey=shot.id+'/'+facing;
    if(bones&&poseKey!==lastPose){draw(shot.joints,facing);lastPose=poseKey}
    root.userData={id:shot.id,tick:t,sample:index};
  }
  function verify(t,facing) {
    const i=(facing<0?body.l:body.r)[t];
    if(!root.visible || !costume.visible || costume.material.map.image!==images[i] ||
        root.children.length!==2 || !scene.children.includes(root)){
      throw Error('角色绘制与正式舞装采样不一致');
    }
    return body.hashes[i];
  }
  return {root,show,verify};
}
