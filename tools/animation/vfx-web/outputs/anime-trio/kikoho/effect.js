/* Kikoho: short air-pressure fronts and material displaced at the target.
   All coordinates are real scene units (y down), all state is time-derived. */
(() => {
  'use strict';
  const clamp=(x,a=0,b=1)=>Math.max(a,Math.min(b,x));
  const smooth=(a,b,x)=>{x=clamp((x-a)/(b-a));return x*x*(3-2*x);};
  const hash=n=>{const q=Math.sin(n*127.13+73.7)*43758.5453;return q-Math.floor(q);};
  const shots=[1.08,1.73,2.38],duration=4.8;
  const palmX=25,palmAboveFeet=54;
  const envelope=(a,r=.23)=>a<0?0:smooth(0,.018,a)*(1-smooth(.035,r,a));
  const height=t=>116*smooth(.29,.92,t)*(1-smooth(2.56,3.31,t));
  function state(t,s){
    const ground=s.ground??318,cx=s.casterX??245,tx=s.targetX??749;
    const dir=tx>=cx?1:-1,origin=[cx+dir*palmX,ground-palmAboveFeet-height(shots[0]),5];
    // Lock the impulse aim at its emission event. A moving target can evade it.
    const eventTarget=shots.map(time=>s.targetAt?.(time)??{x:tx,ground,z:18});
    const aim=eventTarget.map(p=>[p.x+(s.outcome==='miss'?dir*125:0), (p.ground??ground)-3,(p.z??18)+(s.outcome==='miss'?110:0)]);
    const pulses=shots.map((time,i)=>{
      const distance=Math.hypot(aim[i][0]-origin[0],aim[i][1]-origin[1],aim[i][2]-origin[2]);
      const arrival=time+clamp(distance/6000,.025,.12),a=t-arrival;
      return {time,arrival,a,aim:aim[i],power:envelope(a)};
    });
    let power=0,cast=0;for(const p of pulses){power=Math.max(power,p.power);cast=Math.max(cast,envelope(t-p.time,.15));}
    const active=t>0&&t<duration,charge=smooth(.54,.87,t)*(1-smooth(.96,1.1,t));
    const current=s.targetAt?.(t)??{x:tx,ground,z:18};
    const events=pulses.map((p,i)=>{
      const at=s.targetAt?.(p.arrival)??current;
      return {id:'pressure-'+i,time:p.arrival,point:p.aim,
        hit:s.outcome!=='miss'&&Math.hypot(at.x-p.aim[0],(at.z??18)-p.aim[2])<54};
    });
    const hit=events.some(event=>event.hit&&t>=event.time&&t<event.time+.34);
    const shake=active?power*Math.sin(t*103)*3.4:0;
    const casterGround=ground-height(t)-cast*6;
    const press=hit?power:0;
    return {active,origin,livePalm:[origin[0]-dir*cast*2,casterGround-palmAboveFeet,origin[2]],aim,pulses,power,cast,charge,dir,current,hit,
      clock:t,casterGround,casterPose:t<.24?'idle':t<.57?'charge':t<2.65?'tri':t<3.32?'recover':'idle',
      targetPose:hit?'hurt':'idle',targetX:current.x,characterLight:1+cast*.4+charge*.12,
      targetGround:(current.ground??ground)+press*7,
      targetLight:1+press*.40,lightTint:[1+power*.10,1-power*.05,1-power*.16],ambience:1-charge*.27+power*.09,
      cameraOffset:[shake,Math.cos(t*87)*power*1.8],casterOffset:-dir*cast*2,
      state:t<.57?'起势升空':t<1.04?'合掌瞄准':t<2.8?'气功炮 · 斜向下压三次':t<4.40?'碎石落下、方坑显露':'结束',
      events};
  }
  function inverse(matrix){
    const a=Array.from({length:4},(_,r)=>Array.from({length:8},(_,c)=>c<4?matrix[c*4+r]:+(c-4===r)));
    for(let c=0;c<4;c++){
      let pivot=c;for(let r=c+1;r<4;r++)if(Math.abs(a[r][c])>Math.abs(a[pivot][c]))pivot=r;
      [a[c],a[pivot]]=[a[pivot],a[c]];const divisor=a[c][c];if(Math.abs(divisor)<1e-12)throw Error('Singular Kikoho camera');
      for(let j=0;j<8;j++)a[c][j]/=divisor;
      for(let r=0;r<4;r++)if(r!==c){const k=a[r][c];for(let j=0;j<8;j++)a[r][j]-=k*a[c][j];}
    }
    return Float32Array.from(Array.from({length:16},(_,i)=>a[i%4][4+Math.floor(i/4)]));
  }
  function create(gl,compile,settings){
    const vao=gl.createVertexArray();
    const program=compile(gl,`#version 300 es
      void main(){const vec2 p[3]=vec2[3](vec2(-1,-1),vec2(3,-1),vec2(-1,3));gl_Position=vec4(p[gl_VertexID],0,1);}`,
      `#version 300 es
      precision highp float;
      uniform mat4 invVP;uniform vec3 eye,origin,livePalm,aim[3],boxLo,boxHi;
      uniform vec2 resolution;uniform float clock,charge,castPower,fade;
      uniform float pulseAge[3],launchAge[3];
      uniform vec4 dust[24],dustForm[24];
      uniform sampler2D sceneDepth;uniform bool hasDepth;
      out vec4 O;
      float h(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
      float noise(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1)),f.x),f.y),f.z);}
      vec2 hitbox(vec3 ro,vec3 rd){vec3 a=(boxLo-ro)/rd,b=(boxHi-ro)/rd,lo=min(a,b),hi=max(a,b);return vec2(max(max(lo.x,lo.y),lo.z),min(min(hi.x,hi.y),hi.z));}
      float env(float a){return smoothstep(0.,.018,a)*(1.-smoothstep(.035,.23,a))*step(0.,a);}
      vec4 field(vec3 p,float stepSize){
        float d=0.;vec3 material=vec3(0);float emission=0.;
        // Lit matter: rolling disconnected clumps, broad lower faces and torn edges.
        for(int i=0;i<24;i++){
          if(dust[i].w<.001)continue;
          vec3 q=(p-dust[i].xyz)/dustForm[i].xyz;float r=dot(q,q);
          if(r>1.5)continue;
          float n=noise(p*.052+vec3(float(i)*3.1,-clock*.24,clock*.11));
          float rho=(1.-smoothstep(.56,1.13,r+(n-.5)*.77))*dust[i].w;
          float lit=clamp(.63-q.y*.19-q.z*.11+noise(p*.025)*.15,.25,.9);
          vec3 col=mix(vec3(.17,.135,.115),vec3(.36,.30,.238),smoothstep(.39,.46,lit));
          col=mix(col,vec3(.62,.52,.39),smoothstep(.69,.76,lit));
          // Brief warm reflected light. Soil stays below the HDR bloom threshold.
          float flash=0.;for(int j=0;j<3;j++)flash=max(flash,env(pulseAge[j]));
          col+=vec3(.19,.10,.018)*flash*max(0.,1.-r);
          material+=col*rho;d+=rho;
        }
        if(d>0.)material/=d;
        for(int i=0;i<3;i++){
          float a=pulseAge[i],l=launchAge[i];
          if(l<0.||a>.44)continue;
          vec3 axis=normalize(aim[i]-origin),up=vec3(0,1,0),side=normalize(cross(axis,up));
          up=normalize(cross(side,axis));
          float transit=clamp(l/max(.025,l-a),0.,1.);
          vec3 center=mix(origin,aim[i],transit)+axis*max(0.,a)*63.;
          vec3 v=p-center;float along=dot(v,axis),y=dot(v,up),z=dot(v,side);
          float size=mix(19.,137.,sqrt(transit))*(1.+max(0.,a)*1.0);
          vec2 q=vec2(y,z)/vec2(size,size*.82);
          // A warped pressure membrane, open in broad sectors. No filled box or beam.
          float square=pow(pow(abs(q.x),4.)+pow(abs(q.y),4.),.25);
          float angle=atan(q.y,q.x);
          float ripple=sin(y*.045+z*.026-clock*16.)*22.+sin(z*.08-y*.02)*12.;
          float folded=along-ripple-square*square*18.+y*.18;
          float sheet=exp(-folded*folded/(46.+stepSize*stepSize*.12));
          sheet+=exp(-pow((folded+29.+y*.10)/10.,2.))*.65;
          sheet+=exp(-pow((folded-23.-y*.13)/7.,2.))*.40;
          float edge=exp(-pow((square-.88)/.12,2.));
          float split=.5+.5*sin(angle*5.4+float(i)*2.+square*3.);
          float holes=smoothstep(.26,.60,noise(vec3(y*.029,z*.036,float(i)*4.7+max(0.,a)*.7)));
          float ribs=pow(max(0.,sin(y*.058-z*.031+square*5.)),8.);
          float interior=ribs*(1.-smoothstep(.52,.96,square))*holes;
          float e=sheet*(edge*holes*smoothstep(.32,.69,split)*.075+interior);
          float life=a<0.?smoothstep(0.,.018,l):env(a);
          e*=life*(1.-smoothstep(.0,.23,max(0.,a))*.45);
          emission+=e*3.1;
          if(a>=0.){
            // The flash fans out at the floor. Broad torn pressure channels
            // descend along the attack axis while the ground ring outruns them.
            vec3 impact=p-aim[i];
            float height=max(0.,-impact.y);
            float peak=env(a);
            float spread=smoothstep(0.,.085,a);
            float horizontal=length(impact.xz/vec2(1.,.76));
            float axisHeight=-dot(impact,axis);
            vec3 axisDelta=impact+axis*axisHeight;
            float crossAxis=length(axisDelta);
            float flareScale=(55.+spread*46.)*(.72+.29*sin(height*.026+1.));
            float flare=exp(-pow(crossAxis/flareScale,2.)*2.14-height/(76.+spread*34.));
            float slashes=pow(.5+.5*sin(dot(impact,side)*.19+dot(impact,up)*.11-float(i)*2.1),8.);
            float breakup=smoothstep(.28,.73,noise(impact*.022+vec3(float(i)*4.7,-a*2.,.0)));
            float body=exp(-pow(axisHeight/72.,2.));
            float upper=exp(-pow((axisHeight-34.)/(88.+spread*38.),2.));
            float firstFlash=1.-smoothstep(.037,.092,a);
            emission+=peak*flare*(body*(.29+firstFlash*.83)+slashes*breakup*upper*3.4);
            float rimRadius=27.+a*712.;
            float rim=exp(-pow((horizontal-rimRadius)/(6.+a*28.),2.))*exp(-height/(7.+a*20.));
            emission+=rim*breakup*peak*2.7;
          }
          // Detached torn air streaks establish the direction of the impulse.
          // Their short tails move across the span; there is no occupied beam body.
          vec3 travel=p-origin;float x=dot(travel,axis),yy=dot(travel,up),zz=dot(travel,side);
          float distanceToAim=length(aim[i]-origin),fraction=clamp(x/distanceToAim,0.,1.);
          for(int j=0;j<6;j++){
            float id=float(j),head=min(distanceToAim+52.,max(0.,l-id*.004)*6200.);
            float tail=head-(56.+id*15.);
            float window=smoothstep(tail,tail+22.,x)*(1.-smoothstep(head-15.,head,x));
            float angle=id*2.399+float(i)*.71;
            float spread=mix(8.,78.,pow(fraction,.8));
            float curve=sin(fraction*5.+id)*fraction*(1.-fraction)*35.;
            vec2 delta=vec2(yy,zz)-vec2(cos(angle),sin(angle))*spread-vec2(curve,curve*.44);
            float streak=exp(-dot(delta,delta)/11.)*window;
            emission+=streak*1.65*(1.-smoothstep(.03,.17,max(0.,a)))*smoothstep(0.,.015,l);
          }
        }
        vec3 palm=p-livePalm;float rp=length(palm/vec3(13,15,12));
        float core=exp(-rp*rp*2.4)*(charge*.99+castPower*3.4);
        emission+=core;
        // The pressure is an emitting transparent material; dust has real extinction.
        vec3 glow=mix(vec3(1.,.39,.067),vec3(1.,.88,.46),clamp(emission*.40+.14,0.,1.))*emission;
        float extinction=d*.036+emission*.024;
        return vec4(material*d*.036+glow*.065,extinction);
      }
      void main(){
        vec2 uv=gl_FragCoord.xy/resolution;vec4 farP=invVP*vec4(uv*2.-1.,1,1);
        vec3 ray=normalize(farP.xyz/farP.w-eye);vec2 bounds=hitbox(eye,ray);
        float start=max(0.,bounds.x),finish=bounds.y;
        if(hasDepth){float dep=texture(sceneDepth,uv).r;if(dep<.999999){vec4 w=invVP*vec4(uv*2.-1.,dep*2.-1.,1);finish=min(finish,dot(w.xyz/w.w-eye,ray));}}
        if(finish<=start)discard;
        float stepSize=(finish-start)/72.;vec4 sum=vec4(0);
        for(int i=0;i<72;i++){
          vec3 p=eye+ray*(start+(float(i)+.5)*stepSize);
          vec4 f=field(p,stepSize);float alpha=1.-exp(-f.a*stepSize);
          vec3 col=f.rgb/max(f.a,.00001);
          sum.rgb+=(1.-sum.a)*col*alpha;sum.a+=(1.-sum.a)*alpha;
          if(sum.a>.99)break;
        }
        if(sum.a<.001)discard;O=sum*fade;
      }`);
    const names=['invVP','eye','origin','livePalm','aim[0]','boxLo','boxHi','resolution','clock','charge','castPower','fade','pulseAge[0]','launchAge[0]','dust[0]','dustForm[0]','sceneDepth','hasDepth'];
    const u=Object.fromEntries(names.map(n=>[n,gl.getUniformLocation(program,n)]));
    const groundProgram=compile(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 center;out vec2 uv;
      void main(){const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));uv=q[gl_VertexID];gl_Position=vp*vec4(center+vec3(uv.x*162.,-.65,uv.y*176.),1);}`,
      `#version 300 es
      precision highp float;in vec2 uv;uniform float age,flash,fade;out vec4 O;
      float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
      void main(){
        float jag=h(floor(uv*34.));
        float border=max(abs(uv.x),abs(uv.y))+(jag-.5)*.045;
        float pit=1.-smoothstep(.736,.768,border);
        float rim=smoothstep(.717,.77,border)*(1.-smoothstep(.80,.86,border));
        float rubble=h(floor(uv*43.)+19.);
        float ledge=rim*(.56+.36*rubble);
        float event=smoothstep(0.,.055,age)*(1.-smoothstep(2.65,3.62,age))*fade;
        float innerLip=smoothstep(.47,.73,border)*step(abs(uv.x)*.91,-uv.y);
        float strata=h(vec2(floor(uv.x*48.),floor(uv.y*13.)));
        vec3 deep=mix(vec3(.010,.009,.015),vec3(.25,.19,.133),innerLip*(.41+.59*strata));
        vec3 edge=mix(vec3(.19,.147,.121),vec3(.53,.47,.35),rubble);
        float fracture=pow(1.-abs(sin(uv.x*41.+uv.y*13.+jag*.45)),19.)*rim;
        vec3 col=deep*pit*.96+edge*ledge*(1.-pit)-vec3(fracture*.09)+vec3(.64,.25,.052)*flash*(rim+pit*.17);
        O=vec4(max(col,0.)*event,max(pit*.97,ledge)*event);
      }`);
    const gu=Object.fromEntries(['vp','center','age','flash','fade'].map(n=>[n,gl.getUniformLocation(groundProgram,n)]));
    const cutProgram=compile(gl,`#version 300 es
      layout(location=0)in vec3 position;layout(location=1)in vec4 ink;
      uniform mat4 vp;out vec4 color;
      void main(){color=ink;gl_Position=vp*vec4(position,1.);}`,`#version 300 es
      precision mediump float;in vec4 color;out vec4 O;
      void main(){O=vec4(color.rgb*color.a,color.a);}`);
    const cutMatrix=gl.getUniformLocation(cutProgram,'vp');
    const cutVao=gl.createVertexArray(),cutBuffer=gl.createBuffer();
    gl.bindVertexArray(cutVao);gl.bindBuffer(gl.ARRAY_BUFFER,cutBuffer);
    gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,3,gl.FLOAT,false,28,0);
    gl.enableVertexAttribArray(1);gl.vertexAttribPointer(1,4,gl.FLOAT,false,28,12);
    function drawCuts(s,stage){
      const vertices=[];
      for(const [shot,pulse] of s.pulses.entries()){
        const a=pulse.a;
        if(a<0||a>.27)continue;
        const [x,y,z]=pulse.aim;
        for(let i=0;i<16;i++){
          const seed=i+shot*43;
          const age=a-hash(seed+105)*.082;
          if(age<0)continue;
          const light=smooth(0,.016,age)*(1-smooth(.058,.185,age));
          const zOffset=(hash(seed+62)-.5)*171;
          const xOffset=(hash(seed+53)-.5)*195;
          const reach=67+hash(seed+89)*128;
          const fall=Math.min(1,age/.083);
          const tip=[x+xOffset-s.dir*(1-fall)*49,y-5-(1-fall)*81,z+zOffset];
          const start=[tip[0]-s.dir*reach*.77,tip[1]-reach*.62,tip[2]-17+(hash(seed+24)-.5)*20];
          const width=1.9+hash(seed+92)*6.8;
          const center=[start[0]*.42+tip[0]*.58,start[1]*.42+tip[1]*.58,start[2]*.42+tip[2]*.58];
          const left=[center[0]-width,center[1]+s.dir*width,center[2]-width*.7];
          const right=[center[0]+width,center[1]-s.dir*width,center[2]+width*.7];
          const hue=i%4===0?[1.89,.57,.12]:[2.14,1.10,.39];
          const v=(p,a)=>[...p,...hue,a];
          vertices.push(...v(start,0),...v(left,0),...v(center,light*.82),
            ...v(start,0),...v(center,light*.82),...v(right,0),
            ...v(tip,0),...v(center,light*.82),...v(left,0),
            ...v(tip,0),...v(right,0),...v(center,light*.82));
        }
      }
      if(!vertices.length)return;
      gl.useProgram(cutProgram);gl.bindVertexArray(cutVao);
      gl.bindBuffer(gl.ARRAY_BUFFER,cutBuffer);
      gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(vertices),gl.DYNAMIC_DRAW);
      gl.uniformMatrix4fv(cutMatrix,false,stage.matrix);
      gl.drawArrays(gl.TRIANGLES,0,vertices.length/7);
    }
    const rockProgram=compile(gl,`#version 300 es
      layout(location=0)in vec3 vertex;uniform mat4 vp;
      uniform vec3 center,size;uniform float spin;out vec3 shape;
      void main(){
        shape=vertex;
        float c=cos(spin),s=sin(spin);vec3 p=vertex*size;
        p.xz=mat2(c,s,-s,c)*p.xz;p.xy=mat2(c,s,-s,c)*p.xy;
        gl_Position=vp*vec4(center+p,1.);
      }`,`#version 300 es
      precision mediump float;
      uniform vec3 tone;uniform float alpha;in vec3 shape;out vec4 O;
      void main(){
        vec3 n=normalize(cross(dFdx(shape),dFdy(shape)));
        O=vec4(tone*(.63+.58*abs(dot(n,vec3(.48,-.75,-.44))))*alpha,alpha);
      }`);
    const ru=Object.fromEntries(['vp','center','size','spin','tone','alpha'].map(n=>[n,gl.getUniformLocation(rockProgram,n)]));
    const rockVao=gl.createVertexArray(),rockBuffer=gl.createBuffer();
    const points=[[-.75,.21,-.54],[.79,.45,-.51],[.55,.51,.67],[-.67,-.08,.63],[.13,-.87,-.18],[-.12,.79,.10]];
    const faces=[[0,1,4],[1,2,4],[2,3,4],[3,0,4],[1,0,5],[2,1,5],[3,2,5],[0,3,5]];
    gl.bindVertexArray(rockVao);gl.bindBuffer(gl.ARRAY_BUFFER,rockBuffer);
    gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(faces.flatMap(face=>face.flatMap(i=>points[i]))),gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,3,gl.FLOAT,false,0,0);
    function drawRubble(pulses,stage,ground,fade){
      gl.useProgram(rockProgram);gl.bindVertexArray(rockVao);
      gl.uniformMatrix4fv(ru.vp,false,stage.matrix);
      for(const [shot,pulse] of pulses.entries()){
        if(pulse.a<0||pulse.a>2.35)continue;
        for(let i=0;i<24;i++){
          const seed=i+shot*71;
          const age=pulse.a-.015-hash(seed+512)*.14;
          if(age<0)continue;
          const a=hash(seed+14)*Math.PI*2,rx=Math.cos(a),rz=Math.sin(a);
          const launchRadius=27+hash(seed+8)*83;
          const speed=54+hash(seed+61)*188;
          const velocity=112+hash(seed+22)*253;
          const flight=2*velocity/720;
          const elapsed=Math.min(age,flight);
          const peg=launchRadius+speed*elapsed;
          const size=3+Math.pow(hash(seed+121),2)*15;
          const y=ground-size*.42-velocity*elapsed+360*elapsed*elapsed;
          const alpha=(1-smooth(.74,2.23,age))*fade;
          const flash=1-smooth(.045,.23,age);
          const shade=.73+hash(seed+29)*.37;
          gl.uniform3f(ru.center,pulse.aim[0]+rx*peg,y,pulse.aim[2]+rz*peg*.75);
          gl.uniform3f(ru.size,size*(.65+hash(seed+38)*.91),size*(.60+hash(seed+49)*.82),size*.73);
          gl.uniform1f(ru.spin,seed*1.04+elapsed*(hash(seed+73)-.5)*17);
          gl.uniform3f(ru.tone,(.44+flash*.36)*shade,(.36+flash*.15)*shade,(.28+flash*.029)*shade);
          gl.uniform1f(ru.alpha,alpha);
          gl.drawArrays(gl.TRIANGLES,0,faces.length*3);
        }
      }
    }
    return (time,stage,_hidden,depthTexture)=>{
      const t=stage.clock??time,s=state(t,settings);if(!s.active)return;
      const dust=[],forms=[];const endFade=1-smooth(4.3,4.8,t);
      for(let i=0;i<24;i++){
        const shot=Math.floor(i/8),id=i%8,p=s.pulses[shot],a=p.a-(hash(i+5)*.10);
        const theta=(id/8)*Math.PI*2+hash(i+81)*.35;
        const life=clamp(a/1.95),live=a>=0&&life<1;
        const outward=(1-Math.exp(-Math.max(0,a)*2.1))*75;
        const square=1/Math.max(Math.abs(Math.cos(theta)),Math.abs(Math.sin(theta)));
        const px=p.aim[0]+Math.cos(theta)*square*(55+outward)*(1+hash(i+14)*.22);
        const pz=p.aim[2]+Math.sin(theta)*square*(43+outward*.72);
        const rise=(40+hash(i+6)*50)*Math.max(0,a)-30*a*a;
        const py=(settings.ground??318)-Math.max(9,rise)-9;
        const radius=(14+hash(i+17)*12)*(0.3+smooth(0,.17,a))*(1+life*.6);
        const opacity=live?smooth(0,.08,a)*(1-smooth(.42,1,life))*.76*endFade:0;
        dust.push(px,py,pz,opacity);
        forms.push(radius*(1.05+hash(i+23)*.4),radius*(.65+hash(i+29)*.6),radius*(.8+hash(i+32)*.5),0);
      }
      const fade=endFade;
      gl.bindVertexArray(vao);gl.disable(gl.CULL_FACE);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false);
      gl.enable(gl.DEPTH_TEST);gl.useProgram(groundProgram);gl.uniformMatrix4fv(gu.vp,false,stage.matrix);
      const footprints=[];
      for(const pulse of [...s.pulses].reverse()){
        if(pulse.a<=0||footprints.some(p=>Math.hypot(p[0]-pulse.aim[0],p[2]-pulse.aim[2])<35))continue;
        footprints.push(pulse.aim);
        gl.uniform3fv(gu.center,[pulse.aim[0],settings.ground??318,pulse.aim[2]]);
        gl.uniform1f(gu.age,pulse.a);gl.uniform1f(gu.flash,pulse.power);
        gl.uniform1f(gu.fade,fade);gl.drawArrays(gl.TRIANGLES,0,6);
      }
      gl.disable(gl.DEPTH_TEST);gl.useProgram(program);gl.uniformMatrix4fv(u.invVP,false,inverse(stage.matrix));gl.uniform3fv(u.eye,stage.eye);
      gl.uniform3fv(u.origin,s.origin);gl.uniform3fv(u.livePalm,s.livePalm);gl.uniform3fv(u['aim[0]'],s.aim.flat());gl.uniform2f(u.resolution,gl.drawingBufferWidth,gl.drawingBufferHeight);
      gl.uniform3fv(u.boxLo,[Math.min(s.origin[0]-48,...s.aim.map(p=>p[0]-250)),(settings.ground??318)-320,Math.min(-170,...s.aim.map(p=>p[2]-200))]);
      gl.uniform3fv(u.boxHi,[Math.max(s.origin[0]+24,...s.aim.map(p=>p[0]+220)),(settings.ground??318)+6,Math.max(170,...s.aim.map(p=>p[2]+190))]);
      gl.uniform1f(u.clock,t);gl.uniform1f(u.charge,s.charge);gl.uniform1f(u.castPower,s.cast);gl.uniform1f(u.fade,fade);
      gl.uniform1fv(u['pulseAge[0]'],s.pulses.map(p=>p.a));gl.uniform1fv(u['launchAge[0]'],shots.map(a=>t-a));
      gl.uniform4fv(u['dust[0]'],dust);gl.uniform4fv(u['dustForm[0]'],forms);
      gl.activeTexture(gl.TEXTURE4);gl.bindTexture(gl.TEXTURE_2D,depthTexture??null);gl.uniform1i(u.sceneDepth,4);gl.uniform1i(u.hasDepth,+!!depthTexture);
      gl.drawArrays(gl.TRIANGLES,0,3);
      gl.enable(gl.DEPTH_TEST);
      drawCuts(s,stage);
      drawRubble(s.pulses,stage,settings.ground??318,fade);
      gl.depthMask(true);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);gl.bindVertexArray(null);
    };
  }
  window.AnimeTrioEffects??={};
  window.AnimeTrioEffects.kikoho={title:'气功炮',duration,normalCaster:true,
    phases:[{time:0,label:'准备'},{time:.88,label:'悬空合掌'},{time:1.20,label:'第一压'},{time:1.85,label:'第二压'},{time:2.50,label:'第三压'},{time:3.48,label:'方坑与落石'},{time:4.8,label:'结束'}],
    sample:state,create};
})();
