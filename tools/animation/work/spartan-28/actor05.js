 function actor(image,sign){
   const T=TournamentThree,tex=new T.CanvasTexture(image);
   tex.colorSpace=T.SRGBColorSpace;
   const unit=.52/100,quad=new T.PlaneGeometry(W*unit,H*unit);
   quad.translate((W/2-254)*unit,(304-H/2)*unit,0);
   const model=new T.Mesh(quad,new T.MeshBasicMaterial({map:tex,alphaTest:.38,side:T.DoubleSide}));
   model.scale.x=sign;
   court.scene.add(model);
   const shadow=new T.Mesh(new T.SphereGeometry(1,24,10),
     new T.MeshBasicMaterial({color:0x152438,transparent:true,opacity:.39,depthWrite:false}));
   shadow.scale.set(.35,.004,.19);court.scene.add(shadow);
   return (x,jump,yaw,floorY=0)=>{
     tex.needsUpdate=true;model.rotation.y=yaw*Math.PI/180;
     model.position.set(x,jump+floorY,0);shadow.position.set(x,.008+floorY,0);
   };
 }
