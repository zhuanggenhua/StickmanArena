// All camera presets share this world. Facing the hall, +Z is near.
async function makeTournament(damage){
  const T=TournamentThree,{PI,sin,cos}=Math,tau=PI*2;
  const scene=new T.Scene(),cam=new T.PerspectiveCamera(28,2.4,1,185);
  const renderer=new T.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});
  renderer.setSize(1920,800,false);
  renderer.shadowMap.enabled=true;
  renderer.shadowMap.type=T.PCFShadowMap;
  renderer.shadowMap.autoUpdate=false;
  const sky=0x54bdec;
  scene.background=new T.Color(sky);
  scene.fog=new T.Fog(0xaad9ff,40,95);
  const sun=new T.DirectionalLight(0xffefca,2.56);
  sun.position.set(-19,33,17);sun.castShadow=true;
  Object.assign(sun.shadow.camera,{left:-27,right:27,top:27,bottom:-27,near:1,far:86});
  sun.shadow.camera.updateProjectionMatrix();
  sun.shadow.mapSize.set(2048,2048);
  sun.shadow.normalBias=.022;sun.shadow.bias=-.00022;sun.shadow.radius=1.35;
  scene.add(sun,new T.HemisphereLight(0xe1f0ff,0xc9acbd,1.84));
  let seed=271101;
  const rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
  const pick=a=>a[Math.floor(rand()*a.length)];
  const range=(a,b)=>a+(b-a)*rand();
  const sides=[-1,1];
  function texture(w,h,paint){
    const c=document.createElement('canvas');c.width=w;c.height=h;
    paint(c.getContext('2d'),w,h);
    const tex=new T.CanvasTexture(c);tex.colorSpace=T.SRGBColorSpace;tex.anisotropy=8;return tex;
  }
  // Local groups only contain actual geometry. Colours are batched by shape.
  const geometries={
    block:new T.BoxGeometry(),sphere:new T.SphereGeometry(1,16,12),
    cluster:new T.IcosahedronGeometry(1,1),leaf:new T.IcosahedronGeometry(1,0),
    pipe:new T.CylinderGeometry(1,1,1,14),cone:new T.CylinderGeometry(.014,1,1,12),
    taper:new T.CylinderGeometry(.62,1,1,10),round:new T.CylinderGeometry(1,1,1,48),
    hoop:new T.TorusGeometry(1,.12,8,32),bead:new T.TorusGeometry(1,.048,6,40)
  };
  const ink=0x392236,wood=0x652934,red=0xba372a,redHi=0xeb5430,
        cream=0xffe7af,gold=0xf5b54a,brass=0xb8702c,jade=0x17445b,white=0xfffae5;
  const matte=new T.MeshLambertMaterial();
  const metal=new T.MeshStandardMaterial({roughness:.47,metalness:.19});
  const props=new Map(),dummy=new T.Object3D(),vec=new T.Vector3(),up=new T.Vector3(0,1,0);
  function part(type,x,y,z,a,b,c,color,rx=0,ry=0,rz=0){
    const hard=color===gold||color===brass;
    const key=type+(hard?'Gold':'');
    if(!props.has(key))props.set(key,{type,hard,items:[]});
    dummy.position.set(x,y,z);dummy.scale.set(a,b,c);
    if(typeof rx==='object')dummy.quaternion.copy(rx);
    else dummy.rotation.set(rx,ry,rz);
    dummy.updateMatrix();props.get(key).items.push([dummy.matrix.clone(),color]);
  }
  const box=(...p)=>part('block',...p),oval=(...p)=>part('sphere',...p);
  function rod(from,to,r,color,type='pipe'){
    vec.set(to[0]-from[0],to[1]-from[1],to[2]-from[2]);
    const length=vec.length();
    dummy.quaternion.setFromUnitVectors(up,vec.normalize());
    part(type,(from[0]+to[0])/2,(from[1]+to[1])/2,(from[2]+to[2])/2,r,length,r,color,dummy.quaternion);
  }
  function model(geometry,material,x=0,y=0,z=0,cast=true){
    const m=new T.Mesh(geometry,material);
    m.position.set(x,y,z);m.castShadow=cast;m.receiveShadow=true;scene.add(m);return m;
  }
  function flush(){
    for(const {type,hard,items} of props.values()){
      const mesh=new T.InstancedMesh(geometries[type],hard?metal:matte,items.length);
      const tint=new T.Color();
      items.forEach(([m,c],i)=>{mesh.setMatrixAt(i,m);mesh.setColorAt(i,tint.set(c))});
      mesh.castShadow=true;mesh.receiveShadow=true;scene.add(mesh);
    }
    props.clear();
  }
  const triangles=[],tones=[];
  function tri(a,b,c,t,l=1){
    const color=new T.Color(t).multiplyScalar(l);
    triangles.push(...a,...b,...c);
    for(let i=0;i<3;i++)tones.push(color.r,color.g,color.b);
  }
  function quad(a,b,c,d,t,l){tri(a,b,c,t,l);tri(a,c,d,t,l)}
  function finishFaces(cast=true){
    const geometry=new T.BufferGeometry();
    geometry.setAttribute('position',new T.Float32BufferAttribute(triangles,3));
    geometry.setAttribute('color',new T.Float32BufferAttribute(tones,3));
    geometry.computeVertexNormals();
    model(geometry,new T.MeshLambertMaterial({side:T.DoubleSide,vertexColors:true}),0,0,0,cast);
    tones.length=triangles.length=0;
  }
  function inscription(w,h,x,y,z,text,fg,bg,round=false){
    const map=texture(Math.round(320*w/h),320,(c,W,H)=>{
      c.fillStyle=bg;c.fillRect(0,0,W,H);
      c.fillStyle=fg;c.strokeStyle=fg;
      if(round){c.lineWidth=12;c.beginPath();c.arc(W/2,H/2,148,0,tau);c.stroke()}
      c.textBaseline='middle';c.textAlign='center';c.font='900 '+(round?224:245)+'px KaiTi,STKaiti,SimSun,serif';
      [...text].forEach((ch,i)=>c.fillText(ch,(i+.5)*W/text.length,H*.51,W/text.length*.98));
    });
    model(new T.PlaneGeometry(w,h),new T.MeshLambertMaterial({map}),x,y,z,false);
  }
  function guardian(x,y,z,k){
    // Sculpted bronze lion with swept brows, curled mane and ivory fangs.
    const p=(u,v,d)=>[x+k*u,y+k*v,z+k*d];
    const blob=(u,v,d,w,h,l,t,a=0)=>oval(...p(u,v,d),k*w,k*h,k*l,t,0,0,a);
    blob(0,0,0,1.03,.79,.28,ink);
    blob(0,.09,.08,.98,.7,.28,brass);
    blob(0,.21,.19,.8,.58,.25,gold);
    blob(0,-.28,.29,.82,.37,.18,ink);
    blob(0,-.53,.27,.63,.14,.1,brass);
    for(const s of sides){
      rod(p(.78*s,.28,.03),p(1.21*s,1.04,.17),.26*k,gold,'cone');
      blob(s*.79,-.04,.27,.34,.23,.13,gold,-s*.55);
      blob(.4*s,.17,.44,.36,.19,.08,ink,s*.42);
      blob(.42*s,.17,.48,.21,.10,.068,0xffda79,s*.35);
      blob(.35*s,.13,.55,.055,.106,.035,wood);
      blob(.44*s,.39,.47,.48,.104,.1,0xffd778,s*.46);
      rod(p(.48*s,-.17,.54),p(.4*s,-.58,.55),.115*k,cream,'cone');
      rod(p(.2*s,-.48,.48),p(.19*s,-.25,.51),.084*k,cream,'cone');
      blob(.23*s,-.04,.5,.245,.135,.12,brass,s*.12);
    }
    blob(0,.055,.635,.22,.12,.1,ink);
    blob(0,.51,.44,.084,.16,.088,cream);
  }
  // Broad thatched hall, low perimeter masonry, shaded door and striped canopies.
  const wallZ=-11.84;
  function arch(cx,y,z,r,b,t){
    for(let i=0;i<28;i++){
      const p=a=>[cx+r*cos(a),y+r*sin(a),z];
      rod(p(i*PI/28),p((i+1)*PI/28),b,t);
    }
    for(const s of sides)box(cx+r*s,y*.5,z,b*2,y+.06,2*b,t);
  }
  function thatch(x,z,base,w,d,h,ridge){
    box(x,base-.14,z,w*1.92,.25,d*1.94,wood);
    box(x,base-.05,z,w*1.998,.1,d*1.996,0x773d22);
    for(const side of sides)for(const broad of [true,false]){
      function p(u,v,bump=0){
        const t=v*PI/2,a=(2*u-1),q=cos(t),r=ridge+(w-ridge)*q;
        return [x+(broad?a*r:side*r),base+h*sin(t)+bump,z+(broad?side*d*q:a*d*q)];
      }
      const count=Math.ceil((broad?w:d)*36);
      for(let i=0;i<count;i++){
        const u=i/count,U=(i+1)/count,l=range(.76,1.18);
        for(let j=0;j<8;j++){
          const v=j/8,V=v+.125;
          quad(p(u,v),p(U,v),p(U,V),p(u,V),[0x8d4625,0xaf592c,0xbe6c30,0xcd7836,0xd38942,0xdf9148,0xe39744,0xe49b4b][j],l);
        }
        for(let j=0;j<4;j++){
          const v=range(.04,.78);
          tri(p(u,v,.019),p(U,v,.019),p(u+.42/count,v-range(.08,.15),.019),pick([0x853e24,0x8f512e,0xffbc6d,0xffb454]),l);
        }
      }
    }
    if(ridge>.3)box(x,base+h,z,ridge*2,.14,.19,brass);
  }
  function parasol(x,z,s){
    const height=2.27*s,r=1.54*s;
    rod([x,-.56,z],[x,height+.09,z],.038,wood);
    oval(x,height+.06,z,.085,.14,.085,gold);
    for(let i=0;i<16;i++){
      const a=tau*i/16,b=tau*(i+1)/16,t=i%2?0xffcd37:0xfff3c4;
      const p=(theta,d,y)=>[x+cos(theta)*d*r,height+y*s,z+sin(theta)*d*r];
      tri([x,height,z],p(a,.68,-.21),p(b,.68,-.21),t);
      quad(p(a,.68,-.21),p(b,.68,-.21),p(b,1,-.63),p(a,1,-.63),t);
      quad(p(a,1,-.63),p(b,1,-.63),p(b,1,-.8),p(a,1,-.8),t);
      tri(p(a,1,-.8),p(b,1,-.8),p((a+b)/2,1,-.92),t);
      if(!(i%2))rod([x,height-1.04*s,z],p(a,.92,-.54),.017,brass);
    }
  }
  function hall(){
    // The portal protrudes from the main facade; no foreground trees across it.
    box(0,1.24,-15.68,25.6,3.57,5.76,0xffe0a3);
    box(0,2.72,-12.68,25.7,.23,.4,wood);
    thatch(0,-15.75,2.93,13.85,3.72,2.53,10.73);
    for(const s of sides){
      thatch(15.64*s,-16,1.76,3.18,2.61,1.47,.25);
      box(s*15.64,.48,-16,5.72,2.73,4.7,cream);
      // Long recessed teal openings with rounded red jambs.
      for(const [mid,w] of [[5.23,5.96],[10.36,3.76]]){
        for(const [dy,dz,t,H] of [[0,0,wood,.76],[0,.09,red,.63],[0,.14,0x123849,.419]]){
          const z=-12.76+dz;
          box(mid*s,2.06+dy,z,w,H,.12,t);
          for(const k of sides)part('pipe',mid*s+k*w/2,2.06,z,H/2,.135,H/2,t,PI/2,0,0);
        }
        for(const k of [-.405,0,.405]){
          box((mid+w*k)*s,2.06,-12.48,.105,.42,.123,brass);
          box((mid+w*k)*s,2.06,-12.41,.04,.41,.04,cream);
        }
        box(mid*s,1.815,-12.5,w,.05,.14,0xffac50);
      }
      const z=wallZ;
      box(s*10,.34,z,16.89,1.92,.47,0xf1c387);
      box(s*10,1.34,z,16.94,.17,.65,red);
      box(s*10,1.46,z,17,.095,.71,0xffdf91);
      box(s*10,-.09,z,16.94,.18,.55,brass);
      for(let n=0;n<3;n++){
        const start=1.92+n*5.42;
        for(let j=0;j<6;j++){
          const inset=j===0||j===5?.15:0,step=(4.93-2*inset)/12;
          for(let i=0;i<12+(j%2);i++){
            const first=(j%2)&&!i,last=(j%2)&&i===12;
            const w=(first||last?step/2:step);
            const u=Math.max(0,i-(j%2)*.5)*step;
            box(s*(start+inset+u+w/2),.134+j*.18,z+.247,w-.012,.168,.034,pick([0xae4632,0xc25332,0xb3432a,0xc25634]));
          }
        }
      }
      box(s*1.58,1.32,-11.68,.23,3.62,.82,red);
      box(s*1.48,1.38,-11.22,.073,3.38,.12,brass);
      box(s*1.29,1.24,-11.52,.27,3.38,.56,cream);
      box(s*1.29,1.79,-11.20,.14,1.98,.07,brass);
      for(const h of [.58,2.78])oval(s*1.29,h,-11.13,.077,.077,.062,0xffcf69);
      box(s*.492,1.01,-11.62,.969,1.89,.39,0x134152);
      for(let j=0;j<5;j++)box(s*(.1+.187*j),1.27,-11.41,.17,1.95,.065,0x205965);
    }
    box(0,1.55,-12.24,3.23,3.36,1.53,0xffe1ab);
    oval(0,1.91,-11.47,1.02,1.04,.12,jade);
    arch(0,1.89,-11.334,1.073,.118,wood);
    arch(0,1.89,-11.237,1.00,.063,redHi);
    box(0,.885,-11.3,1.73,1.66,.124,wood);
    inscription(1.56,1.56,0,.885,-11.226,'武','#ba3229','#ffe6b7',true);
    thatch(0,-12.33,3.25,2.27,1.83,1.19,.16);
    for(const s of [-1,1])box(s*4.6,4.49,-12.96,.28,2.42,.49,wood);
    box(0,5.43,-12.63,10.26,1.97,.41,wood);
    box(0,5.43,-12.38,10.08,1.84,.22,0xad3526);
    box(0,5.43,-12.24,9.86,1.61,.104,brass);
    inscription(9.71,1.5,0,5.43,-12.176,'天下一武道会','#2c2023','#ffebc6');
    box(0,6.39,-15.97,4.13,2.66,2.81,0x7f2e22);
    box(0,6.91,-14.51,3.77,1.52,.17,jade);
    guardian(0,6.91,-14.31,.78);
    thatch(0,-15.97,7.72,2.53,2.13,.91,1.58);
    parasol(-6.89,-10.37,1.08);parasol(7.96,-10.43,1.03);
  }
  hall();
  finishFaces();
  // A circular skyline: distant mountains have multiple sloping rock strata.
  function mountains(radius,base,tint){
    const count=216,rows=[0,.22,.48,.76,1],grid=[];
    for(let i=0;i<count;i++){
      const a=i*tau/count,peak=base+3*sin(9*a+.38)+1.48*sin(17*a)+1.2*cos(29*a)+range(-1,1);
      const spine=range(-1.25,1.25);
      grid.push(rows.map((v,j)=>{
        const d=radius+spine+v*9+range(-1,1.1),u=a+.022*sin(j*1.5+i*.21);
        return [d*sin(u),-3+v*(peak+3)+range(-.6,.6),-d*cos(u)];
      }));
    }
    grid.forEach((col,i)=>{
      const next=grid[(i+1)%count];
      for(let j=0;j<4;j++){
        const t=pick(tint[j]);
        tri(col[j],next[j],col[j+1],t,.88);
        tri(col[j+1],next[j],next[j+1],t);
      }
    });
  }
  mountains(36,11.2,[[0x19695c,0x33654b],[0x568444,0x6d9649],[0x916445,0xb58859],[0xaf7652,0xcc9461]]);
  mountains(46,14.1,[[0x488e88],[0x649c9e],[0x675c8c],[0x878ab1]]);
  finishFaces(false);
  for(let i=0;i<17;i++){
    const a=rand()*tau;
    for(let j=0;j<7;j++)oval(49*sin(a)+range(-4,4),range(13,15),49*cos(a),range(2,4),range(.65,2.3),3,0xfffefe);
  }
  // Round towers and recessed horizontal glass bands beyond the venue.
  function tower(x,z,r,h){
    part('round',x,h/2-1,z,r,h,r,0xffedd8);
    for(let j=2;j<h-1;j+=1.05){
      part('round',x,j,z,r+.013,.48,r+.013,0x2484ae);
      part('round',x,j+.18,z,r+.029,.068,r+.029,0x6de2ff);
      part('round',x,j+.31,z,r+.12,.12,r+.12,white);
    }
    part('round',x,h-.98,z,r+.14,.26,r+.14,0xf8f0da);
    part('round',x,h-.68,z,r*.68,.41,r*.68,jade);
    oval(x,h-.5,z,r*.63,.61,r*.63,white);
    rod([x,h,z],[x,h+1.16,z],.044,wood);
  }
  for(const p of [[16.4,-24,2,9.4],[21,-26,1.45,7.3],[-20,-26,1.7,8.6],[-27,-17,1.23,8.9],[24,25,2.7,8.5],[-21,24,1.56,9.2],[7,29,2.2,10.3]])tower(...p);
  // Layered foliage: trunks, branch forks, lobed crowns and light-catching tips.
  function tree(x,z,h,detailed){
    const base=-.53;
    rod([x,base,z],[x,h*.63,z],h*.052,0x664039,'taper');
    for(let j=0;j<5;j++){
      const a=j*2.4;
      rod([x,.22*h,z],[x+.205*h*cos(a),h*.57,z+.205*h*sin(a)],.029*h,0x60372d,'taper');
    }
    const n=detailed?28:9;
    for(let j=0;j<n;j++){
      const a=j*2.4,dy=(j+.5)/n,d=h*(.24-.15*dy)*range(.65,1);
      const X=x+cos(a)*d,Y=h*(.43+.43*dy),Z=z+sin(a)*d;
      const g=dy<.28?[0x135143,0x186344]:dy<.64?[0x16803a,0x339637]:[0x56ab33,0x6ab731];
      const b=h*range(.124,.19);
      part('cluster',X,Y,Z,b,b*1.1,b,pick(g),rand(),a,0);
      if(detailed)for(let k=0;k<28;k++){
        const u=rand()*tau;
        part('leaf',X+b*.99*cos(u),Y+b*range(-.39,.88),Z+b*.99*sin(u),.14,.082,.163,
          pick(k%3?g:[0x8dc22b,0x589e35,0x4a9e2b]),rand(),u,rand());
      }
    }
  }
  for(const s of sides){
    for(const [x,h] of [[16.9,4.4],[18.35,4.75]])tree(x*s,-12.97,h,true);
    for(let i=0;i<34;i++)tree(s*range(28,32),range(-23,24),range(5.2,8.5),false);
  }
  for(let i=0;i<58;i++)tree(range(-26,26),pick([-23,25])+rand()*3,range(3,7.8),false);
  // Segmented fabric with a curved spine and colour stripes that continue around the folds.
  for(const s of sides)for(let i=0;i<3;i++){
    const x=s*(11.72+i*1.39),z=-11.04+i*.29,h=6.15-.32*i;
    rod([x,-.3,z],[x,h,z],.045,brass);
    oval(x,h,z,.105,.13,.105,gold);
    const flag=(u,v)=>[x+s*(.033+u*1.51*sin(PI*v*.89)+1.75*v*v+.23*sin(5*v)),h-4.87*v+.6*u*sin(PI*v),z+sin(8*v+u*2)*.25];
    for(let j=0;j<26;j++)for(let l=0;l<4;l++){
      const v=j/26,b=v+1/26,u=l/4;
      quad(flag(u,v),flag(u+.25,v),flag(u+.25,b),flag(u,b),[0xf24094,0xffc122,0x864bd9][i],l===0?.72:1);
    }
  }
  finishFaces();
  // Three stepped spectator banks with walkways, tunnels and a continuous stone parapet.
  function bleachers(angle,span,distance){
    const X=cos(angle),Z=sin(angle);
    const pos=(u,y,v)=>[X*u+Z*(distance+v),y,Z*u-X*(distance+v)];
    const beam=(u,y,v,w,h,d,t)=>box(...pos(u,y,v),w,h,d,t,0,-angle,0);
    // Extend the upper tiers past the corner aisle. The front parapets
    // still meet at their original endpoints, clear of the entrance.
    const widthAt=v=>span+2*Math.max(0,v-.75);
    const backWidth=widthAt(7);
    beam(0,.17,0,span,1.5,.52,red);beam(0,.94,0,span,.16,.68,cream);
    beam(0,1.07,0,span,.13,.74,brass);
    for(let j=-span/2;j<=span/2;j+=2)beam(j,.24,-.27,.16,1.48,.21,cream);
    for(let i=0;i<12;i++){
      const d=.6+i*.54,y=.87+i*.32;
      const width=widthAt(d);
      beam(0,y-.34,d,width,.68,.575,0x507b96);
      beam(0,y-.045,d-.27,width,.071,.045,0x8cb4c4);
      for(let j=-span/2+.23-Math.floor((width-span)/.818)*.409;j<width/2;j+=.409){
        const aisle=Math.abs(j-6*Math.round(j/6));
        if(aisle<.62||rand()<.026)continue;
        const x=j+rand()*.053,dy=y+rand()*.083;
        const shirt=pick([0x2278b8,0xd7414d,0xffb638,0x17b39e,0xffefd8,0x8061ab,0xe96c2b]);
        const skin=pick([0xffd59c,0xf4b578,0xc98058]);
        part('leaf',...pos(x,dy+.158,d),.193,.227,.192,shirt);
        part('leaf',...pos(x,dy+.386,d),.119,.144,.118,skin);
        part('leaf',...pos(x,dy+.466,d),.136,.084,.14,pick([0x342638,0x673724,0x302133,0x6e4e44,0xffac29]));
        if(rand()<.24)rod(pos(x,dy+.22,d),pos(x+.17,dy+.65,d-.1),.042,skin);
      }
    }
    beam(0,4.18,7.09,backWidth,1.67,.33,jade);
    beam(0,5.07,7.09,backWidth,.23,.57,cream);
    beam(0,5.26,7.03,backWidth,.16,.68,red);
    for(let j=-backWidth/2+.4;j<backWidth/2;j+=2.8){
      beam(j,5.64,7,.076,.9,.076,gold);
      beam(j,5.87,7,.65,.38,.06,pick([0x1d8cb1,redHi,gold,0x26a87d]));
    }
    for(let j=-4;j<=4;j++){
      if(Math.abs(j*4)>span*.5)continue;
      rod(pos(j*4,.35,-.26),pos(j*4,.35,-.34),.415,gold);
      // Decorative studs are repeated all the way around the perimeter.
      oval(...pos(j*4,.35,-.335),.24,.24,.24,wood);
    }
    for(let i=-1;i<=1;i++){
      beam(i*6,3.66,4.92,1.6,1.6,1.4,jade);
      beam(i*6,3.66,4.18,1.25,1.46,.09,ink);
      beam(i*6,4.52,4.71,1.98,.19,1.39,0x75aac3);
    }
  }
  for(const s of sides)bleachers(s*PI/2,24,17.7);
  bleachers(PI,35.65,12.24);
  for(const s of sides){
    box(s*17.7,.31,12.12,.87,1.88,.88,cream);
    box(s*17.7,1.35,12.12,1,.19,1,red);
    tree(19.81*s,14.17,5.97,false);
  }
  function stone(c,w,h){
    const poly=(fill,...points)=>{
      c.fillStyle=fill;c.beginPath();c.moveTo(...points[0]);
      for(const p of points.slice(1))c.lineTo(...p);
      c.closePath();c.fill();
    };
    c.fillStyle='#334654';c.fillRect(0,0,w,h);
    const s=128;
    for(let y=0;y<h;y+=s)for(let x=0;x<w;x+=s){
      c.save();c.translate(x,y);
      c.fillStyle=pick(['#a0babb','#adc4c3','#abc2c4','#96b4b6','#a9bebe','#9ebbbd']);
      c.fillRect(1,1,126,126);
      poly('#d9e6da',[1,1],[127,1],[122,5],[6,5],[4,119],[1,126]);
      poly('#607b83',[127,2],[127,127],[2,127],[7,123],[123,122]);
      for(let j=0;j<55;j++){
        const a=7+rand()*104,b=9+rand()*106,d=3+rand()*10;
        poly(j%2?'#547d8912':'#ffffed35',[a,b],[a+d*.5,b-2],[a+d,b],[a+3,b+2]);
      }
      if(rand()<.26){
        c.save();c.translate(64,64);c.rotate(Math.floor(rand()*4)*PI/2);c.translate(-64,-64);
        const x=20+rand()*60;
        poly('#587180',[x-5,1],[x+5,1],[x+1,7],[x+11,13],[x+7,21],[x+18,31],[x+5,21],[x+9,14],[x-2,7]);
        c.restore();
      }
      c.restore();
    }
    const shade=c.createRadialGradient(w*.46,h*.31,80,w*.46,h*.31,w*.62);
    shade.addColorStop(0,'rgba(255,250,209,.17)');shade.addColorStop(.58,'rgba(97,165,187,.12)');
    shade.addColorStop(1,'rgba(42,84,134,.40)');c.fillStyle=shade;c.fillRect(0,0,w,h);
    for(const [line,d] of [['#435d71',0],['#fffde7',5],['#657e86',16]]){
      c.strokeStyle=line;c.lineWidth=d===5?12:4;c.strokeRect(d,d,w-2*d,h-2*d);
    }
  }
  // Individual stone slabs share one painted, mipmapped material.
  // Leave the pit open under the tiles; perimeter strips carry the apron.
  for(const s of sides){
    box(0,-.72,s*28.25,94,.29,37.5,0x69ae36);
    box(29.5*s,-.72,0,35,.29,19,0x69ae36);
    box(0,-.325,9.46*s,24,.64,.08,0x41586b);
    box(11.96*s,-.325,0,.08,.64,19,0x41586b);
  }
  for(const s of sides){
    box(0,-.134,s*9.54,24.16,.22,.13,0xe8d8b5);
    box(s*12.04,-.134,0,.12,.22,19,0xe8d8b5);
    box(s*12.8,-.51,0,1.45,.13,20,0xf2be81);
    for(let i=0;i<24;i++)box(i-11.5,-.38,s*9.52,.977,.30,.04,0x76808a);
  }
  // Solid plinth to the ground, with the lowest tread level with the ring.
  for(let i=0;i<5;i++){
    const top=.009+i*.051;
    box(0,(top-.58)/2,-9.703-i*.402,2.88,.58+top,.408,0xe6c69c);
    box(0,top,-9.703-i*.402,2.95,.026,.414,0xffe6be);
  }
  for(let i=0;i<92;i++){
    const s=pick(sides),x=s*range(13.65,17.1),z=range(-11.9,11.9);
    part('leaf',x,-.48,z,.21,.16,.18,pick([0x409431,0x77b536,0x86bd4d]));
  }
  const floorMap=texture(3072,2432,stone);
  const floor=model(new T.PlaneGeometry(24,19),new T.MeshLambertMaterial({map:floorMap}),0,0,0,false);
  floor.rotation.x=-PI/2;
  const fracture=makeRingBreak(T,scene,floor,renderer,damage);
  flush();
  renderer.shadowMap.needsUpdate=true;
  // Reuse the last depth-tested render when only the 2D skeleton advances.
  let last='';
  renderer.domElement.addEventListener('webglcontextrestored',()=>{
    last='';renderer.shadowMap.needsUpdate=true;
    document.getElementById('yaw')?.dispatchEvent(new Event('input'));
  });
  return {
    scene, camera:cam, renderer,
    view(mode,degrees,breakFrame,positions,dynamic=false){
      const key=mode+'/'+degrees+'/'+breakFrame;
      if(dynamic||last!==key){
        fracture(breakFrame);
        const angle=degrees*PI/180,close=mode==='hall',pit=mode==='pit';
        const focus=mode==='court',stands=mode==='stands';
        // The fight camera stays level around the ring. Only the dedicated
        // inspection views use a steeper pitch.
        const pitch=(focus?14:stands?13.6:pit?39:close?8.5:16)*PI/180;
        cam.fov=focus?44:stands?32.5:pit?31:close?23.6:32.5;
        const offset=focus?-208:stands?-224:pit?0:close?-173:-168;
        let D=focus?5.6:stands?6.1:pit?14.6:close?21.8:20.4;
        // During orbit, keep the nearest feet inside the frame. Reserve
        // space for both clones even before they appear to avoid a zoom cut.
        if(focus||stands){
          const focal=200/Math.tan(cam.fov*PI/360);
          for(const [x,z] of positions){
            const front=x*sin(angle)+z*cos(angle);
            const side=x*cos(angle)-z*sin(angle);
            D=Math.max(D,front*cos(pitch)+focal*Math.max(
              front*sin(pitch)/(180+offset/2),(Math.abs(side)+.48)/470));
          }
        }
        const radius=D*cos(pitch);
        const [cx,cz]=pit?fracture.focus:[0,0];
        cam.position.set(cx+radius*sin(angle),D*sin(pitch),cz+radius*cos(angle));
        // Keep the camera-side wall completely out of the frustum. The
        // shallow camera sees more floor and needs the longer foreground.
        // Allow the lowest view ray to reach the ground, even when the
        // viewport is shifted upward to show the crest of the hall.
        const bottomSlope=(1+2*offset/800)*Math.tan(cam.fov*PI/360);
        const groundDepth=D*sin(pitch)/(sin(pitch)+bottomSlope*cos(pitch));
        cam.near=(focus||stands)?.5:pit?4:groundDepth-.55;
        cam.lookAt(cx,0,cz);
        cam.setViewOffset(1920,800,0,offset,1920,800);cam.updateMatrixWorld();
        if(damage?.direct)damage.direct(cam,sun);
        if(damage?.render)damage.render(scene,cam);else renderer.render(scene,cam);last=key;
      }
      return renderer.domElement;
    },
    project(x,z,sun=false){
      const point=new T.Vector3(x+(sun?.83:0),0,z-(sun?.74:0));
      const depth=-point.clone().applyMatrix4(cam.matrixWorldInverse).z;
      const q=point.project(cam);
      // Scale the billboard from the same focal length as the floor.
      const scale=200*cam.projectionMatrix.elements[5]/(depth*100);
      return [480*(1+q.x),200*(1-q.y),scale];
    }
  };
}
