/* Project-owned meteor spell: clipped 3D Voronoi rock, flight and ballistic debris. */
(() => {
  'use strict';
  const params=new URLSearchParams(location.search);
  if(params.get('spell')==='planet'||params.has('scale')||params.get('approach')==='right')return;
  const clamp=x=>Math.max(0,Math.min(1,x));
  const smooth=(a,b,x)=>{const t=clamp((x-a)/(b-a));return t*t*(3-2*t);};
  const rnd=i=>{const x=Math.sin(i*127.1+47.13)*43758.5453;return x-Math.floor(x);};
  const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
  const sub=(a,b)=>a.map((x,i)=>x-b[i]);
  const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const unit=p=>{const n=Math.hypot(...p);return p.map(x=>x/n);};
  const mean=p=>p[0].map((_,j)=>p.reduce((s,v)=>s+v[j],0)/p.length);
  const rotate=(p,a)=>[p[0]*Math.cos(a)+p[2]*Math.sin(a),p[1],p[2]*Math.cos(a)-p[0]*Math.sin(a)];

  // Sutherland-Hodgman clipping retains polygonal faces and makes closed caps.
  // Each Voronoi cell occupies the same parent solid until physical separation.
  function clip(poly,n,d,inside){
    const faces=[],cut=[];
    for(const face of poly){
      const p=face.p,q=[];
      for(let j=0;j<p.length;j++){
        const a=p[j],b=p[(j+1)%p.length],da=dot(n,a)-d,db=dot(n,b)-d;
        if(da<=1e-7)q.push(a);
        if((da<0)!==(db<0)){
          const t=da/(da-db),v=a.map((x,k)=>x+(b[k]-x)*t);q.push(v);cut.push(v);
        }
      }
      if(q.length>=3)faces.push({...face,p:q});
    }
    const unique=[];
    for(const p of cut)if(!unique.some(q=>Math.hypot(...sub(p,q))<1e-6))unique.push(p);
    if(unique.length>=3){
      const center=mean(unique),u=unit(cross(n,Math.abs(n[1])<.8?[0,1,0]:[1,0,0])),v=cross(n,u);
      unique.sort((a,b)=>Math.atan2(dot(sub(a,center),v),dot(sub(a,center),u))-Math.atan2(dot(sub(b,center),v),dot(sub(b,center),u)));
      faces.push({p:unique,n,inside});
    }
    return faces;
  }
  function rockMesh(radius){
    let outer=[];
    for(let axis=0;axis<3;axis++)for(const sign of [-1,1]){
      const n=[0,0,0];n[axis]=sign;
      const u=unit(cross(n,axis===1?[1,0,0]:[0,1,0])),v=cross(n,u);
      outer.push({n,inside:0,p:[[-1,-1],[1,-1],[1,1],[-1,1]].map(([a,b])=>n.map((x,i)=>1.3*(x+a*u[i]+b*v[i])))});
    }
    for(let i=0;i<58;i++){
      const y=1.-2.*(i+.5)/58,a=i*2.399963,r=Math.sqrt(1-y*y),n=[Math.cos(a)*r,y,Math.sin(a)*r];
      outer=clip(outer,n,.79+.24*rnd(i+91),0);
    }
    const sites=Array.from({length:90},(_,i)=>{
      const y=i<54?1.-2.*(i+.5)/54:2*rnd(i+9)-1,a=i*2.399963,r=i<54?.73:.51*Math.cbrt(rnd(i+34));
      return [Math.cos(a)*Math.sqrt(1-y*y)*r,y*r,Math.sin(a)*Math.sqrt(1-y*y)*r];
    });
    const shape=p=>p.map((x,i)=>x*radius*[1,.94,.91][i]);
    const boundary=outer.flatMap(f=>f.p).map(shape),lowest=Math.max(...boundary.map(p=>p[1]));
    const support=mean(boundary.filter(p=>p[1]>lowest-.01));
    const data=[];let count=0;
    for(const [id,site] of sites.entries()){
      let cell=outer;
      for(const [j,other] of sites.entries())if(j!==id){
        const diff=sub(other,site),length=Math.hypot(...diff);
        cell=clip(cell,diff.map(x=>x/length),(dot(other,other)-dot(site,site))/(2*length),1);
      }
      if(!cell.length)continue;
      const vertices=cell.flatMap(f=>f.p).map(shape),pivot=mean(vertices),bound=Math.max(...vertices.map(p=>Math.hypot(...sub(p,pivot))));
      for(const face of cell){
        const normal=unit(face.n.map((x,i)=>x/[1,.94,.91][i])),center=shape(mean(face.p));
        for(let j=0;j<face.p.length;j++)for(const p of [center,shape(face.p[j]),shape(face.p[(j+1)%face.p.length])]){
          data.push(...p,...normal,...pivot,rnd(id+71),face.inside,bound);
        }
      }
      count++;
    }
    let volume=0,solidVolume=0;
    for(let i=0;i<data.length;i+=36)volume+=dot(data.slice(i,i+3),cross(data.slice(i+12,i+15),data.slice(i+24,i+27)))/6;
    for(const face of outer){const p=face.p.map(shape);for(let i=1;i<p.length-1;i++)solidVolume+=dot(p[0],cross(p[i],p[i+1]))/6;}
    return {data:new Float32Array(data),support,pieces:count,volume,solidVolume};
  }
  // Position and first ground contact follow a ballistic cast, independently of
  // the replay controls. A later game adapter can supply its own launch inputs.
  function solveGroundImpact({origin,velocity,gravity=300,support,ground=318}){
    const gap=ground-support-origin[1],vy=velocity[1];
    const contact=gap<=0?0:gravity>0?(-vy+Math.sqrt(vy*vy+2*gravity*gap))/gravity:vy>0?gap/vy:Infinity;
    return {contact,origin:[...origin],initialVelocity:[...velocity],gravity,
      position(t){return origin.map((x,i)=>x+velocity[i]*t+(i===1?.5*gravity*t*t:0));},
      velocity(t){return velocity.map((v,i)=>v+(i===1?gravity*t:0));}};
  }
  const radius=185,ground=318,impactTurn=.41;
  const mesh=rockMesh(radius),support=rotate(mesh.support,impactTurn);
  const impactCenter=[520,ground-support[1],90];
  const flight=solveGroundImpact({origin:[520,impactCenter[1]-722.5,90],velocity:[0,170,0],support:support[1],ground});
  const contact=flight.contact,duration=contact+3.7;
  const collision=impactCenter.map((x,i)=>x+support[i]);
  const layout={casterX:245,targetX:749,ground};
  const propagation=1050,arrivals=[layout.casterX,layout.targetX].map(x=>contact+Math.hypot(x-collision[0],collision[2])/propagation);
  function bodyAt(t){
    const remaining=Math.max(0,contact-t),age=Math.max(0,t-contact);
    const center=flight.position(Math.min(t,contact));center[1]+=24*(1-Math.exp(-age/.06));
    return {center,turn:impactTurn-.25*remaining,velocity:flight.velocity(Math.min(t,contact))};
  }
  const shots=[{time:0,kind:'wide',label:'远景 · 火陨穿云'},{time:.92,kind:'arena',label:'场内 · 陨石触地崩裂'}];
  const shotAt=t=>t<shots[1].time?shots[0]:shots[1];
  const noise=`
    float hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+1.),f.x),f.y),f.z);}
    float fbm(vec3 p){return noise3(p)*.53+noise3(p*2.03)*.27+noise3(p*4.13)*.13+noise3(p*8.3)*.07;}
    vec3 turnY(vec3 p,float a){return vec3(p.x*cos(a)+p.z*sin(a),p.y,p.z*cos(a)-p.x*sin(a));}
    vec3 spin(vec3 p,vec3 axis,float a){return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));}
  `;
  const lightShader=`
    vec3 spiritGroundImpulse(vec2 q,float age){float d=length(q);
      float flash=smoothstep(0.,.016,age)*(1.-smoothstep(.09,.33,age));
      return vec3(.65,.28,.06)*exp(-d*d/160000.)*flash;}
    vec3 spiritImpactFlash(vec3 q,float age,float strength){return vec3(0.);}
  `;
  function pose(t,i){return t>=arrivals[i]&&t<arrivals[i]+.42?'hurt':'idle';}
  function sample(t,scene){
    const age=t-contact,flash=smooth(0,.018,age)*(1-smooth(.08,.30,age));
    const recoil=i=>Math.sin(Math.PI*clamp((t-arrivals[i])/.35));
    const shake=smooth(0,.02,age)*(1-smooth(.10,.70,age));
    return {clock:t,scene,casterPose:pose(t,0),targetPose:pose(t,1),
      casterOffset:-recoil(0)*13,targetX:scene.targetX+recoil(1)*17,
      characterLight:1+flash*.65+recoil(0)*.25,targetLight:1+flash*.65+recoil(1)*.25,
      lightTint:[1+flash*.08,1,1-flash*.09],ambience:1-.21*smooth(.10,.9,t)*(1-smooth(contact+.4,contact+1.5,t))+flash*.38,
      depthFloorFar:950,cameraOffset:[Math.sin(age*57)*4.5*shake,Math.sin(age*73+1)*6*shake],impactAge:age,ball:{x:collision[0]}};
  }
  function camera(name,height){
    const wide=name==='wide',full=name==='full';
    const look=wide?[520,-300,90]:full?[520,-180,90]:[520,90,90];
    const distance=wide?1950:full?1800:1160,yaw=name==='side'?0:wide?.12:.48,pitch=wide?.03:name==='side'?.07:.45;
    const back=[Math.sin(yaw)*Math.cos(pitch),-Math.sin(pitch),-Math.cos(yaw)*Math.cos(pitch)],eye=look.map((x,i)=>x+back[i]*distance);
    const right=unit(cross([0,-1,0],back)),up=cross(back,right),view=[right[0],up[0],back[0],0,right[1],up[1],back[1],0,right[2],up[2],back[2],0,-dot(right,eye),-dot(up,eye),-dot(back,eye),1];
    const f=1/Math.tan(.35),near=20,far=8000,proj=[f*height/960,0,0,0,0,f,0,0,0,0,-(far+near)/(far-near),-1,0,0,-2*far*near/(far-near),0];
    const matrix=new Float32Array(16);
    for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let i=0;i<4;i++)matrix[c*4+r]+=proj[i*4+r]*view[c*4+i];
    return {matrix,eye,right};
  }
  function studyStage(gl,program,scene,height,wide){
    const blank=gl.createVertexArray();
    const sky=program(gl,`#version 300 es
      out vec2 uv;void main(){uv=vec2((gl_VertexID<<1)&2,gl_VertexID&2);gl_Position=vec4(uv*2.-1.,.99,1.);}`,
      `#version 300 es
      precision highp float;in vec2 uv;uniform float clock;out vec4 O;${noise}
      void main(){float cloud=fbm(vec3(uv*vec2(5.,3.),clock*.04));
        vec3 sky=mix(vec3(.04,.075,.10),vec3(.15,.17,.18),pow(cloud,1.3));
        O=vec4(sky+vec3(.045,.012,.002)*exp(-pow((uv.x-.5)*3.,2.)),1.);}`);
    const skyTime=gl.getUniformLocation(sky,'clock');
    const grid=program(gl,`#version 300 es
      uniform mat4 vp;out vec3 world;
      void main(){const vec2 q[6]=vec2[6](vec2(-1600,-900),vec2(2600,-900),vec2(2600,2200),vec2(-1600,-900),vec2(2600,2200),vec2(-1600,2200));
        world=vec3(q[gl_VertexID].x,319.,q[gl_VertexID].y);gl_Position=vp*vec4(world,1.);}`,
      `#version 300 es
      precision highp float;in vec3 world;out vec4 O;
      void main(){vec2 q=world.xz/40.,line=abs(fract(q-.5)-.5)/fwidth(q);float grid=1.-min(min(line.x,line.y),1.);
        O=vec4(vec3(.08,.10,.12)+.06*grid,1.);}`);
    const gridVp=gl.getUniformLocation(grid,'vp');
    const sprite=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 base,right;out vec2 uv;
      void main(){const vec2 q[6]=vec2[6](vec2(0,0),vec2(1,0),vec2(1,1),vec2(0,0),vec2(1,1),vec2(0,1));
        uv=q[gl_VertexID];gl_Position=vp*vec4(base+right*(uv.x-.5)*151.2+vec3(0,(uv.y-1.)*151.2,0),1.);}`,
      `#version 300 es
      precision highp float;uniform sampler2D art;uniform bool mirrored;in vec2 uv;out vec4 O;
      void main(){vec4 c=texture(art,vec2(mirrored?1.-uv.x:uv.x,uv.y));if(c.a<.05)discard;O=vec4(c.rgb*c.a,c.a);}`);
    const su=Object.fromEntries(['vp','base','right','art','mirrored'].map(n=>[n,gl.getUniformLocation(sprite,n)])),textures=new WeakMap();
    const stage={study:true};
    stage.draw=(t,view)=>{
      Object.assign(stage,camera(wide?'wide':view.camera,height),{clock:t,scene});
      gl.bindVertexArray(blank);gl.disable(gl.DEPTH_TEST);gl.depthMask(false);gl.useProgram(sky);gl.uniform1f(skyTime,t);gl.drawArrays(gl.TRIANGLES,0,3);
      gl.enable(gl.DEPTH_TEST);gl.depthMask(true);
      if(wide)return;
      gl.useProgram(grid);gl.uniformMatrix4fv(gridVp,false,stage.matrix);gl.drawArrays(gl.TRIANGLES,0,6);
      gl.useProgram(sprite);gl.uniformMatrix4fv(su.vp,false,stage.matrix);gl.uniform3fv(su.right,stage.right);gl.uniform1i(su.art,0);
      gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
      for(const [i,role,x] of [[0,'caster',layout.casterX],[1,'target',layout.targetX]]){
        const image=scene.fighterFrame(role,pose(t,i));let tex=textures.get(image);
        if(!tex){tex=gl.createTexture();textures.set(image,tex);gl.bindTexture(gl.TEXTURE_2D,tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);}
        gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,tex);gl.uniform3f(su.base,x,ground,0);gl.uniform1i(su.mirrored,i);gl.drawArrays(gl.TRIANGLES,0,6);
      }
    };
    return stage;
  }
  function effects(gl,program){
    const rock=program(gl,`#version 300 es
      precision highp float;layout(location=0)in vec3 point;layout(location=1)in vec3 normal;layout(location=2)in vec3 pivot;
      layout(location=3)in float seed;layout(location=4)in float interior;layout(location=5)in float bound;
      uniform mat4 vp;uniform vec3 center;uniform float age,turn;out vec3 world,N,local;out float inside,life,alpha;${noise}
      void main(){
        vec3 surface=turnY(pivot,${impactTurn});float born=.018+length(surface-vec3(${support.join(',')}))/1450.;
        life=max(0.,age-born);vec3 axis=normalize(vec3(.25+seed,.8-seed,.45));float angle=life*(.75+seed*2.1);
        vec3 p=spin(point-pivot,axis,angle);
        vec3 parent=turnY(pivot,turn),piece=turnY(p,turn);
        vec3 base=center+parent;
        if(age>=0.)base=vec3(${impactCenter.join(',')})+parent+vec3(0,24.*(1.-exp(-min(age,born)/.06)),0);
        vec3 direction=normalize(surface-vec3(${support.join(',')})+vec3(sin(seed*55.)*42.,-60.,cos(seed*83.)*42.));
        vec2 lateral=normalize(direction.xz+vec2(sin(seed*53.),cos(seed*71.))*.08);
        vec3 velocity=vec3(lateral.x*(330.+seed*680.),-50.-(1.-seed)*300.+180.*smoothstep(.5,.9,seed),lateral.y*(110.+seed*200.));
        vec3 travel=velocity*life;travel.y+=290.*life*life;
        float bottom=318.-bound*.72,first=(-velocity.y+sqrt(velocity.y*velocity.y+1160.*max(0.,bottom-base.y)))/580.;
        if(life>first){float after=life-first;travel.xz=velocity.xz*(first+(1.-exp(-after*4.))*.25);
          travel.y=bottom-base.y-abs(velocity.y+580.*first)*.24*after+290.*after*after;
          travel.y=min(travel.y,bottom-base.y);}
        world=base+piece+travel;N=turnY(spin(normal,axis,angle),turn);local=point;
        inside=interior;alpha=1.-smoothstep(1.15+seed*.45,2.40+seed*.75,age);
        gl_Position=vp*vec4(world,1.);
      }`, `#version 300 es
      precision highp float;uniform vec3 eye;uniform float age,clock;in vec3 world,N,local;in float inside,life,alpha;out vec4 O;${noise}
      void main(){if(alpha<.004)discard;
        float fine=fbm(local*.13),crust=fbm(local*.024),molten=smoothstep(.52,.73,crust+fine*.10);
        vec3 n=normalize(N),dx=dFdx(world),dy=dFdy(world);
        vec3 gradient=cross(dy,n)*dFdx(fine)+cross(n,dx)*dFdy(fine);
        n=normalize(n-gradient*(2.0/(abs(dot(dx,cross(dy,n)))+.001)));
        float light=.30+.70*max(0.,dot(n,normalize(vec3(-.45,-.65,-.7))));
        float heat=age<0.?1.:exp(-life*.9)*(1.-smoothstep(1.4,2.8,age));
        vec3 stone=mix(vec3(.14,.105,.078),vec3(.40,.25,.17),crust)*(.65+.55*fine)*light;
        float fresh=inside*smoothstep(0.,.055,life),rim=pow(1.-abs(dot(n,normalize(eye-world))),3.);
        vec3 hot=mix(vec3(.7,.12,.015),vec3(1.75,.48,.045),fine);
        vec3 color=stone+hot*heat*(molten*.55+fresh*(.23+.60*fine)+rim*.15);
        float dissolve=smoothstep(0.,.10,alpha-fbm(local*.07)*.40);
        O=vec4(color*dissolve,dissolve);
      }`);
    const rockVao=gl.createVertexArray();gl.bindVertexArray(rockVao);gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());gl.bufferData(gl.ARRAY_BUFFER,mesh.data,gl.STATIC_DRAW);
    for(const [i,n,offset] of [[0,3,0],[1,3,12],[2,3,24],[3,1,36],[4,1,40],[5,1,44]]){gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,n,gl.FLOAT,false,48,offset);}
    const ru=Object.fromEntries(['vp','center','age','turn','clock','eye'].map(n=>[n,gl.getUniformLocation(rock,n)]));
    const tail=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 eye;uniform float clock,age;out vec2 uv;out float life;flat out float seed;${noise}
      void main(){const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[gl_VertexID];float id=float(gl_InstanceID);seed=fract(sin(id*127.1+7.)*43758.5453);
        float t=mod(clock+seed*.9,.9),born=clock-t;
        float a=id*2.399963,y=.12+.78*fract(sin(id*39.7)*8943.217);
        vec3 direction=vec3(cos(a)*sqrt(1.-y*y),y,sin(a)*sqrt(1.-y*y));
        vec3 source=vec3(${flight.origin.join(',')})+vec3(${flight.initialVelocity.join(',')})*born+vec3(0.,.5*${flight.gravity.toFixed(1)}*born*born,0.);
        vec3 base=source+direction*180.+vec3(sin(a*1.7)*45.*t,-(300.+seed*400.)*t,cos(a*1.3)*45.*t);
        float size=(32.+seed*55.)*(.25+smoothstep(0.,.13,t))*(1.-t*.48);
        vec3 facing=normalize(eye-base),right=normalize(cross(vec3(0,1,0),facing)),up=cross(facing,right);
        life=smoothstep(0.,.04,t)*(1.-smoothstep(.45,.9,t))*(1.-smoothstep(${contact-.02},${contact+.015},born));
        gl_Position=vp*vec4(base+right*uv.x*size+up*uv.y*size*(1.+t*.8),1.);
      }`, `#version 300 es
      precision highp float;uniform float age,clock;in vec2 uv;in float life;flat in float seed;out vec4 O;${noise}
      void main(){float flow=fbm(vec3(uv*3.6+seed*8.,clock*1.8));
        float d=length(uv*vec2(1.,.90))+.4*(flow-.5);
        float alpha=(1.-smoothstep(.25,.98,d))*life*.56;
        vec3 color=mix(vec3(1.2,.115,.008),vec3(2.9,1.0,.17),flow);
        O=vec4(color*alpha,alpha);
      }`);
    const plume=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 eye;uniform float age;out vec2 uv;out float life;flat out float seed,dust;out vec3 world;${noise}
      void main(){const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[gl_VertexID];float id=float(gl_InstanceID);seed=fract(sin(id*127.1+3.)*43758.5453);dust=step(24.,id);
        float born=.008+seed*.18,t=max(0.,age-born),a=id*2.399963;
        float reach=(180.+seed*380.)*(1.-exp(-t*4.));
        vec3 base=vec3(${collision.join(',')})+vec3(cos(a)*reach,-(220.+seed*450.)*t+100.*t*t,sin(a)*reach);
        float size=(42.+seed*51.)*(.30+1.6*smoothstep(0.,.30,t));
        if(dust>.5){reach=(170.+seed*340.)*(1.-exp(-t*2.7));size=(23.+seed*39.)*(.30+1.9*smoothstep(0.,.45,t));
          base=vec3(${collision.join(',')})+vec3(cos(a)*reach,-size*.32-18.*t,sin(a)*reach*.65);}
        vec3 facing=normalize(eye-base),right=normalize(cross(vec3(0,1,0),facing)),up=cross(facing,right);
        world=base+right*uv.x*size+up*uv.y*size;
        life=smoothstep(0.,.045,t)*(1.-smoothstep(.55+seed*.45,1.6+seed*.8,t));
        life*=1.-smoothstep(2.6,3.45,age);gl_Position=vp*vec4(world,1.);
      }`, `#version 300 es
      precision highp float;uniform float age;in vec2 uv;in float life;flat in float seed,dust;in vec3 world;out vec4 O;${noise}
      void main(){float cloud=fbm(vec3(uv*3.7+seed*7.,age*.75));
        float d=length(uv)+.45*(cloud-.5),alpha=(1.-smoothstep(.26,.98,d))*life;
        float burn=(1.-smoothstep(.12,1.05,age))*(.55+.45*cloud)*(1.-dust*.60);
        vec3 smoke=mix(vec3(.12,.085,.055),vec3(.34,.25,.16),cloud);
        vec3 fire=mix(vec3(1.6,.22,.014),vec3(3.4,1.3,.20),cloud);
        vec3 color=mix(smoke,fire,burn);alpha*=mix(.60,.38,dust);
        alpha*=1.-smoothstep(296.,319.,world.y);O=vec4(color*alpha,alpha);
      }`);
    const groundFx=program(gl,`#version 300 es
      uniform mat4 vp;out vec2 local;out vec3 world;
      void main(){const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        local=q[gl_VertexID]*620.;world=vec3(${collision[0]},316.8,${collision[2]})+vec3(local.x,0,local.y);gl_Position=vp*vec4(world,1.);}`,
      `#version 300 es
      precision highp float;uniform float age;in vec2 local;in vec3 world;out vec4 O;${noise}
      void main(){float cloud=fbm(vec3(local*.021,1.)),d=length(local),r=230.+(cloud-.5)*85.;
        float scorch=(1.-smoothstep(r-30.,r+28.,d))*smoothstep(0.,.12,age)*(1.-smoothstep(2.6,3.7,age));
        float front=max(0.,age)*${propagation}.,wave=exp(-pow((d-front+(cloud-.5)*70.)/(22.+age*38.),2.))*smoothstep(.40,.72,cloud)*smoothstep(0.,.025,age)*(1.-smoothstep(.35,.75,age));
        float hot=exp(-d*d/21000.)*exp(-max(0.,age)*3.2)*smoothstep(0.,.012,age);
        vec3 color=vec3(.045,.028,.017)*scorch+vec3(.75,.44,.20)*wave+vec3(2.6,1.35,.48)*hot;
        O=vec4(color,scorch*.72+wave*.18);
      }`);
    const flash=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 eye;out vec2 uv;
      void main(){vec2 q=vec2((gl_VertexID<<1)&2,gl_VertexID&2);uv=(q*2.-1.)*2.;
        vec3 base=vec3(${collision[0]},${collision[1]-75},${collision[2]}),f=normalize(eye-base),right=normalize(cross(vec3(0,1,0),f)),up=cross(f,right);
        gl_Position=vp*vec4(base+right*uv.x*390.+up*uv.y*390.,1.);}`,
      `#version 300 es
      precision highp float;uniform float age;in vec2 uv;out vec4 O;
      void main(){float strength=smoothstep(0.,.014,age)*(1.-smoothstep(.055,.23,age));
        float core=exp(-dot(uv*vec2(.8,1.3),uv*vec2(.8,1.3))*5.);
        O=vec4(vec3(3.0,2.25,1.3)*core*strength,0.);}`);
    const sparks=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 eye;uniform float age;out vec2 uv;out float life;flat out float seed;
      void main(){const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[gl_VertexID];float id=float(gl_InstanceID);seed=fract(sin(id*127.1+5.)*43758.5453);
        float t=max(0.,age-seed*.16),a=id*2.399963;
        vec3 v=vec3(cos(a)*(170.+seed*440.),-140.-seed*490.,sin(a)*(110.+seed*340.));
        vec3 base=vec3(${collision.join(',')})+v*t+vec3(0.,300.*t*t,0.);v.y+=600.*t;
        vec3 tangent=normalize(v),right=normalize(cross(normalize(eye-base),tangent));
        life=smoothstep(0.,.025,t)*(1.-smoothstep(.26+seed*.3,.7+seed*.4,t));
        gl_Position=vp*vec4(base+right*uv.x*(1.1+seed)+tangent*uv.y*(7.+seed*15.),1.);
      }`, `#version 300 es
      precision highp float;in vec2 uv;in float life;flat in float seed;out vec4 O;
      void main(){float shape=(1.-smoothstep(.1,1.,abs(uv.x)))*pow(1.-abs(uv.y),.6)*life;
        O=vec4(vec3(2.4,.65,.09)*shape,0.);}`);
    const blank=gl.createVertexArray(),programs=[tail,plume,groundFx,flash,sparks];
    const uniforms=new Map(programs.map(p=>[p,Object.fromEntries(['vp','eye','center','clock','age'].map(n=>[n,gl.getUniformLocation(p,n)]))]));
    function use(p,stage,t){const u=uniforms.get(p);gl.useProgram(p);gl.uniformMatrix4fv(u.vp,false,stage.matrix);gl.uniform3fv(u.eye,stage.eye);gl.uniform3fv(u.center,bodyAt(t).center);gl.uniform1f(u.clock,t);gl.uniform1f(u.age,t-contact);}
    return (_time,stage)=>{
      const t=stage.clock,age=t-contact,state=bodyAt(t);
      gl.enable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false);gl.bindVertexArray(blank);
      if(age>0){use(groundFx,stage,t);gl.drawArrays(gl.TRIANGLES,0,6);}
      gl.depthMask(true);gl.useProgram(rock);gl.bindVertexArray(rockVao);gl.enable(gl.CULL_FACE);gl.cullFace(gl.BACK);
      gl.uniformMatrix4fv(ru.vp,false,stage.matrix);gl.uniform3fv(ru.center,state.center);gl.uniform3fv(ru.eye,stage.eye);gl.uniform1f(ru.turn,state.turn);gl.uniform1f(ru.age,age);gl.uniform1f(ru.clock,t);
      gl.drawArrays(gl.TRIANGLES,0,mesh.data.length/12);
      gl.disable(gl.CULL_FACE);gl.bindVertexArray(blank);gl.depthMask(false);
      if(age>0){use(plume,stage,t);gl.drawArraysInstanced(gl.TRIANGLES,0,6,70);}
      if(age<.9){use(tail,stage,t);gl.drawArraysInstanced(gl.TRIANGLES,0,6,120);}
      gl.blendFuncSeparate(gl.ONE,gl.ONE,gl.ZERO,gl.ONE);
      if(age>0){use(sparks,stage,t);gl.drawArraysInstanced(gl.TRIANGLES,0,6,150);use(flash,stage,t);gl.drawArrays(gl.TRIANGLES,0,3);}
      gl.depthMask(true);
    };
  }
  async function create(mode,scene){
    if(mode==='story'){
      const wide=await create('wide',scene),arena=await create('arena',scene),warm=document.createElement('canvas');warm.width=960;warm.height=400;
      arena.draw(warm.getContext('2d'),0);
      return {draw(ctx,t,view){(shotAt(t).kind==='wide'?wide:arena).draw(ctx,t,view);}};
    }
    const canvas=document.createElement('canvas');canvas.width=960;canvas.height=mode==='study'?540:400;
    const factory=(gl,p)=>mode==='arena'?createDragonArenaStage(gl,p,sample,lightShader):studyStage(gl,p,scene,canvas.height,mode==='wide');
    const renderer=DragonBeamVolume.createStudy(canvas,factory,effects,true);
    return {draw(ctx,t,view='reference'){ctx.drawImage(renderer.draw(t,{x:scene.casterX,y:scene.ground},{scene,camera:view}),0,0);}};
  }
  window.MeteorSpell={kind:'meteor',giant:true,central:true,create,radius,ground,layout,contact,duration,arrivals,collision,bodyAt,shots,shotAt,solveGroundImpact,
    fracture:{pieces:mesh.pieces,vertices:mesh.data.length/12,support:mesh.support,volume:mesh.volume,solidVolume:mesh.solidVolume},
    phases:[{time:.92,label:'转入场内'},{time:1.28,label:'带焰下坠'},{time:contact,label:'首次触地'},
      {time:contact+.13,label:'实体崩裂'},{time:contact+.38,label:'岩块与冲击外抛'},{time:contact+1.1,label:'碎块回落'},
      {time:contact+2.0,label:'焦坑与余火'},{time:5.3,label:'余烬退场'}]};
  window.PlanetCollision=window.MeteorSpell;
})();
