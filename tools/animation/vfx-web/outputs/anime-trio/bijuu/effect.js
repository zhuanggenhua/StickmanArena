/* 142 尾兽玉：半首显现、压缩暗球、短促出射与分层爆发。 */
(() => {
  'use strict';
  const clamp=(x,a=0,b=1)=>Math.max(a,Math.min(b,x));
  const smooth=(a,b,x)=>{x=clamp((x-a)/(b-a));return x*x*(3-2*x);};
  const launch=2.12, speed=1110, duration=5.85;
  const form={mouthX:96.2,mouthHeight:70.68,width:1240,height:620,mouthU:.935,mouthV:.682,depth:11};
  const flightRadius=39;
  const hash=n=>{const v=Math.sin(n*127.17+31.7)*43758.5453;return v-Math.floor(v);};
  function radius(t){return 43*smooth(.88,1.58,t)-4*smooth(1.63,2.06,t);}
  function sample(t,s){
    const g=s.ground??318,cx=s.casterX??245,tx=s.targetX??749;
    const targetAt=u=>s.targetAt?s.targetAt(u):{x:tx,ground:g,z:18};
    const reveal=smooth(.39,.89,t),withdraw=smooth(launch+.015,2.49,t);
    const mouthY=g-form.mouthHeight;
    const mouth=[cx+form.mouthX-56*(1-reveal)-91*withdraw,mouthY,form.depth];
    const shotMouth=[cx+form.mouthX,mouthY,form.depth];
    const origin=[shotMouth[0]+flightRadius+6,shotMouth[1],shotMouth[2]];
    const r=t<launch?radius(t):flightRadius;
    let hit=null;
    // Replay the same fixed simulation steps on every seek. No wall-clock state.
    if(s.outcome!=='miss')for(let u=launch;u<=t;u+=1/240){
      const target=targetAt(u),x=origin[0]+speed*(u-launch),dy=(target.ground??g)-58-origin[1],dz=(target.z??18)-origin[2];
      if(Math.hypot(x-target.x,dy,dz)<=60){hit={time:u,x:x+24,y:origin[1],z:origin[2],targetX:target.x};break;}
    }
    const a=hit?t-hit.time:-1,target=targetAt(t),active=t>0&&t<duration;
    const beast=reveal*(1-withdraw);
    const charge=active&&t>=.78&&t<launch,ballAlive=active&&!hit&&t>=.78&&(t<launch||origin[0]+speed*(t-launch)<1100);
    const ball=charge?[mouth[0]+r+6,mouth[1],mouth[2]]:[origin[0]+speed*(t-launch),origin[1],origin[2]];
    const power=active&&a>=0?Math.exp(-a*1.9)*smooth(0,.022,a)*(1-smooth(1.35,2.3,a)):0;
    const veilEnd=hit?smooth(.24,1.52,a):smooth(2.61,3.28,t);
    const veil=smooth(.27,.77,t)*(1-veilEnd);
    const chargeShade=smooth(.44,.98,t)*(1-smooth(2.11,2.46,t));
    const gathering=(smooth(.56,.94,t)*.51+smooth(1.02,1.17,t)*.49)*(1-smooth(1.22,1.75,t));
    const state=t<.39?'普通形态':t<.89?'金色半首探出':t<launch?'口前汇聚并压成暗球':
      ballAlive?'暗球离口飞行':a>=0&&a<.27?'首触白闪':a>=.27&&a<.83?'斜向冲击掠过爆心':a>=.83&&a<2.45?'碎石落下、余火贴地散开':'收势';
    return {clock:t,casterPose:t>=.39&&t<2.55?'tense':'idle',targetPose:a>=0&&a<.7?'hurt':'idle',
      targetX:target.x,targetGround:target.ground??g,ambience:1-.24*veil-.32*chargeShade-.12*power,characterLight:1+.19*beast,targetLight:1+.36*power,
      lightTint:[1-.14*veil-.12*chargeShade,1-.13*veil-.18*chargeShade,1-.14*power],cameraOffset:power?[Math.sin(a*91)*power*3.2,Math.cos(a*77)*power*2.1]:[0,0],state,
      bijuu:{active,beast,reveal,withdraw,gathering,charge,ballAlive,ball,r,hit,age:a,ground:g,mouth,shotMouth,target,event:hit?'impact':charge?'gather':ballAlive?'flight':'clear'}};
  }
  function inverse(m){const a=Array.from({length:4},(_,r)=>Array.from({length:8},(_,c)=>c<4?m[c*4+r]:+(c-4===r)));for(let c=0;c<4;c++){let p=c;for(let r=c+1;r<4;r++)if(Math.abs(a[r][c])>Math.abs(a[p][c]))p=r;[a[c],a[p]]=[a[p],a[c]];const d=a[c][c];for(let j=0;j<8;j++)a[c][j]/=d;for(let r=0;r<4;r++)if(r!==c){const f=a[r][c];for(let j=0;j<8;j++)a[r][j]-=f*a[c][j];}}return Float32Array.from(Array.from({length:16},(_,i)=>a[i%4][4+Math.floor(i/4)]));}
  function create(gl,compile,settings){
    const vao=gl.createVertexArray();
    const pg=compile(gl,`#version 300 es
      void main(){const vec2 p[3]=vec2[3](vec2(-1,-1),vec2(3,-1),vec2(-1,3));gl_Position=vec4(p[gl_VertexID],0,1);}`,
      `#version 300 es
      precision highp float;precision highp sampler3D;
      uniform mat4 invVP;uniform vec3 eye,center;uniform vec2 resolution;
      uniform sampler2D sceneDepth;uniform sampler3D noiseTex;
      uniform float clock,age,radius,ground;uniform int mode,hasDepth;
      out vec4 O;
      float noise(vec3 p){return texture(noiseTex,p/48.).r;}
      float fbm(vec3 p){return .68*noise(p)+.24*noise(p*2.03+17.3)+.08*noise(p*4.07+11.8);}
      float joinFields(float a,float b,float width){
        float blend=max(width-abs(a-b),0.)/width;
        return min(a,b)-blend*blend*width*.25;
      }
      float gatheringShape(vec3 p,float merged){
        float gap=1.-merged;
        float turn=(clock-1.2)*1.9;
        vec2 diagonal=vec2(cos(turn+.78),-sin(turn+.78));
        vec3 lead=vec3(diagonal*gap*(radius*.47+11.),-9.*gap);
        vec3 rear=vec3(-diagonal*gap*(radius*.61+12.),4.*gap);
        vec3 third=vec3(gap*vec2(5.,radius*.30+8.),12.*gap);
        float shell=length(p)-radius*(.51+.49*merged);
        shell=joinFields(shell,length(p-lead)-radius*.54,3.+5.*merged);
        shell=joinFields(shell,length(p-rear)-radius*.69,3.+5.*merged);
        shell=joinFields(shell,length(p-third)-radius*.50,3.+5.*merged);
        return shell;
      }
      vec2 box(vec3 ro,vec3 rd,vec3 extent){vec3 a=(-extent-ro)/rd,b=(extent-ro)/rd;vec3 mn=min(a,b),mx=max(a,b);return vec2(max(max(mn.x,mn.y),mn.z),min(min(mx.x,mx.y),mx.z));}
      float coreShape(vec3 p){
        float grow=1.-exp(-max(age,0.)*18.);
        vec3 q=p-vec3(6.,-min(age*153.,82.),0.);
        float shrink=1.-.64*smoothstep(.34,.85,age);
        return length(q/vec3(1.,1.23,.79))-(36.+75.*grow)*shrink+sin(q.y*.05+q.x*.028)*5.*grow;
      }
      float fireShape(vec3 p){
        float base=coreShape(p);
        for(int i=0;i<7;i++){
          float f=float(i),an=f*2.39996+.77;
          float delay=mod(f*19.,13.)*.010;
          float elapsed=max(0.,age-delay);
          float open=1.-exp(-elapsed*(10.+mod(f,3.)*2.));
          float settle=smoothstep(.30+delay,.72+delay,age);
          vec3 dir=normalize(vec3(cos(an),-.77+.43*sin(an*1.4),sin(an)));
          vec3 offset=dir*(49.+mod(f*21.,49.))*open+vec3(dir.x*settle*42.,-min(elapsed*106.,71.),dir.z*settle*25.);
          vec3 q=(p-offset)/vec3(1.16,1.14+mod(f,3.)*.26,.84);
          float rr=(32.+mod(f*17.,30.))*open*(1.-.68*settle);
          vec3 u=normalize(q+vec3(.001));
          float lip=sin(u.y*9.+u.x*6.-u.z*4.+f)+.5*sin(u.x*18.+u.y*7.+f);
          float d=length(q)-rr+lip*4.*open;
          // A tapered radial split lets the brighter interior show through.
          float seam=dot(u,normalize(vec3(cos(an+.8),.33,sin(an+.8))));
          float gap=(.044+.060*smoothstep(.21,.55,elapsed))-abs(seam+.20);
          d=max(d,gap*38.*smoothstep(.075,.24,elapsed)-(1.-smoothstep(.09,.23,elapsed))*10.);
          float join=max(17.-abs(base-d),0.)/17.;
          base=min(base,d)-join*join*4.25;
        }
        return base;
      }
      float smokeShape(vec3 p){
        float rise=max(0.,age-.38),spread=1.-exp(-rise*1.7);
        float a=atan(p.z,p.x),r=length(p.xz/vec2(1.,.74)),h=ground-center.y-p.y;
        float flank=sin(a*3.+.66)+.45*sin(a*7.-rise*2.);
        float radius=55.+spread*155.+14.*flank;
        float curl=1.-smoothstep(1.0,1.88,age);
        float splits=sin(a*5.+rise*2.)+.35*sin(a*10.+rise*4.-1.);
        float breakApart=smoothstep(.83,1.65,age);
        float crest=(.5+.5*sin(a*6.-rise*3.))*curl;
        float rim=length(vec2((r-radius)*(.74+.34*spread),(h-11.-flank*6.-crest*31.)*.86))-(6.+9.*curl);
        return max(rim,(splits-.3+1.12*breakApart)*29.);
      }
      void main(){
        vec2 uv=gl_FragCoord.xy/resolution;vec4 far=invVP*vec4(uv*2.-1.,1,1);vec3 rd=normalize(far.xyz/far.w-eye),ro=eye-center;
        float flight=smoothstep(0.,.060,age);
        vec3 ballScale=vec3(1.+.46*flight,1.-.15*flight,1.-.15*flight);
        float merged=smoothstep(1.34,1.67,clock);
        vec3 hazeScale=vec3(172.,159.,144.);
        vec3 extent=mode==2?hazeScale*2.1:mode==0?radius*ballScale+8.+24.*(1.-merged):vec3(325.,410.,310.);
        vec2 interval=box(ro,rd,extent);float begin=max(interval.x,0.),end=interval.y;if(begin>=end)discard;
        if(hasDepth==1){float d=texture(sceneDepth,uv).r;if(d<.999999){vec4 p=invVP*vec4(uv*2.-1.,d*2.-1.,1);end=min(end,dot(p.xyz/p.w-eye,rd));}}
        if(begin>=end)discard;
        if(mode==2){
          vec3 p=ro/hazeScale,v=rd/hazeScale;
          float t=clamp(-dot(p,v)/dot(v,v),begin,end);
          vec3 offset=p+v*t;
          float r2=dot(offset,offset);
          float falloff=1.-smoothstep(1.25,2.6,r2);
          float angle=atan(offset.y,offset.x);
          float rays=pow(.5+.5*cos(angle*6.+1.1*sin(angle*3.)-clock*.7),3.);
          float soft=exp(-r2*(2.44-.59*rays));
          float centerGlow=exp(-r2*11.);
          float clouds=fbm(offset*6.+vec3(clock*.6,-clock*.3,8.));
          float reach=soft*(.68+clouds*.51)*falloff;
          float alpha=age*reach*.61;
          vec3 color=age*(reach*vec3(.42,.32,.71)+centerGlow*vec3(.78,.56,1.04));
          O=vec4(color,alpha);return;
        }
        if(mode==0){
          vec3 quietOrigin=ro/ballScale,quietRay=rd/ballScale;
          vec3 p,n;
          if(merged<1.){
            float entry=begin;
            float gap=0.;
            for(int i=0;i<42;i++){
              gap=gatheringShape(ro+rd*entry,merged);
              if(gap<.25||entry>=end)break;
              entry+=max(.15,gap*.86);
            }
            if(gap>=.25||entry>=end)discard;
            p=ro+rd*entry;
            const vec3 delta=vec3(.45,0.,0.);
            n=normalize(vec3(gatheringShape(p+delta.xyy,merged)-gatheringShape(p-delta.xyy,merged),
              gatheringShape(p+delta.yxy,merged)-gatheringShape(p-delta.yxy,merged),
              gatheringShape(p+delta.yyx,merged)-gatheringShape(p-delta.yyx,merged)));
          }else{
            float aa=dot(quietRay,quietRay),b=dot(quietOrigin,quietRay),c=dot(quietOrigin,quietOrigin)-radius*radius;
            float h=b*b-aa*c;if(h<0.)discard;
            float near=(-b-sqrt(h))/aa,farHit=(-b+sqrt(h))/aa;
            float entry=max(begin,near);if(entry>=min(end,farHit))discard;
            p=(ro+rd*entry)/ballScale;
            n=normalize(p);
          }
          float lit=max(0.,dot(n,normalize(vec3(-.4,-.65,-.8))));
          vec3 flow=p*.026+vec3(clock*.07,-clock*.13,clock*.095);float cloud=fbm(flow);
          float face=max(0.,dot(-normalize(quietRay),n));
          float fissure=sin(n.y*18.+n.x*12.+cloud*17.)*sin(n.z*15.-n.y*8.-clock*6.);
          float ash=smoothstep(.26,.74,cloud);
          vec3 color=vec3(.006,.003,.017)+vec3(.057,.018,.115)*ash*(.4+.6*lit);
          color+=pow(1.-face,4.)*vec3(.056,.023,.133)*(.4+.6*ash);
          float heat=pow(face,7.)*(.63+.37*fissure);
          float molten=smoothstep(.28,.81,heat);
          color+=mix(vec3(.13,.026,.12),vec3(1.34,.39,.116),molten)*heat;
          color+=pow(face,24.)*vec3(2.88,1.85,.87)*(.76+.24*fissure);
          color+=smoothstep(.32,.82,fissure)*pow(face,6.)*vec3(.59,.34,.15);
          color+=flight*pow(max(n.x,0.),4.)*vec3(.65,.26,.13);
          vec3 coreOffset=ro+rd*clamp(-dot(ro,rd),begin,end);
          float brightCenter=exp(-dot(coreOffset,coreOffset)/max(8.,radius*radius*.26));
          float warm=smoothstep(1.21,1.51,clock);
          vec3 coreGlow=mix(vec3(.31,.19,.45),vec3(1.75,.60,.23),warm);
          vec3 violetShell=vec3(.038,.019,.077)+vec3(.079,.045,.12)*ash+coreGlow*brightCenter;
          color=mix(violetShell,color,smoothstep(.49,1.,merged));
          O=vec4(color,1.);return;
        }
        float ds=(end-begin)/88.;vec4 acc=vec4(0.);
        bool fireSeen=false;
        float fireFade=1.-smoothstep(.48,.99,age);
        float dustFade=smoothstep(.11,.44,age)*(1.-smoothstep(1.04,2.20,age));
        for(int i=0;i<88;i++){
          float t=begin+(float(i)+.5)*ds;vec3 p=ro+rd*t;
          if(p.y+center.y>ground+.5)continue;
          float dustDistance=dustFade>.001?smokeShape(p):90.;
          if(dustDistance<23.){
            float winds=noise(p*.05+vec3(age*.7,-age,age*.29));
            float dust=(1.-smoothstep(-3.,23.,dustDistance+8.*winds))*dustFade*ds*.013;
            float warm=.6*exp(-length(p.xz)/180.)*(1.-smoothstep(.67,1.35,age));
            vec3 shade=mix(vec3(.19,.17,.19),vec3(.52,.34,.19),warm);
            acc+=vec4(shade*dust,dust)*(1.-acc.a);
          }
          if(fireSeen||fireFade<=.001||fireShape(p)>0.)continue;
          float lo=max(begin,t-ds),hi=t;
          for(int j=0;j<6;j++){
            float m=(lo+hi)*.5;vec3 q=ro+rd*m;
            if(fireShape(q)<=0.)hi=m;else lo=m;
          }
          p=ro+rd*hi;
          float band=sin(p.y*.021+p.x*.017-p.z*.019-age*3.8)+.64*sin(p.x*.013+p.z*.021+1.2);
          float notch=sin(p.x*.041-p.z*.025+p.y*.018-age*6.);
          fireSeen=true;
          float white=1.-smoothstep(.13,.34,age);
          vec3 axis=normalize(p-vec3(0,-min(age*81.,66.),0)+vec3(.001));
          float ribbon=sin(axis.x*7.+axis.z*8.+.7*sin(axis.y*11.)-age*4.);
          float face=axis.y*.14+axis.z*.11+band*.40+ribbon*.39;
          vec3 color=mix(vec3(.29,.041,.054),vec3(1.27,.26,.091),smoothstep(-.41,-.32,face));
          color=mix(color,vec3(1.95,.67,.23),smoothstep(-.08,.045,face));
          color=mix(color,vec3(2.23,1.54,.73),smoothstep(.29,.39,face));
          color=mix(color,vec3(.18,.034,.06),smoothstep(.94,1.,notch)*smoothstep(.17,.44,age)*.55);
          float core=1.-smoothstep(1.,8.,abs(coreShape(p)));
          color=mix(color,vec3(2.95,2.20,1.34),core*(.50+.46*smoothstep(-.4,.63,band)));
          color=mix(color,vec3(4.25,3.64,2.70),white*.91);
          float alpha=fireFade*.97;
          acc+=vec4(color*alpha,alpha)*(1.-acc.a);
          if(acc.a>.985)break;
        }
        if(acc.a<.004)discard;O=acc;
      }`);
    const names=['invVP','eye','center','resolution','sceneDepth','noiseTex','clock','age','radius','ground','mode','hasDepth'];
    const u=Object.fromEntries(names.map(n=>[n,gl.getUniformLocation(pg,n)]));
    const size=48,raw=new Uint8Array(size**3);for(let i=0;i<raw.length;i++)raw[i]=Math.floor(hash(i)*255);
    const tex=gl.createTexture();gl.bindTexture(gl.TEXTURE_3D,tex);gl.texImage3D(gl.TEXTURE_3D,0,gl.R8,size,size,size,0,gl.RED,gl.UNSIGNED_BYTE,raw);
    for(const axis of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T,gl.TEXTURE_WRAP_R])gl.texParameteri(gl.TEXTURE_3D,axis,gl.REPEAT);
    gl.texParameteri(gl.TEXTURE_3D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_3D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
    const mesh=compile(gl,`#version 300 es
      precision highp float;layout(location=0)in vec3 vertex;uniform mat4 vp;uniform vec3 position,scale;uniform float rotation;out vec3 normal;
      void main(){float c=cos(rotation),s=sin(rotation);mat3 R=mat3(c,s,0,-s,c,0,0,0,1);vec3 q=R*vertex;normal=normalize(q);gl_Position=vp*vec4(position+q*scale,1);}`,
      `#version 300 es
      precision highp float;in vec3 normal;uniform vec4 color;uniform int material;out vec4 O;
      void main(){float light=.35+.65*max(0.,dot(normal,normalize(vec3(-.6,-1.,-.7))));vec3 c=material==0?color.rgb:color.rgb*light;O=vec4(c*color.a,color.a);}`);
    const mu=Object.fromEntries(['vp','position','scale','rotation','color','material'].map(n=>[n,gl.getUniformLocation(mesh,n)]));
    const verts=[];const tri=(a,b,c)=>verts.push(...a,...b,...c);
    const top=[0,-1,0],bottom=[0,1,0],ring=[[1,0,0],[0,0,1],[-1,0,0],[0,0,-1]];
    for(let i=0;i<4;i++){tri(top,ring[i],ring[(i+1)%4]);tri(bottom,ring[(i+1)%4],ring[i]);}
    const meshVAO=gl.createVertexArray();gl.bindVertexArray(meshVAO);const buffer=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,buffer);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(verts),gl.STATIC_DRAW);gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,3,gl.FLOAT,false,0,0);
    function shape(pos,scale,color,rotation=0,material=0){gl.uniform3fv(mu.position,pos);gl.uniform3fv(mu.scale,scale);gl.uniform4fv(mu.color,color);gl.uniform1f(mu.rotation,rotation);gl.uniform1i(mu.material,material);gl.drawArrays(gl.TRIANGLES,0,verts.length/3);}
    const mantleProgram=compile(gl,`#version 300 es
      layout(location=0) in vec3 position;
      layout(location=1) in vec4 paint;
      uniform mat4 vp;uniform vec3 anchor;
      out vec4 ink;
      void main(){ink=paint;gl_Position=vp*vec4(anchor+position,1.);}`,
      `#version 300 es
      precision highp float;in vec4 ink;out vec4 O;
      void main(){O=vec4(ink.rgb*ink.a,ink.a);}`);
    const mantleVp=gl.getUniformLocation(mantleProgram,'vp');
    const mantleAnchor=gl.getUniformLocation(mantleProgram,'anchor');
    const mantleVao=gl.createVertexArray(),mantleBuffer=gl.createBuffer();
    gl.bindVertexArray(mantleVao);gl.bindBuffer(gl.ARRAY_BUFFER,mantleBuffer);
    for(const [slot,count,offset] of [[0,3,0],[1,4,12]]){
      gl.enableVertexAttribArray(slot);gl.vertexAttribPointer(slot,count,gl.FLOAT,false,28,offset);
    }
    function drawPaint(data,stage,anchor){
      gl.useProgram(mantleProgram);gl.bindVertexArray(mantleVao);
      gl.bindBuffer(gl.ARRAY_BUFFER,mantleBuffer);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(data),gl.DYNAMIC_DRAW);
      gl.uniformMatrix4fv(mantleVp,false,stage.matrix);
      gl.uniform3fv(mantleAnchor,anchor);
      gl.enable(gl.DEPTH_TEST);gl.depthMask(false);gl.disable(gl.CULL_FACE);
      gl.drawArrays(gl.TRIANGLES,0,data.length/7);
    }
    const shellArt=settings.artwork?.['kurama-side-v1'];
    if(!shellArt)throw Error('九喇嘛侧身素材缺失');
    const formProgram=compile(gl,`#version 300 es
      uniform mat4 vp;
      uniform vec3 start;
      uniform vec2 size;
      out vec2 uv;
      void main(){
        const vec2 vertices[6]=vec2[6](vec2(0,0),vec2(1,0),vec2(1,1),vec2(0,0),vec2(1,1),vec2(0,1));
        uv=vertices[gl_VertexID];
        gl_Position=vp*vec4(start+vec3(uv*size,0.),1.);
      }`, `#version 300 es
      precision highp float;
      uniform sampler2D art;
      uniform float time, reveal, exitForm;
      in vec2 uv;
      out vec4 O;
      void main(){
        vec4 base=texture(art,uv);
        if(base.a<.012)discard;
        // Only the forward head is exposed. This local mask travels with the art
        // and works independently of the framing in either camera.
        float back=.72+.10*smoothstep(.54,.83,uv.y);
        float cut=back+.19*(1.-reveal)+.08*exitForm;
        float flow=.010*sin(uv.y*57.-time*16.)+.007*sin(uv.y*113.+time*10.);
        float edge=uv.x+flow-cut;
        float mask=smoothstep(0.,.064,edge)*(1.-smoothstep(.805,.847,uv.y));
        float rim=smoothstep(0.,.025,edge)*(1.-smoothstep(.025,.076,edge));
        float alpha=base.a*mask*reveal*(1.-exitForm);
        if(alpha<.005)discard;
        float flare=(1.-smoothstep(.51,.94,reveal))*.44;
        vec3 rgb=base.rgb*(1.13+flare)+vec3(1.18,.53,.11)*rim*.77;
        O=vec4(rgb*alpha,alpha);
      }`);
    const formUniforms=Object.fromEntries(['vp','start','size','art','time','reveal','exitForm'].map(n=>[n,gl.getUniformLocation(formProgram,n)]));
    const formArt=gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D,formArt);
    gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,shellArt);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
    gl.generateMipmap(gl.TEXTURE_2D);
    function drawMantle(f,stage,time){
      if(f.beast<=.001)return;
      gl.useProgram(formProgram);
      gl.bindVertexArray(vao);
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(gl.TEXTURE_2D,formArt);
      gl.uniform1i(formUniforms.art,0);
      gl.uniformMatrix4fv(formUniforms.vp,false,stage.matrix);
      gl.uniform3f(formUniforms.start,f.mouth[0]-form.width*form.mouthU,f.mouth[1]-form.height*form.mouthV,form.depth);
      gl.uniform2f(formUniforms.size,form.width,form.height);
      gl.uniform1f(formUniforms.time,time);
      gl.uniform1f(formUniforms.reveal,f.reveal);
      gl.uniform1f(formUniforms.exitForm,f.withdraw);
      gl.enable(gl.BLEND);
      gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
      gl.enable(gl.DEPTH_TEST);gl.depthMask(false);gl.disable(gl.CULL_FACE);
      gl.drawArrays(gl.TRIANGLES,0,6);
    }
    function drawRibbon(data,start,end,width,zSlope,color,alpha,bend=0){
      const dx=end[0]-start[0],dy=end[1]-start[1],length=Math.hypot(dx,dy);
      const nx=-dy/length,ny=dx/length;
      const sections=12;
      const vertex=(u,side)=>{
        const swell=Math.pow(Math.sin(Math.PI*u),.72);
        const offset=swell*(side*width+bend*Math.sin(1.8*Math.PI*u));
        return [start[0]+dx*u+nx*offset,start[1]+dy*u+ny*offset,start[2]+(end[2]-start[2])*u+side*zSlope*swell,
          ...color,alpha*swell*(side===0?1:0)];
      };
      for(let i=0;i<sections;i++)for(const side of [-1,1]){
        const u=i/sections,v=(i+1)/sections;
        const a=vertex(u,0),b=vertex(v,0),c=vertex(v,side),d=vertex(u,side);
        data.push(...a,...b,...c,...a,...c,...d);
      }
    }
    function drawLaunch(f,stage,time){
      const age=time-launch;
      if(age<0||age>.27||(f.hit&&f.age>.085))return;
      const data=[];
      const wink=(1-smooth(.036,.18,age))*(f.hit?1-smooth(0,.085,f.age):1);
      if(wink>.004){
        const reach=122+232*smooth(0,.14,age);
        drawRibbon(data,[-40,7,-22],[reach,0,-14],30,14,[.74,.40,2.48],wink*.66,4);
        drawRibbon(data,[-2,1,-31],[reach*.83,-1,-19],13,6,[2.43,1.77,4.80],wink*.87,1);
        drawRibbon(data,[-31,-1,-33],[reach*.60,0,-19],21,5,[4.91,4.28,3.55],wink*.79,3);
        drawRibbon(data,[12,29,-9],[reach*1.11,10,-13],10,6,[2.51,.78,.27],wink*.66,-3);
        drawPaint(data,stage,f.shotMouth);
      }
      if(!f.ballAlive)return;
      data.length=0;
      const trail=smooth(0,.105,age);
      for(let i=0;i<5;i++){
        const y=(i-2)*11,z=Math.sin(i*2.03)*25;
        const length=(102+hash(i+13)*98)*trail+15;
        drawRibbon(data,[-length,y*1.6,z+8],[35,y*.55,z],9+hash(i+76)*9,7,
          i%2===0?[2.51,.73,.26]:[.48,.26,1.37],.58*trail,(i-2)*3);
      }
      drawPaint(data,stage,f.ball);
    }
    function drawPressure(f,stage){
      const a=f.age;
      if(a<0||a>1.03)return;
      const data=[];
      const flare=smooth(0,.032,a)*(1-smooth(.15,.39,a));
      const axis=[f.hit.x,f.hit.y-7,f.hit.z];
      for(let i=0;i<12&&flare>.004;i++){
        const angle=hash(i+91)*6.283,dx=Math.cos(angle),dy=Math.sin(angle);
        const reach=(151+hash(i+113)*294)*smooth(0,.23,a);
        const depth=(hash(i+97)-.5)*130;
        drawRibbon(data,[-dx*12,-dy*12,depth*.1],[dx*reach,Math.min(f.ground-axis[1]-2,dy*reach),depth],
          12+hash(i+311)*34,8,[3.79,2.54,1.33],flare*(.43+hash(i+100)*.34),5);
      }
      if(flare>.004)drawPaint(data,stage,axis);
      data.length=0;
      // A bank of oblique pressure fronts passes in front of the hot volume.
      // The brightest line shares the broader, dull blue-grey dust front.
      const front=smooth(.18,.36,a)*(1-smooth(.60,.96,a));
      for(let i=0;i<4&&front>.004;i++){
        const shift=(i-1.5)*19+86*smooth(.31,.96,a);
        const width=[29,50,31,22][i]*(1+.22*smooth(.35,.80,a));
        const start=[-204+shift*.52,-165+shift,-69-i*13];
        const end=[235+shift*.52,Math.min(f.ground-axis[1]-5,58+shift*.3),-125-i*9];
        const strength=front*[.42,.77,.58,.39][i];
        drawRibbon(data,[start[0]-14,start[1]-10,start[2]-12],[end[0]+5,end[1]-8,end[2]-16],
          width*.85,-58,[.22,.26,.41],strength*.70,-18+i*3);
        drawRibbon(data,start,end,width,18,[.29,.33,.50],strength,-15+i*4);
        drawRibbon(data,[start[0]+7,start[1]+10,start[2]-4],[end[0]-20,end[1]-5,end[2]-3],
          width*.29,-15,[.76,.80,1.05],strength*.61,-11+i*4);
      }
      const ray=smooth(.35,.57,a)*(1-smooth(.73,1.0,a));
      if(ray>.004){
        drawRibbon(data,[-25,45,-53],[272,-206,-99],37,12,[1.34,.37,.08],ray*.79,13);
        drawRibbon(data,[13,31,-60],[265,-218,-101],16,8,[3.51,2.02,.78],ray*.72,11);
      }
      if(data.length)drawPaint(data,stage,axis);
    }
    return (time,stage,_hidden,depthTexture)=>{
      const f=(stage.bijuu?stage:sample(time,settings)).bijuu;if(!f.active)return;
      drawMantle(f,stage,time);
      gl.bindVertexArray(vao);gl.useProgram(pg);gl.disable(gl.DEPTH_TEST);gl.depthMask(false);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
      gl.uniformMatrix4fv(u.invVP,false,inverse(stage.matrix));gl.uniform3fv(u.eye,stage.eye);gl.uniform2f(u.resolution,gl.drawingBufferWidth,gl.drawingBufferHeight);
      gl.uniform1f(u.clock,time);gl.uniform1f(u.ground,f.ground);gl.uniform1i(u.hasDepth,depthTexture?1:0);
      gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,depthTexture||null);gl.uniform1i(u.sceneDepth,0);
      gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_3D,tex);gl.uniform1i(u.noiseTex,1);
      if(f.gathering>.004){
        gl.uniform1i(u.mode,2);
        gl.uniform3f(u.center,f.mouth[0]+f.r+6,f.mouth[1],f.mouth[2]-27);
        gl.uniform1f(u.age,f.gathering);
        gl.uniform1f(u.radius,0);
        gl.drawArrays(gl.TRIANGLES,0,3);
      }
      if(f.ballAlive&&f.r>.1){gl.uniform1i(u.mode,0);gl.uniform3fv(u.center,f.ball);gl.uniform1f(u.radius,f.r);gl.uniform1f(u.age,time-launch);gl.drawArrays(gl.TRIANGLES,0,3);}
      if(f.age>=0&&f.age<3.15){gl.uniform1i(u.mode,1);gl.uniform3fv(u.center,[f.hit.x,f.hit.y,f.hit.z]);gl.uniform1f(u.age,f.age);gl.drawArrays(gl.TRIANGLES,0,3);}
      drawLaunch(f,stage,time);
      drawPressure(f,stage);
      gl.useProgram(mesh);gl.bindVertexArray(meshVAO);gl.uniformMatrix4fv(mu.vp,false,stage.matrix);gl.enable(gl.DEPTH_TEST);gl.depthMask(false);
      if(f.age>=0&&f.age<3.1){
        const a=f.age;
        // Broad ink-edged shards launch with the colored wave.
        for(let i=0;i<37;i++){
          const an=hash(i+800)*Math.PI*2,v=110+hash(i+801)*240;
          const vel=[Math.cos(an)*v,-(120+hash(i+802)*220),Math.sin(an)*v*.68];
          const delay=hash(i+803)*.17,aa=a-delay;if(aa<0)continue;
          const pos=[f.hit.x+vel[0]*aa,f.hit.y+vel[1]*aa+180*aa*aa,f.hit.z+vel[2]*aa];
          if(pos[1]>f.ground-1)continue;
          const rr=3+hash(i+804)*8,fade=1-smooth(1.55,2.6,aa);
          const col=i%6===0?[1.73,.54,.19]:i%4===0?[.28,.26,.36]:[.064,.060,.098];
          shape(pos,[rr*(.7+hash(i+805)),rr*.65,rr*.8],[...col,fade],i*.87+aa*(hash(i+806)-.5)*12,1);
        }
        for(let i=0;i<24;i++){
          const angle=hash(i+920)*Math.PI*2;
          const elapsed=a-(.37+hash(i+914)*.29);
          if(elapsed<0||elapsed>1.3)continue;
          const r=24+(59+hash(i+919)*133)*elapsed;
          const height=3+90*elapsed*(1-elapsed/1.35)*hash(i+901);
          const life=smooth(0,.06,elapsed)*(1-smooth(.38,1.30,elapsed));
          const pos=[f.hit.x+Math.cos(angle)*r,f.ground-height,f.hit.z+Math.sin(angle)*r*.76];
          const extent=2+hash(i+913)*5;
          shape(pos,[extent*(1.7-elapsed),extent*.52,extent*.62],
            [...(i%4===0?[2.45,1.15,.39]:[1.29,.23,.048]),life*.84],-angle*.31);
        }
      }
      gl.depthMask(true);gl.activeTexture(gl.TEXTURE0);
    };
  }
  window.AnimeTrioEffects??={};
  window.AnimeTrioEffects.bijuu={title:'尾兽玉',duration,normalCaster:true,sample,create,phases:[
    {time:0,label:'普通形态'},{time:.72,label:'半首探出'},{time:1.19,label:'暗块聚拢'},{time:1.76,label:'暗壳橙芯'},
    {time:2.17,label:'紫白出射'},{time:2.30,label:'弹体前冲'},{time:2.51,label:'首触白闪'},{time:2.80,label:'斜向冲击'},
    {time:3.46,label:'落石与余火'},{time:duration,label:'清空'}
  ]};
})();
