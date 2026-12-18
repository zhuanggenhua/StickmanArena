// A reproducible fracture in world coordinates. No video or screen-space overlays.
// One angular subdivision is shared by the intact UVs, lip, cavity and fragments.
function makeRingBreak(T,scene,floor,renderer,{x=5.55,z=1.55,size=1,stoneCourt=false,depth=1.45*size}={}){
  const root=new T.Group();scene.add(root);root.visible=false;
  const {sin,cos,PI}=Math,tau=2*PI,colors=new T.Color();
  // The stone arena has a flat landing area inside the broken bank.
  const x0=x,z0=z,N=32;
  root.scale.setScalar(size);root.position.set(x0*(1-size),0,z0*(1-size));
  const mapX=u=>x0+(u-x0)*size,mapZ=v=>z0+(v-z0)*size;
  let seed=613;
  const rnd=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
  const between=(x,y)=>x+(y-x)*rnd();
  const clamp=t=>Math.min(1,Math.max(0,t));
  const tile=new T.MeshLambertMaterial({map:floor.material.map,side:T.DoubleSide,vertexColors:true});
  const rock=new T.MeshLambertMaterial({side:T.DoubleSide,vertexColors:true});
  const palette={0x423539:0x344553,0x594138:0x49606a,0x795746:0x526a71,
    0x70452f:0x35454c,0x8b5936:0x435760,0x97653f:0x31444c,0x724831:0x253740,
    0xb7814e:0x26343f,0x95663f:0x1f303c,0x514540:0x485860};
  function surface(){
    const vertices=[],uv=[],rgb=[];
    function triangle(a,b,c,color){
      colors.set(stoneCourt?(palette[color]??color):color);
      for(const p of [a,b,c]){
        vertices.push(...p);uv.push(.5+mapX(p[0])/24,.5-mapZ(p[2])/19);
        rgb.push(colors.r,colors.g,colors.b);
      }
    }
    function quad(a,b,c,d,color){triangle(a,b,c,color);triangle(a,c,d,color)}
    function finish(material,parent=root,pivot=[0,0,0]){
      const g=new T.BufferGeometry();
      g.setAttribute('position',new T.Float32BufferAttribute(vertices,3));
      g.setAttribute('uv',new T.Float32BufferAttribute(uv,2));
      g.setAttribute('color',new T.Float32BufferAttribute(rgb,3));
      g.computeVertexNormals();g.translate(-pivot[0],-pivot[1],-pivot[2]);
      const m=new T.Mesh(g,material);m.receiveShadow=true;parent.add(m);return m;
    }
    return {triangle,quad,finish};
  }
  const center=[x0,0,z0],ground=[x0,-depth/size,z0];
  const polar=(a,r,h=0)=>[x0+r*cos(a),h,z0+r*sin(a)];
  // Include every corner explicitly. Radial strips then cover the exact rectangle.
  const corners=[[12,9.5],[-12,9.5],[-12,-9.5],[12,-9.5]];
  const aa=corners.map(([x,z])=>Math.atan2(z-z0,x-x0));
  const spokes=[];
  for(let j=0;j<4;j++){
    const A=aa[j],B=aa[(j+1)%4]+(j===1?tau:0);
    const count=[10,6,10,6][j];
    for(let i=0;i<count;i++){
      const w=(i+(i?between(-.19,.19):0))/count,a=A+(B-A)*w;
      const d=Math.min(((cos(a)>0?12:-12)-x0)/cos(a),((sin(a)>0?9.5:-9.5)-z0)/sin(a));
      const radius=stoneCourt?3.18+between(-.25,.25)+.19*sin(3*a)+.13*cos(7*a):between(2.65,3.70)+.18*sin(a*3);
      spokes.push({
        a,border:polar(a,d/size),lip:polar(a,radius),edge:polar(a,radius+between(.74,1.56)),
        top:polar(a,radius-.025,-between(.22,.34)),
        wall:polar(a+between(-.04,.04),radius-between(.03,.52),-between(.48,.95)),
        foot:polar(a,radius*.68,-between(1.10,1.37)),
        mid:polar(a+between(-.06,.06),radius*.62),inner:polar(a,radius*.28)
      });
    }
  }
  if(stoneCourt)for(const s of spokes){
    // Adjacent tiles have one shared lip. Keep the top seam sealed before lifting.
    s.crest=[s.lip[0],between(.015,.09),s.lip[2]];
    s.top[1]=ground[1]*between(.26,.43);
    s.wall[1]=ground[1]*between(.54,.84);
    s.foot[1]=ground[1];
  }
  const pavement=surface(),cavity=surface(),cracks=surface(),parts=[],dust=[],chips=[];
  function fragment(points,band){
    const pivot=[0,0,0];
    for(const v of points){pivot[0]+=v[0]/points.length;pivot[2]+=v[2]/points.length}
    const shard=new T.Group();root.add(shard);
    const cap=surface(),side=surface();
    const below=points.map(p=>[p[0],-between(.145,.25),p[2]]);
    for(let j=0;j<points.length;j++){
      const k=(j+1)%points.length;
      cap.triangle(pivot,points[j],points[k],0xffffff);
      side.quad(points[j],points[k],below[k],below[j],j%2?0x486070:0x5d787e);
      side.triangle([pivot[0],-.21,pivot[2]],below[k],below[j],0x38434b);
    }
    cap.finish(tile,shard,pivot).castShadow=true;
    side.finish(rock,shard,pivot).castShadow=true;
    const a=Math.atan2(pivot[2]-z0,pivot[0]-x0);
    const flying=band===0||band===1&&rnd()<.43;
    const land=flying?between(3.68,5.75):between(.65,2.27);
    const target=polar(a+between(-.24,.24),land,flying?between(.07,.16):between(-1.28,-1.05));
    if(stoneCourt&&!flying){
      const r=between(1.58,2.58);
      target[0]=x0+r*cos(a);target[2]=z0+r*sin(a);
      target[1]=ground[1]+.027;
    }
    const h=(flying?between(1.3,3.6):between(.13,.92))*(stoneCourt?.61:1);
    const size=flying?between(.48,.86)*(stoneCourt?.73:1):stoneCourt?between(.4,.78):between(.69,.95);
    const pitch=between(-.22,.22),tilt=between(-.27,.27),spin=between(-PI,PI);
    if(flying)target[1]=size*(.17+.22*(Math.abs(pitch)+Math.abs(tilt)));
    if(stoneCourt&&flying){
      const resting=new T.Object3D();
      resting.rotation.set(pitch,spin,tilt,'YXZ');
      const low=Math.min(...below.map(p=>new T.Vector3(p[0]-pivot[0],p[1],p[2]-pivot[2]).applyQuaternion(resting.quaternion).y));
      target[1]=-.88*size*low;
    }
    const delay=band*.034+rnd()*.036,g=stoneCourt?34:24,vy=Math.sqrt(2*g*h);
    const time=(vy+Math.sqrt(vy*vy-2*g*target[1]))/g;
    parts.push(t=>{
      const age=Math.max(0,t-delay),u=clamp(age/time),after=age-time;
      const bounce=after>0?Math.max(0,after*(vy*.235-g*.5*after)):0;
      const y=age<time?vy*age-g*.5*age*age:target[1]+bounce;
      shard.position.set(pivot[0]+(target[0]-pivot[0])*u,y,pivot[2]+(target[2]-pivot[2])*u);
      const rot=u*(2-u);
      shard.rotation.set((flying?tau+pitch:.32+pitch)*rot,rot*spin,(flying?tau+tilt:.51+tilt)*rot,'YXZ');
      shard.scale.setScalar(1+(size-1)*clamp(4*u));
    });
  }
  for(let i=0;i<N;i++){
    const s=spokes[i],n=spokes[(i+1)%N];
    pavement.quad(s.edge,n.edge,n.border,s.border,0xffffff);
    const raised=p=>[p[0],between(-.12,.38),p[2]];
    const a=s.crest||raised(s.lip),b=n.crest||raised(n.lip);
    pavement.quad(a,b,n.edge,s.edge,0xf5f5ed);
    cavity.quad(a,b,n.top,s.top,0x4c6268);
    cavity.triangle(s.top,n.top,n.wall,0x423539);
    cavity.triangle(s.top,n.wall,s.wall,i%2?0x594138:0x795746);
    cavity.triangle(s.wall,n.wall,n.foot,i%3?0x70452f:0x8b5936);
    cavity.triangle(s.wall,n.foot,s.foot,i%3?0x97653f:0x724831);
    if(stoneCourt)cavity.triangle(s.foot,n.foot,ground,0x1b2c32);
    else cavity.triangle(s.foot,n.foot,ground,i%3?0xb7814e:0x95663f);
    const rockTint=i%2?0x38474a:0x514540;
    cavity.triangle(a,s.edge,s.top,rockTint);cavity.triangle(b,n.edge,n.top,rockTint);
    // Short fissures beyond the lip, split and taper with distance.
    if(i%2===0){
      let p=s.edge;
      for(let j=0;j<4;j++){
        const q=polar(s.a+between(-.048,.048),4.99+j*.44,.007);
        const w=.064-j*.014;
        cracks.triangle(p,[p[0]-sin(s.a)*w,.009,p[2]+cos(s.a)*w],q,0x333335);
        if(j===1)cracks.triangle(p,[p[0]+w,.009,p[2]+w],polar(s.a+.14,5.72,.008),0x48464a);
        p=q;
      }
    }
    // Wider centre pieces prevent a starburst of identical slivers. Share
    // every boundary vertex with the next band so the surface starts sealed.
    if(i%4===0){
      fragment([center,...spokes.slice(i,i+4).map(p=>p.inner),spokes[(i+4)%N].inner],0);
    }
    if(i%2===0){
      const end=spokes[(i+2)%N];
      fragment([s.inner,s.mid,n.mid,end.mid,end.inner,n.inner],1);
    }
    fragment([s.mid,s.lip,n.lip,n.mid],2);
  }
  if(stoneCourt){
    // Clipped Voronoi cells form the collapsed paving. The thin dark gaps
    // reveal the bed below. Keep the support patch level under the feet.
    const split=surface(),cells=[],bed=ground[1];
    let state=7201;
    const rand=()=>((state=Math.imul(state,1664525)+1013904223>>>0)/4294967296);
    for(let k=0;k<92;k++){
      const r=2.38*Math.sqrt(rand()),theta=tau*rand();
      cells.push([r*cos(theta),r*sin(theta)]);
    }
    for(const point of cells){
      const [x,z]=point;
      let poly=Array.from({length:32},(_,i)=>[2.34*cos(i*tau/32),2.34*sin(i*tau/32)]);
      for(const other of cells){
        if(point===other)continue;
        const [u,v]=other;
        const dist=([p,q])=>(p-(u+x)/2)*(u-x)+(q-(v+z)/2)*(v-z);
        const next=[];
        for(let j=0;j<poly.length;j++){
          const a=poly[j],b=poly[(j+1)%poly.length],da=dist(a),db=dist(b);
          if(da<=0)next.push(a);
          if((da<=0)!==(db<=0))next.push(a.map((s,l)=>s+(b[l]-s)*da/(da-db)));
        }
        poly=next;
      }
      const off=clamp((Math.hypot(x,z)-.84)*1.12);
      const shift=off*rand()*.087,tilt=off*(rand()-.5)*.26;
      const face=poly.map(([p,q])=>[x0+x+(p-x)*.949,bed+.009+shift+tilt*(p-x),z0+z+(q-z)*.949]);
      const col=[0x53676b,0x415459,0x496168,0x516469,0x3d5259][Math.floor(rand()*5)];
      for(let j=0;j<face.length;j++){
        const a=face[j],b=face[(j+1)%face.length];
        if(j>0&&j+1<face.length)split.triangle(face[0],b,a,col);
        split.quad(a,b,[b[0],bed-.07,b[2]],[a[0],bed-.07,a[2]],0x26343c);
      }
    }
    split.finish(rock);
  }
  pavement.finish(tile).castShadow=true;
  cavity.finish(rock).castShadow=true;
  cracks.finish(rock);
  const chipShape=new T.IcosahedronGeometry(1,0),dustShape=new T.IcosahedronGeometry(1,1);
  // Pack differently sized stones into the exposed bank; these stay embedded
  // in the dirt when the mobile tile pieces have settled.
  const bank=new T.InstancedMesh(chipShape,new T.MeshLambertMaterial(),N*4);
  const stone=new T.Object3D();
  for(let i=0;i<N*4;i++){
    const s=spokes[i%N],u=between(.02,.97);
    const point=s.wall.map((p,k)=>p+(s.foot[k]-p)*u);
    const size=stoneCourt?between(.045,.224):between(.09,.36);
    stone.position.set(...point);
    stone.rotation.set(rnd(),s.a+rnd(),rnd());
    stone.scale.set(size*1.5,size*(stoneCourt?.54:.84),size);
    stone.updateMatrix();bank.setMatrixAt(i,stone.matrix);
    bank.setColorAt(i,colors.set(stoneCourt?[0x546974,0x344955,0x617b82,0x445761,0x54636a][i%5]:[0x936549,0x563d36,0xab825c,0x635148,0x7e5846][i%5]));
  }
  bank.castShadow=bank.receiveShadow=true;root.add(bank);
  const chipMaterial=new T.MeshLambertMaterial({color:stoneCourt?0x526872:0x736054});
  const pebbles=new T.InstancedMesh(chipShape,chipMaterial,138);
  pebbles.castShadow=pebbles.receiveShadow=true;root.add(pebbles);
  const temp=new T.Object3D();
  for(let i=0;i<138;i++){
    const a=rnd()*tau,delay=rnd()*.19,r=between(3.58,6.04),v=between(3,10),size=stoneCourt?between(.017,.096):between(.028,.18);
    const pos=polar(a,r);
    chips.push(t=>{
      const age=Math.max(0,t-delay),u=clamp(12*age/v);
      const y=Math.max(0,v*age-12*age*age);
      temp.position.set(x0+u*(pos[0]-x0),y+.36*size,z0+u*(pos[2]-z0));
      temp.rotation.set(a+u*7,u*4,a+u*6);
      temp.scale.set(size,size*.65,size*1.34);temp.updateMatrix();
      pebbles.setMatrixAt(i,temp.matrix);
    });
  }
  for(let i=0;!stoneCourt&&i<35;i++){
    const a=i*tau/35,delay=between(.025,.23),r=between(2.6,4.8),life=between(.52,1.24);
    const m=new T.Mesh(dustShape,new T.MeshLambertMaterial({color:i%2?0xd1b38e:0xefdabc,transparent:true,depthWrite:false}));
    const size=between(.41,1.19),rise=between(.48,1.76);
    root.add(m);
    dust.push(t=>{
      const u=clamp((t-delay)/life);
      m.visible=u>0&&u<1;
      const s=size*Math.sqrt(u)*(1.7-.64*u);
      m.scale.set(s*1.32,s*.88,s);
      m.position.set(...polar(a,r*(1-(1-u)**3),rise*u+.18));
      m.rotation.y=u*1.66;m.material.opacity=.81*(1-u*u);
    });
  }
  const movingCasters=[pebbles];
  for(const node of root.children)if(node.isGroup)movingCasters.push(...node.children);
  let previous=0;
  function updateFracture(frame){
    if(previous===frame)return;
    // Refresh the static sun at the two persistent states. Never bake a
    // final debris shadow into an earlier frame when seeking backwards.
    if(!previous||!frame||(previous>=85)!==(frame>=85)){
      for(const piece of movingCasters)piece.castShadow=frame>=85;
      renderer.shadowMap.needsUpdate=true;
    }
    previous=frame;
    root.visible=frame>0;floor.visible=!root.visible;
    if(!root.visible)return;
    const t=frame/60;
    for(const update of parts)update(t);
    for(const update of chips)update(t);
    for(const update of dust)update(t);
    pebbles.instanceMatrix.needsUpdate=true;
    pebbles.frustumCulled=false;
  }
  updateFracture.focus=[x0,z0];
  return updateFracture;
}
