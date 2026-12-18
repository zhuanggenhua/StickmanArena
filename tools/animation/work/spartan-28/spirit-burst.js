// BV11s411M7oV 63.79–65.32 s. Column onset, rising front, breakup,
// horizontal wake. All distances in court units around the contact.
function spiritBurst(T,scene,x,noise){
 const root=new T.Group();root.position.x=x;scene.add(root);
 const ease=sealEase,age={value:0},rand=k=>{const v=Math.sin(18.26*k+5.2)*47172;return v-Math.floor(v)};
 function material(vertex,fragment,light=false){
   return new T.ShaderMaterial({uniforms:{age},transparent:true,depthWrite:false,side:T.DoubleSide,
     ...(light?{blending:T.AdditiveBlending}:{}),
     vertexShader:`uniform float age;varying vec3 p;varying vec2 st;
     void main(){p=position;st=uv;vec3 q=p;${vertex}
       gl_Position=projectionMatrix*modelViewMatrix*vec4(q,1.);}`,
     fragmentShader:`uniform float age;varying vec3 p;varying vec2 st;
     ${noise}
     void main(){${fragment}}`});
 }
 const front=new T.Mesh(new T.SphereGeometry(1,112,64,0,Math.PI*2,0,Math.PI/2),
   material(`q*=1.+.022*sin(p.y*23.+age*18.)*sin(p.x*13.-age*15.)*sin(p.z*18.);`,`
    vec3 v=p*vec3(4.,3.,4.)+vec3(.37,-2.,.1)*age;
    float w=cloud(v),g=cloud(2.7*v+w*1.45);
    float cracks=w*.54+g*.46+.12*sin(p.y*21.+w*14.-age*20.);
    float tear=smoothstep(.74,1.06,age)*1.14-.16+.12*sin(p.y*9.+p.x*4.);
    float mask=smoothstep(tear,tear+.028,cracks);
    float skin=smoothstep(.75,.94,p.y+.15*(g-.5));
    float hot=smoothstep(.42,.48,cracks+age*.40-.22);
    vec3 tint=mix(vec3(.018,.20,.52),vec3(.09,.63,1.),w+skin*.6);
    tint=mix(tint,vec3(.64,.98,1.),hot);
    tint+=vec3(.36,.54,.64)*skin+vec3(.42,.75,1.)*bell((cracks-tear-.03)/.036);
    gl_FragColor=vec4(tint,mask*smoothstep(.21,.43,age)*.97);`));
 front.material.side=0;front.renderOrder=4;root.add(front);
 const shaft=material('q.x+=q.y*.025;',`
   float d=abs(p.x)*2.,k=smoothstep(.0,.1,st.y)*(1.-smoothstep(.77,1.,st.y));
   float f=cloud(vec3(st.x*3.,st.y*18.-age*12.,6.));
   float line=1.-smoothstep(.16,.24,d+.08*(f-.5));
   gl_FragColor=vec4((vec3(.22,.65,1.)*bell(d*1.87)+line*vec3(.56,.9,1.))*k,1.-smoothstep(.68,.85,age));`,true);
 const beams=Array.from({length:20},(_,i)=>{
   const mesh=new T.Mesh(new T.PlaneGeometry(1,1),shaft);
   mesh.renderOrder=5;root.add(mesh);return mesh;
 });
 const wake=material('',`
   float v=abs(st.y-.5)*2.;
   float g=cloud(vec3(4.*st.x,7.*st.y,age*3.));
   float w=sin(st.x*3.14159)*(.63+.6*g);
   float f=(1.-smoothstep(w*.37,w+.01,v))*smoothstep(.23,.57,g);
   gl_FragColor=vec4(vec3(.34,.86,1.)*f+vec3(.41,.65,.93)*bell(v*3.)*w,1.-smoothstep(1.1,1.56,age));`,true);
 const wisps=Array.from({length:12},(_,i)=>{
   const geo=new T.PlaneGeometry(1,1,42,1),pos=geo.attributes.position;
   for(let j=0;j<pos.count;j++){
     const angle=pos.getX(j)*(.64+rand(i)*1.2);
     pos.setXYZ(j,Math.sin(angle),pos.getY(j),Math.cos(angle));
   }
   const m=new T.Mesh(geo,wake);root.add(m);m.renderOrder=7;return m;
 });
 const dummy=new T.Object3D();
 function swarm(count,shape,color,order){
   const batch=new T.InstancedMesh(shape,new T.MeshBasicMaterial({color,transparent:true,depthWrite:false}),count);
   batch.renderOrder=order;batch.frustumCulled=false;root.add(batch);return batch;
 }
 const shard=new T.IcosahedronGeometry(1,0),corners=shard.attributes.position;
 for(let i=0;i<corners.count;i++){
   const u=corners.getX(i),v=corners.getY(i),w=corners.getZ(i);
   const scale=.56+.66*rand(u*3+v*11+w*23);
   corners.setXYZ(i,(u+.32*v)*scale,v*scale,w*.73*scale);
 }
 const rocks=swarm(108,shard,0x171424,8);
 const sparks=swarm(220,new T.IcosahedronGeometry(1,0),0xa5faff,6);
 root.update=t=>{
   age.value=t;root.visible=t>-.54&&t<1.82;
   if(!root.visible)return;
   const swell=ease(.2,.98,t);
   front.visible=t>.21&&t<1.04;
   front.scale.set(1.25+3.18*swell,.08+4.1*swell,1.15+1.98*swell);
   front.position.set(0,-.08,0);
   beams.forEach((m,i)=>{
     const start=i===0?.015:.07+.45*rand(i),u=t-start;
     m.visible=u>0&&t<.85;
     if(!m.visible)return;
     const h=7*ease(0,.125,u),dx=rand(i+50)*5.8-2.7;
     m.position.set(dx,h*.5-.34,rand(i+78)*3-1.5);
     m.scale.set((.13+rand(i+16)**3*1.15)*(.68+.32*Math.sin(44*t+i)),h,1);
     m.rotation.z=-dx*.06+.04;
   });
   wisps.forEach((m,i)=>{
     const u=t-.78-.26*rand(i+32);
     m.visible=u>0&&t<1.56;
     if(!m.visible)return;
     const r=1.28+u*3.6+rand(i);
     m.scale.set(r,(.036+.16*rand(i+8))*ease(0,.07,u),r);
     m.position.y=.12+2.34*rand(i+38)+u*.12;
     m.rotation.set(.045*Math.sin(i),i*2.4+u*.97,.055*Math.cos(i));
   });
   for(const batch of [rocks,sparks]){
     const stone=batch===rocks;
     for(let i=0;i<batch.count;i++){
       const u=t-(i%3===0?-.52+.53*rand(i):.15+.75*rand(i+19));
       const phi=i*2.4,r=.38+rand(i+6)*1.8+u*(.3+rand(i+7)*1.9);
       const y=u*(3.5+rand(i+12)*6.5)-(stone?7:4)*u*u;
       const size=(stone?.018+.115*rand(i+80)**4:.004+.018*rand(i+42))*ease(0,.09,u)*(1-ease(1.22,1.79,t));
       dummy.position.set(Math.cos(phi)*r,y,Math.sin(phi)*r);
       dummy.rotation.set(i+u*5,phi+u*6,i-u*3);
       dummy.scale.setScalar(y>0?size:0);dummy.scale.y*=stone?.56:1.8;
       dummy.updateMatrix();batch.setMatrixAt(i,dummy.matrix);
     }
     batch.instanceMatrix.needsUpdate=true;
   }
 };
 return root;
}

