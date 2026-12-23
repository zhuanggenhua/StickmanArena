/* Collision and propagation share world coordinates in both cameras. */
(() => {
  'use strict';
  const clamp = x => Math.max(0, Math.min(1, x));
  const smooth = (a,b,t) => { const u=clamp((t-a)/(b-a)); return u*u*(3-2*u); };
  const mix = (a,b,u) => a+(b-a)*u;
  const random = i => { const x=Math.sin(i*127.1+31.7)*43758.5453; return x-Math.floor(x); };
  function createEncounter({left,right,ground=318,propagationSpeed=550}) {
    let elapsed=0,impact=null;
    const copy=body=>({...body,position:[...body.position],velocity:[...body.velocity]});
    const bodies=[copy(left),copy(right)];
    return {
      step(dt){
        if(!(dt>0)||!Number.isFinite(dt)||impact)return impact;
        const [a,b]=bodies;
        const difference=a.position.map((x,i)=>x-b.position[i]);
        const velocity=a.velocity.map((x,i)=>x-b.velocity[i]);
        const radius=a.radius+b.radius;
        const qa=velocity.reduce((s,x)=>s+x*x,0);
        const qb=2*difference.reduce((s,x,i)=>s+x*velocity[i],0);
        const qc=difference.reduce((s,x)=>s+x*x,0)-radius*radius;
        const disc=qb*qb-4*qa*qc;
        const contactAt=qc<=0?0:qa>0&&disc>=0?(-qb-Math.sqrt(disc))/(2*qa):Infinity;
        const collided=contactAt>=0&&contactAt<=dt;
        const advance=collided?contactAt:dt;
        for(const body of bodies)body.position=body.position.map((x,i)=>x+body.velocity[i]*advance);
        elapsed+=advance;
        if(collided){
          const blend=a.radius/(a.radius+b.radius);
          const position=a.position.map((x,i)=>mix(x,b.position[i],blend));
          impact={time:elapsed,position};
        }
        return impact;
      },
      arrivalAt(x,z=0){return impact?impact.time+Math.hypot(x-impact.position[0],ground-impact.position[1],z-impact.position[2])/propagationSpeed:Infinity;},
      get bodies(){return bodies;},get impact(){return impact;},get elapsed(){return elapsed;},
    };
  }
  const params=new URLSearchParams(location.search);
  const giant=params.get('scale')!=='legacy',central=giant&&params.get('approach')!=='right';
  const radius=giant?2400:66, floor=318, speed=giant?900:440, propagation=giant?2200:550;
  const earthRadius=12000,earthCenter=[480,floor+earthRadius,0];
  const approach=[.13,-Math.sqrt(1-.13*.13-.04*.04),.04];
  const centralDepth=2200*(earthRadius+radius)/earthRadius;
  const marsContact=central?[480,earthCenter[1]-Math.sqrt((earthRadius+radius)**2-centralDepth**2),centralDepth]:
    earthCenter.map((x,i)=>x+approach[i]*(earthRadius+radius));
  const marsVelocity=central?[0,speed,0]:approach.map(x=>-x*speed);
  const encounter=createEncounter(giant?{
    left:{kind:'earth',position:earthCenter,velocity:[0,0,0],radius:earthRadius},
    right:{kind:'mars',position:marsContact.map((x,i)=>x-marsVelocity[i]*1.7),velocity:marsVelocity,radius},
    ground:floor,propagationSpeed:propagation,
  }:{
    left:{position:[480-radius-speed*.85,174,0],velocity:[speed/2,0,0],radius},
    right:{position:[480+radius+speed*.85,174,0],velocity:[-speed/2,0,0],radius},
    ground:floor,propagationSpeed:propagation,
  });
  const {time:contact,position:collision}=encounter.step(4.1);
  const origin=collision,height=Math.abs(floor-origin[1]),crackSpeed=giant?2300:300;
  const crustSpeed=central?1400:crackSpeed;
  const layout={casterX:245,targetX:749,ground:floor};
  const arrivals=[layout.casterX,layout.targetX].map(x=>encounter.arrivalAt(x));
  const shots=[{time:0,kind:'wide',label:'远景 · 火星落向地球'},
    {time:1.05,kind:'arena',label:'场内 · 中央下砸与波及'}];
  const shotAt=t=>t<shots[1].time?shots[0]:shots[1];
  const pushDirections=[layout.casterX,layout.targetX].map(x=>Math.sign(x-collision[0]));
  const pushWeights=[layout.casterX,layout.targetX].map(x=>central?(x-collision[0])/Math.hypot(x-collision[0],collision[2]):Math.sign(x-collision[0]));
  function bodies(t) {
    const age=t-contact, remaining=Math.max(0,-age);
    const compression=age>0?.20*(1-Math.exp(-age/.20))+(central?.04*age*age:0):0;
    if(giant)return [
      {kind:'earth',center:earthCenter,side:1,radius:earthRadius},
      {kind:'mars',center:marsContact.map((x,i)=>x+marsVelocity[i]*(compression-remaining)),side:-1,radius},
    ];
    return [-1,1].map(side=>({center:[480+side*(radius+speed*remaining*.5),origin[1],origin[2]],side}));
  }
  const noise=`
    float hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float noise3(vec3 p){vec3 c=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(hash(c),hash(c+vec3(1,0,0)),f.x),mix(hash(c+vec3(0,1,0)),hash(c+vec3(1,1,0)),f.x),f.y),
        mix(mix(hash(c+vec3(0,0,1)),hash(c+vec3(1,0,1)),f.x),mix(hash(c+vec3(0,1,1)),hash(c+1.),f.x),f.y),f.z);}
    float fbm(vec3 p){return .53*noise3(p)+.27*noise3(p*2.03)+.13*noise3(p*4.13)+.07*noise3(p*8.3);}
  `;
  const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0);
  const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const unit=a=>{const length=Math.hypot(...a);return a.map(v=>v/length);};
  function studyCamera(name,height=540) {
    const full=name==='full';
    const yaw=name==='side'?0:.45, pitch=name==='side'?.075:full?.22:.52;
    const look=full&&giant?earthCenter:full?origin:[480,232,0],distance=full?(giant?55000:6200):1080;
    const back=[Math.sin(yaw)*Math.cos(pitch),-Math.sin(pitch),-Math.cos(yaw)*Math.cos(pitch)];
    const eye=look.map((x,i)=>x+distance*back[i]);
    const right=unit(cross([0,-1,0],back)),up=cross(back,right);
    const view=[right[0],up[0],back[0],0,right[1],up[1],back[1],0,right[2],up[2],back[2],0,-dot(right,eye),-dot(up,eye),-dot(back,eye),1];
    const f=1/Math.tan(.35),near=30,far=100000;
    const projection=[f*height/960,0,0,0,0,f,0,0,0,0,-(far+near)/(far-near),-1,0,0,-2*far*near/(far-near),0];
    const matrix=new Float32Array(16);
    for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let i=0;i<4;i++)matrix[c*4+r]+=projection[i*4+r]*view[c*4+i];
    return {matrix,eye,right};
  }
  function impactAt(t) {return t-contact;}
  function pose(t,index) {const age=t-arrivals[index];return age>=0&&age<.44?'hurt':'idle';}
  function sample(t,scene) {
    const recoil=index=>Math.sin(Math.PI*clamp((t-arrivals[index])/.30));
    const age=t-contact,frontAge=t-Math.min(...arrivals);
    const flash=smooth(0,.024,age)*(1-smooth(.055,.25,age));
    const front=smooth(0,.024,frontAge)*(1-smooth(.08,.38,frontAge));
    const shake=smooth(0,.024,frontAge)*(1-smooth(.14,.75,frontAge));
    const strength=giant?flash*1.0+front*.18:0;
    return {clock:t,scene,casterPose:pose(t,0),targetPose:pose(t,1),
      casterOffset:pushWeights[0]*(giant?16:9)*recoil(0),targetX:scene.targetX+pushWeights[1]*(giant?16:9)*recoil(1),
      characterLight:1+.56*recoil(0)+strength,targetLight:1+.56*recoil(1)+strength,
      lightTint:giant?[1+strength*.16,1,1-strength*.12]:[1,1,1],
      // The painted platform has no depth beyond its rear edge. Its proxy must
      // not cut a distant planet. Write it after the distant solid, for dust only.
      depthFloorFar:central?-1e9:1e9,
      cameraOffset:giant?[Math.sin(frontAge*69)*7*shake,Math.sin(frontAge*93+1)*4.5*shake]:[0,0],
      ambience:1-.33*smooth(.15,.60,t)*(1-smooth(contact+.36,contact+1.25,t))+strength};
  }
  function stage3d(gl,program,scene,canvasHeight=540) {
    const pg=program(gl,`#version 300 es
      layout(location=0)in vec3 p;uniform mat4 vp;out vec3 world;
      void main(){world=p;gl_Position=vp*vec4(p,1.);}`,
    `#version 300 es
      precision highp float;uniform float clock;in vec3 world;out vec4 O;
      void main(){${central?'if(world.z>400.)discard;':''}vec2 q=world.xz/40.;vec2 g=abs(fract(q-.5)-.5)/fwidth(q);
        float grid=1.-min(min(g.x,g.y),1.);float r=length(world-vec3(${collision.join(',')}));
        float age=clock-${contact};float wave=exp(-pow((r-age*${propagation}.)/16.,2.))*smoothstep(0.,.08,age)*(1.-smoothstep(${giant?'1.4,1.9':'.48,.90'},age));
        vec3 base=vec3(.095,.115,.14)+grid*.055+vec3(.30,.12,.025)*wave;
        O=vec4(base,1.);}`);
    const vp=gl.getUniformLocation(pg,'vp'),time=gl.getUniformLocation(pg,'clock');
    const vao=gl.createVertexArray();gl.bindVertexArray(vao);
    gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-2000,floor,-2000,3000,floor,-2000,3000,floor,2300,-2000,floor,-2000,3000,floor,2300,-2000,floor,2300]),gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,3,gl.FLOAT,false,0,0);
    const sprites=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 base,right;out vec2 uv;
      void main(){const vec2 q[6]=vec2[6](vec2(0,0),vec2(1,0),vec2(1,1),vec2(0,0),vec2(1,1),vec2(0,1));
        uv=q[gl_VertexID];gl_Position=vp*vec4(base+right*((uv.x-.5)*151.2)+vec3(0.,(uv.y-1.)*151.2,0.),1.);}`,
      `#version 300 es
      precision highp float;uniform sampler2D art;uniform bool mirrored;in vec2 uv;out vec4 O;
      void main(){vec4 c=texture(art,vec2(mirrored?1.-uv.x:uv.x,uv.y));if(c.a<.05)discard;O=vec4(c.rgb*c.a,c.a);}`);
    const spriteU=Object.fromEntries(['vp','base','right','art','mirrored'].map(name=>[name,gl.getUniformLocation(sprites,name)]));
    const textures=new WeakMap(),quad=gl.createVertexArray();
    const stage={study:true,frontZ:-1800};
    stage.draw=(t,view)=>{
      Object.assign(stage,studyCamera(view.camera,canvasHeight),{clock:t,scene:layout,full:view.camera==='full'});
      if(stage.full){gl.clearColor(.009,.014,.025,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);return;}
      gl.useProgram(pg);gl.uniformMatrix4fv(vp,false,stage.matrix);gl.uniform1f(time,t);
      gl.bindVertexArray(vao);gl.disable(gl.CULL_FACE);gl.drawArrays(gl.TRIANGLES,0,6);
      gl.useProgram(sprites);gl.bindVertexArray(quad);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
      gl.uniformMatrix4fv(spriteU.vp,false,stage.matrix);gl.uniform3fv(spriteU.right,stage.right);gl.uniform1i(spriteU.art,0);
      for(const [index,role,x] of [[0,'caster',layout.casterX],[1,'target',layout.targetX]]){
        const image=scene.fighterFrame(role,pose(t,index));
        let tex=textures.get(image);
        if(!tex){tex=makeTexture(gl,image);textures.set(image,tex);}
        gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,tex);
        const impulse=Math.sin(Math.PI*clamp((t-arrivals[index])/.30));
        gl.uniform1i(spriteU.mirrored,role==='target');gl.uniform3f(spriteU.base,x+pushWeights[index]*impulse*9,floor-4*impulse,0);
        gl.drawArrays(gl.TRIANGLES,0,6);
      }
    };
    return stage;
  }
  function build(gl,program,texture) {
    const rockProgram=program(gl,`#version 300 es
      precision highp float;layout(location=0)in vec3 point;layout(location=1)in vec3 pivot;
      layout(location=2)in vec2 tex;layout(location=3)in float seed;
      uniform mat4 vp;uniform vec3 center,contactLocal;uniform float age,side,clock,bodyScale;
      out vec3 N,local,world;out vec2 uv;out float fracture,heat;
      ${noise}
      void main(){
        vec3 axis=normalize(pivot);float distanceFromContact=length(${central?'point':'pivot'}*bodyScale-contactLocal);
        float delay=distanceFromContact/${crackSpeed}.;float life=max(0.,age-delay);
        // The central profile keeps shared vertices together; detached debris
        // is a separate mesh. Historical profiles retain their tiled breakup.
        life*=${central?'0.':giant?'step(.91,seed)':'1.'};
        float split=smoothstep(0.,.20,life);float turn=life*(.74+2.4*seed);
        vec3 spin=normalize(vec3(.4+seed,.6-seed,.37));
        vec3 part=point-pivot;
        part=part*cos(turn)+cross(spin,part)*sin(turn)+spin*dot(spin,part)*(1.-cos(turn));
        part*=1.-(.16+.47*seed)*split;
        vec3 velocity=vec3(axis.x*(81.+seed*104.),axis.y*112.-45.,axis.z*(114.+61.*seed));
        velocity.x+=side*28.;velocity.y-=49.*(1.-abs(axis.x));
        vec3 travel=velocity*life;travel.y+=92.*life*life;
        float body=smoothstep(1.0,2.2,life);
        world=center+(pivot+part)*bodyScale+travel;
        ${central?`// One continuous surface, deformed by the arriving contact wave.
        // No face seed may move a vertex shared by neighbouring triangles.
        float passed=smoothstep(0.,.28,max(0.,age-distanceFromContact/${crustSpeed}.));
        world+=normalize(point)*passed*(35.+75.*fbm(point/${radius}.*17.));`:''}
        vec3 normal=mix(normalize(point),axis,split);
        N=normalize(normal*cos(turn)+cross(spin,normal)*sin(turn));
        local=point/${radius}.;uv=tex;fracture=split;
        heat=exp(-distanceFromContact/${giant?650:47}.)*smoothstep(0.,.045,age)*(1.-smoothstep(.75,1.8,age));
        gl_Position=vp*vec4(world,1.);
      }`,
    `#version 300 es
      precision highp float;uniform sampler2D earth;uniform vec3 eye,contactLocal;uniform float side,age,clock,bodyScale;
      in vec3 N,local,world;in vec2 uv;in float fracture,heat;out vec4 O;
      ${noise}
      void main(){
        if(${giant?'false':'world.y>318.'}||age>2.1)discard;
        ${central?`float surfaceDistance=length(local*${radius}.*bodyScale-contactLocal);
        // Pressure deforms the crust before it loses material. Removing the
        // lower cap on first contact would turn the silhouette into a flat lid.
        float breakupFront=max(0.,age-.50)*${crustSpeed}.;
        float breakupNoise=(fbm(local*12.)-.5)*340.;
        float burn=smoothstep(-100.,120.,breakupFront-surfaceDistance+breakupNoise);
        float surfaceAlpha=1.-burn;
        if(surfaceAlpha<.005)discard;`:giant?`if(length(local)<.995&&fracture<.01)discard;
        float erosion=smoothstep(.65,1.85,age);
        float field=fbm(local*5.7+vec3(.4,2.1,.8));
        if(field<erosion)discard;`:''}
        vec3 n=normalize(N);float terrain=fbm(local*8.1+vec3(.2,.1,.5));
        vec3 blue=texture(earth,vec2(uv.x+.024*clock,uv.y)).rgb;
        vec3 iron=mix(vec3(.12,.034,.018),vec3(.67,.24,.10),terrain);
        float crag=pow(noise3(local*46.),2.5);iron*=.65+.57*crag;
        vec3 albedo=side<0.?iron:blue;
        float lit=.28+.84*max(0.,dot(n,normalize(vec3(-.55,-.65,-.8))));
        float facing=abs(dot(n,normalize(eye-world)));
        float rim=pow(1.-facing,3.9);
        vec3 color=albedo*lit+rim*(side<0.?vec3(.33,.07,.014):vec3(.035,.27,.49));
        float molten=smoothstep(.43,.68,terrain+.11*fracture)*heat;
        color+=vec3(2.4,.66,.045)*molten+vec3(.52,.09,.01)*heat;
        ${giant?`if(side<0.){
          float heating=smoothstep(.28,1.5,clock)*(1.-smoothstep(${contact+1.25},${contact+2.1},clock));
          float moltenPatch=smoothstep(.43,.67,fbm(local*13.));
          color+=vec3(1.2,.26,.018)*moltenPatch*heating*(.22+.78*crag)+vec3(1.5,.46,.045)*rim*heating;
        }`:''}
        ${central?`float frontHeat=exp(-pow((surfaceDistance-breakupFront)/60.,2.))*smoothstep(0.,.05,age);
        color+=vec3(.75,.23,.025)*frontHeat;`:''}
        ${giant&&!central?'color+=vec3(1.1,.23,.017)*(1.-smoothstep(0.,.055,field-erosion))*smoothstep(.6,.9,age);':''}
        float alpha=1.-smoothstep(1.35,2.1,age);
        ${central?'alpha*=surfaceAlpha;':''}
        O=vec4(color*alpha,alpha);
      }`);
    const points=[],phi=(1+Math.sqrt(5))/2;
    const base=[[-1,phi,0],[1,phi,0],[-1,-phi,0],[1,-phi,0],[0,-1,phi],[0,1,phi],[0,-1,-phi],[0,1,-phi],[phi,0,-1],[phi,0,1],[-phi,0,-1],[-phi,0,1]].map(unit);
    const faces=[[0,11,5],[0,5,1],[0,1,7],[0,7,10],[0,10,11],[1,5,9],[5,11,4],[11,10,2],[10,7,6],[7,1,8],[3,9,4],[3,4,2],[3,2,6],[3,6,8],[3,8,9],[4,9,5],[2,4,11],[6,2,10],[8,6,7],[9,8,1]];
    let pieces=faces.map(face=>face.map(i=>base[i]));
    const middle=(a,b)=>unit(a.map((value,i)=>value+b[i]));
    for(let level=0;level<(giant?4:2);level++)pieces=pieces.flatMap(([a,b,c])=>{
      const ab=middle(a,b),bc=middle(b,c),ca=middle(c,a);
      return [[a,ab,ca],[b,bc,ab],[c,ca,bc],[ab,bc,ca]];
    });
    const add=(p,pivot,seed)=>{
      const u=Math.atan2(p[2],p[0])/(2*Math.PI)+.5,v=Math.acos(Math.max(-1,Math.min(1,p[1]/radius)))/Math.PI;
      points.push(...p,...pivot,u,1-v,seed);
    };
    for(const [index,face] of pieces.entries()){
      const outer=face.map(p=>{
        const seed=central?.5:random(p[0]*61.+p[1]*23.+p[2]*41.);
        return p.map(x=>x*(radius-.5+seed));
      });
      const pivot=outer[0].map((v,i)=>(v+outer[1][i]+outer[2][i])/3),seed=random(index+1);
      const inner=pivot.map(x=>x*(.49+.24*seed));
      // Historical crust tiles retain their thick side walls for comparison.
      for(const p of outer)add(p,pivot,seed);
      if(!central)for(let edge=0;edge<3;edge++)for(const p of [outer[edge],inner,outer[(edge+1)%3]])add(p,pivot,seed);
    }
    const mesh=gl.createVertexArray();gl.bindVertexArray(mesh);gl.bindBuffer(gl.ARRAY_BUFFER,gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(points),gl.STATIC_DRAW);
    for(const [i,n,offset] of [[0,3,0],[1,3,12],[2,2,24],[3,1,32]]){gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,n,gl.FLOAT,false,36,offset);}
    const names=['vp','center','contactLocal','bodyScale','age','clock','side','eye','earth'];
    const u=Object.fromEntries(names.map(n=>[n,gl.getUniformLocation(rockProgram,n)]));
    const plume=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 eye;uniform float age,instanceOffset;
      out vec2 field;flat out float seed;out float life;flat out float dust;
      void main(){
        const vec2 corners[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        field=corners[gl_VertexID];float id=float(gl_InstanceID)+instanceOffset;seed=fract(sin(id*127.1)*43758.5453);
        dust=step(67.,id);
        float distance=${giant?300:94}.+(id-67.)*${giant?29:9}.;
        float born=dust>.5?sqrt(distance*distance+${(height*height).toFixed(4)})/${propagation}.:.018+seed*.24,t=max(0.,age-born);
        float a=id*2.399963;
        float reach=(${giant?400:74}.+seed*${giant?650:138}.)*t;
        vec3 center=vec3(${collision.join(',')})+vec3(18.*sin(a),sin(a)*reach,cos(a)*reach);
        center.x+=sin(a*1.7)*reach*.65;center.y+=20.*t*t;
        ${central?`if(dust<.5){
          float contactRadius=sqrt(2.*${radius}.*180.*(1.-exp(-age/.20)));
          center=vec3(${collision.join(',')})+vec3(cos(a)*contactRadius*.72,-55.*t,sin(a)*contactRadius*.43);
          center+=vec3(cos(a)*reach*.65,-abs(sin(a*1.7))*reach*.65, -reach*.28);
        }`:''}
        if(dust>.5){center=vec3(${collision[0].toFixed(6)}+distance*cos(a),317.-22.*(1.-exp(-t*5.)),${collision[2].toFixed(6)}+distance*sin(a));}
        ${giant?`if(dust>.5){
          vec3 base=vec3(1160.-(id-67.)*30.,317.,sin(id*5.3)*80.);
          born=length(base-vec3(${collision.join(',')}))/${propagation}.;
          t=max(0.,age-born);center=base+vec3(-50.*t,-22.*(1.-exp(-t*5.)),0.);
        }`:''}
        vec3 right=normalize(cross(vec3(0,1,0),normalize(eye-center))),up=normalize(cross(normalize(eye-center),right));
        float size=(${giant?25:9}.+seed*${giant?55:18}.)*(.28+2.4*smoothstep(0.,.43,t));
        ${giant?'if(dust>.5)size*=.6;':''}
        life=smoothstep(0.,.056,t)*(1.-smoothstep(.34+seed*.19,1.22+seed*.33,t));
        ${central?'life*=1.-smoothstep(1.75,2.25,age);':''}
        gl_Position=vp*vec4(center+right*field.x*size+up*field.y*size,1.);
      }`,
    `#version 300 es
      precision highp float;in vec2 field;flat in float seed;in float life;flat in float dust;uniform float age;out vec4 O;${noise}
      void main(){float fog=fbm(vec3(field*3.1+seed*5.,age*.49));
        float d=length(field)+.27*(fog-.5);float opacity=(1.-smoothstep(.37,.98,d))*life;
        float hot=(1.-smoothstep(.18,.85,age))*(.42+.58*fog);
        vec3 soot=vec3(${central?'.13,.085,.052':'.065,.042,.030'});vec3 fire=mix(vec3(1.38,.20,.013),vec3(3.6,1.68,.16),hot);
        vec3 light=mix(soot,fire,hot);
        if(dust>.5){light=mix(vec3(.15,.12,.09),vec3(.59,.48,.33),fog);opacity*=${giant?'.52':'1.'};}
        O=vec4(light*opacity,opacity*.86);}`);
    const glow=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 eye;uniform float age;out vec2 field;
      void main(){vec2 q=vec2((gl_VertexID<<1)&2,gl_VertexID&2);field=(q*2.-1.)*2.8;
        vec3 center=vec3(${collision.join(',')});vec3 f=normalize(eye-center),right=normalize(cross(vec3(0,1,0),f)),up=cross(f,right);
        gl_Position=vp*vec4(center+right*field.x*${giant?1050:125}.+up*field.y*${giant?1050:125}.,1.);}`,
    `#version 300 es
      precision highp float;uniform float age;in vec2 field;out vec4 O;
      void main(){float onset=smoothstep(0.,.031,age),loss=1.-smoothstep(.055,.31,age);
        float core=exp(-dot(field*vec2(2.6,.75),field*vec2(2.6,.75))*6.);
        float flare=exp(-dot(field,field)*2.2)*.27;
        vec3 c=(vec3(4.,2.8,1.7)*core+vec3(1.5,.42,.04)*flare)*onset*loss;
        O=vec4(c,0.);}`);
    const wave=program(gl,`#version 300 es
      uniform mat4 vp;uniform float age;out float fade;out float lateral;out vec3 world;
      void main(){const vec2 corners[6]=vec2[6](vec2(0,-1),vec2(1,-1),vec2(1,1),vec2(0,-1),vec2(1,1),vec2(0,1));
        vec2 q=corners[gl_VertexID%6];float turn=(float(gl_VertexID/6)+q.x)/180.*6.2831853;
        float r=max(0.,age)*${propagation}.;float width=11.+20.*smoothstep(0.,.7,age);
        float groundRadius=sqrt(max(0.,r*r-${(height*height).toFixed(4)}));
        vec2 axis=vec2(cos(turn),sin(turn));
        world=vec3(${collision[0].toFixed(6)}+axis.x*(groundRadius+q.y*width),317.,${collision[2].toFixed(6)}+axis.y*(groundRadius+q.y*width));
        fade=smoothstep(${height.toFixed(6)}/${propagation}.,${(height/propagation+.05).toFixed(4)},age)*(1.-smoothstep(${giant?'1.5,1.95':'.67,1.05'},age));lateral=q.y;
        gl_Position=vp*vec4(world,1.);}`,
    `#version 300 es
      precision highp float;in float fade,lateral;in vec3 world;out vec4 O;
      void main(){float hot=exp(-lateral*lateral*5.)*fade;
        float fleck=.76+.24*sin(world.x*.17+world.z*.11);
        O=vec4(vec3(1.13,.52,.10)*hot*fleck,hot*.54);}`);
    const pressure=program(gl,`#version 300 es
      uniform mat4 vp;uniform float age;out vec3 world;out float vertical,weight;
      ${noise}
      void main(){
        const vec2 corners[6]=vec2[6](vec2(0,0),vec2(1,0),vec2(1,1),vec2(0,0),vec2(1,1),vec2(0,1));
        int layer=gl_VertexID/1080,index=gl_VertexID%1080;
        vec2 q=corners[index%6];float turn=(float(index/6)+q.x)/180.*6.2831853;
        float r=max(0.,age)*${propagation}.-float(layer)*48.;
        float high=250.+90.*noise3(vec3(cos(turn)*3.,sin(turn)*3.,0.));
        float y=317.-q.y*high,dy=y-${collision[1].toFixed(6)};
        float radial=sqrt(max(0.,r*r-dy*dy));
        world=vec3(${collision[0].toFixed(6)}+cos(turn)*radial,y,${collision[2].toFixed(6)}+sin(turn)*radial);
        vertical=q.y;weight=step(abs(dy),r)*smoothstep(0.,.03,age)*(1.-smoothstep(1.55,1.95,age));
        gl_Position=vp*vec4(world,1.);
      }`,
    `#version 300 es
      precision highp float;uniform float age;in vec3 world;in float vertical,weight;out vec4 O;
      ${noise}
      void main(){
        float flow=fbm(world*.014+vec3(age*.7,-age*.45,0.));
        float edge=1.-smoothstep(.38+flow*.30,.86,vertical);
        float veil=smoothstep(.25,.70,flow)*edge*.27;
        float crest=exp(-vertical*26.)*(.35+.65*flow)*.23;
        // The visible battlefield occupies a shallow depth slab. Fade the shell
        // before it crosses the camera; near-plane clipping must not expose fans.
        float depthFade=smoothstep(-140.,-20.,world.z)*(1.-smoothstep(160.,480.,world.z));
        float visibility=weight*depthFade;
        ${central?'visibility*=smoothstep(0.,.10,vertical);':''}
        float alpha=(veil+crest)*visibility;
        vec3 color=mix(vec3(.45,.43,.39),vec3(1.05,1.02,.92),flow);
        O=vec4((color*veil+vec3(2.,1.1,.36)*crest)*visibility,alpha);
      }`);
    const debris=program(gl,`#version 300 es
      layout(location=0)in vec3 point;layout(location=1)in vec3 pivot;
      uniform mat4 vp;uniform float age;out vec3 world;out float opacity,heat;
      void main(){
        float id=float(gl_InstanceID),seed=fract(sin(id*127.1+4.)*43758.5453);
        vec3 base=vec3(1130.-id*23.,316.,sin(id*5.1)*85.);
        float born=length(base-vec3(${collision.join(',')}))/${propagation}.;
        float t=max(0.,age-born),drag=(1.-exp(-t*2.5))/2.5;
        ${central?`const vec3 v[6]=vec3[6](vec3(1,.1,.1),vec3(-.7,-.1,.2),vec3(.1,.7,0),vec3(-.1,-.8,0),vec3(.1,0,.65),vec3(0,.15,-.8));
        const int faces[24]=int[24](0,2,4,4,2,1,1,2,5,5,2,0,4,3,0,1,3,4,5,3,1,0,3,5);
        vec3 p=v[faces[gl_VertexID]]*(2.3+seed*5.2);`:`vec3 axis=normalize(pivot),p=point-pivot;
        p=(p-axis*dot(p,axis))*.065+axis*dot(p,axis)*.004;`}
        p*=.45+seed*.9;
        vec3 spin=normalize(vec3(.2+seed,.8-seed,.45));float angle=t*(3.+seed*6.);
        p=p*cos(angle)+cross(spin,p)*sin(angle)+spin*dot(spin,p)*(1.-cos(angle));
        vec3 center=base+vec3(${central?'(base.x-480.)/400.*(60.+seed*100.)':'-(60.+seed*150.)'}*drag,-(80.+seed*95.)*t+220.*t*t,0.);
        if(center.y>317.)center.y=317.-min(22.,(center.y-317.)*.15);
        world=center+p;opacity=smoothstep(0.,.028,t)*(1.-smoothstep(.66,1.1,t));heat=exp(-t*5.);
        ${central?'opacity*=1.-smoothstep(1.80,2.25,age);':''}
        gl_Position=vp*vec4(world,1.);
      }`,
    `#version 300 es
      precision highp float;in vec3 world;in float opacity,heat;out vec4 O;
      void main(){if(opacity<.002)discard;
        vec3 n=normalize(cross(dFdx(world),dFdy(world)));
        float light=.25+.65*abs(dot(n,normalize(vec3(.7,-.6,-.2))));
        vec3 color=vec3(.18,.15,.12)*light+vec3(.52,.25,.065)*heat;
        O=vec4(color*opacity,opacity);
      }`);
    const crustChunks=central?program(gl,`#version 300 es
      precision highp float;uniform mat4 vp;uniform float age;uniform vec3 bodyCenter;
      out vec3 world;out float opacity,heat;
      void main(){
        const vec3 v[6]=vec3[6](vec3(1,.1,.1),vec3(-.7,-.1,.2),vec3(.1,.7,0),vec3(-.1,-.8,0),vec3(.1,0,.65),vec3(0,.15,-.8));
        const int faces[24]=int[24](0,2,4,4,2,1,1,2,5,5,2,0,4,3,0,1,3,4,5,3,1,0,3,5);
        float id=float(gl_InstanceID),seed=fract(sin(id*127.1+4.)*43758.5453);
        float y=.12+.86*fract(sin(id*39.7+2.)*8943.217),a=id*2.399963;
        vec3 normal=vec3(cos(a)*sqrt(1.-y*y),y,sin(a)*sqrt(1.-y*y));
        vec3 base=bodyCenter+normal*${radius}.;
        float born=.50+length(base-vec3(${collision.join(',')}))/${crustSpeed}.;
        float life=max(0.,age-born);
        float size=(6.+18.*pow(seed,3.))*smoothstep(0.,.065,life);
        vec3 p=v[faces[gl_VertexID]]*size;
        p*=vec3(.65+seed*.7,.5+fract(seed*5.1),.6+fract(seed*2.7)*.6);
        vec3 spin=normalize(vec3(.2+seed,.8-seed,.45));float turn=life*(.4+seed*1.6);
        p=p*cos(turn)+cross(spin,p)*sin(turn)+spin*dot(spin,p)*(1.-cos(turn));
        vec3 velocity=normal*(160.+seed*230.)+vec3(sin(id*11.)*170.,-80.-seed*120.,-90.);
        world=base+p+velocity*life+vec3(0.,190.*life*life,0.);
        opacity=smoothstep(0.,.045,life)*(1.-smoothstep(.30+seed*.3,.85+seed*.4,life));
        opacity*=1.-smoothstep(1.85,2.35,age);
        heat=exp(-life*4.);gl_Position=vp*vec4(world,1.);
      }`, `#version 300 es
      precision highp float;in vec3 world;in float opacity,heat;out vec4 O;
      void main(){if(opacity<.005)discard;
        vec3 n=normalize(cross(dFdx(world),dFdy(world)));
        float lit=.35+.65*abs(dot(n,normalize(vec3(.4,-.7,-.5))));
        vec3 color=vec3(.22,.12,.065)*lit+vec3(.9,.23,.035)*heat;
        O=vec4(color*opacity,opacity);
      }`):null;
    const chunkVp=crustChunks?gl.getUniformLocation(crustChunks,'vp'):null;
    const chunkAge=crustChunks?gl.getUniformLocation(crustChunks,'age'):null;
    const chunkCenter=crustChunks?gl.getUniformLocation(crustChunks,'bodyCenter'):null;
    const blank=gl.createVertexArray();
    const foregroundDepth=central?program(gl,`#version 300 es
      uniform mat4 vp;
      void main(){const vec2 q[6]=vec2[6](vec2(0,0),vec2(1,0),vec2(1,1),vec2(0,0),vec2(1,1),vec2(0,1));
        vec2 p=mix(vec2(-4000,-600),vec2(4000,400),q[gl_VertexID]);
        gl_Position=vp*vec4(p.x,319.,p.y,1.);}`,
      `#version 300 es
      precision highp float;out vec4 O;void main(){O=vec4(0);}`):null;
    const foregroundVp=foregroundDepth?gl.getUniformLocation(foregroundDepth,'vp'):null;
    const effects=[plume,glow,wave,pressure,debris];
    const uniforms=new Map(effects.map(pg=>[pg,Object.fromEntries(['vp','eye','age'].map(n=>[n,gl.getUniformLocation(pg,n)]))]));
    const plumeOffset=gl.getUniformLocation(plume,'instanceOffset');
    function use(pg,stage,t){const un=uniforms.get(pg);gl.useProgram(pg);gl.uniformMatrix4fv(un.vp,false,stage.matrix);gl.uniform3fv(un.eye,stage.eye);gl.uniform1f(un.age,t);}
    return (_t,stage)=>{
      const t=stage.clock,age=impactAt(t);
      gl.enable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);gl.depthMask(true);
      if(central&&age>0&&age<=2.25){
        // Far ejecta are behind the dissolving surface. Rendering them first
        // lets the surface alpha reveal them without an opaque depth silhouette.
        gl.depthMask(false);gl.bindVertexArray(blank);use(plume,stage,age);
        gl.uniform1f(plumeOffset,0);gl.drawArraysInstanced(gl.TRIANGLES,0,6,67);
        gl.depthMask(true);
      }
      gl.useProgram(rockProgram);gl.uniformMatrix4fv(u.vp,false,stage.matrix);gl.uniform3fv(u.eye,stage.eye);
      gl.uniform1f(u.clock,t);gl.uniform1i(u.earth,0);
      gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,texture);
      gl.bindVertexArray(mesh);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
      if(central){gl.enable(gl.CULL_FACE);gl.cullFace(gl.BACK);}
      for(const body of bodies(t)){
        if(giant&&body.kind==='earth'&&!stage.full)continue;
        gl.uniform1f(u.age,giant&&body.kind==='earth'?-1:age);
        gl.uniform1f(u.bodyScale,(body.radius??radius)/radius);
        gl.uniform3fv(u.contactLocal,giant?collision.map((x,i)=>x-body.center[i]):[-body.side*radius,0,0]);
        gl.uniform3fv(u.center,body.center);gl.uniform1f(u.side,body.side);gl.drawArrays(gl.TRIANGLES,0,points.length/9);
      }
      gl.disable(gl.CULL_FACE);
      if(central&&age>0&&age<2.4){
        gl.useProgram(crustChunks);gl.uniformMatrix4fv(chunkVp,false,stage.matrix);
        gl.uniform1f(chunkAge,age);gl.uniform3fv(chunkCenter,bodies(t)[1].center);
        gl.bindVertexArray(blank);gl.drawArraysInstanced(gl.TRIANGLES,0,24,190);
      }
      if(central&&!stage.study){
        gl.useProgram(foregroundDepth);gl.uniformMatrix4fv(foregroundVp,false,stage.matrix);
        gl.bindVertexArray(blank);gl.colorMask(false,false,false,false);
        gl.drawArrays(gl.TRIANGLES,0,6);gl.colorMask(true,true,true,true);
      }
      if(age<=0||age>2.25)return;
      if(giant&&!stage.full){use(debris,stage,age);gl.bindVertexArray(central?blank:mesh);gl.drawArraysInstanced(gl.TRIANGLES,0,central?24:12,48);}
      gl.depthMask(false);gl.bindVertexArray(blank);
      use(plume,stage,age);gl.uniform1f(plumeOffset,central?67:0);
      gl.drawArraysInstanced(gl.TRIANGLES,0,6,central?40:107);
      if(giant&&!stage.full){use(pressure,stage,age);gl.drawArrays(gl.TRIANGLES,0,180*6*2);}
      else if(!giant){use(wave,stage,age);gl.drawArrays(gl.TRIANGLES,0,180*6);}
      gl.blendFuncSeparate(gl.ONE,gl.ONE,gl.ZERO,gl.ONE);
      use(glow,stage,age);gl.drawArrays(gl.TRIANGLES,0,3);
      gl.depthMask(true);
    };
  }
  function makeTexture(gl,image){const t=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,t);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image);gl.generateMipmap(gl.TEXTURE_2D);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);return t;}
  async function create(mode,scene){
    if(mode==='story'){
      const wide=await create('wide',scene),arena=await create('arena',scene);
      const warm=document.createElement('canvas');warm.width=960;warm.height=400;
      arena.draw(warm.getContext('2d'),0);
      return {draw(ctx,t,camera){(shotAt(t).kind==='wide'?wide:arena).draw(ctx,t,camera);}};
    }
    const earth=new Image();earth.src='planet-collision/assets/earth.jpg';await earth.decode();
    const canvas=document.createElement('canvas');canvas.width=960;canvas.height=mode==='study'?540:400;
    const factory=(gl,p)=>mode==='study'||mode==='wide'?stage3d(gl,p,scene,canvas.height):createDragonArenaStage(gl,p,sample,null);
    const renderer=DragonBeamVolume.createStudy(canvas,factory,(gl,p)=>build(gl,p,makeTexture(gl,earth)),true);
    return {draw(ctx,t,camera='reference'){const frame=renderer.draw(t,{x:scene.casterX,y:scene.ground},{scene,camera:mode==='wide'?'full':camera});ctx.drawImage(frame,0,0);}};
  }
  window.PlanetCollision={create,createEncounter,layout,contact,arrivals,pushDirections,pushWeights,duration:4.1,bodies,giant,central,radius,collision,shots,shotAt,
    phases:[{time:0,label:giant?'远处异象':'两侧显现'},{time:1.30,label:central?'中央下砸':giant?'火星局部压近':'接近'},{time:contact,label:giant?'场外撞击':'接触'},
      {time:contact+.17,label:'熔融喷射'},{time:arrivals[0],label:'左侧受冲击'},
      {time:arrivals[1],label:'右侧受冲击'},{time:contact+.88,label:'壳体解体'},{time:3.7,label:'余烬退场'}].sort((a,b)=>a.time-b.time)};
})();
