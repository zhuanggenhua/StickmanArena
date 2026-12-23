/* Attached black fire: ray-marched 3D density, clipped by opaque scene depth. */
(() => {
  'use strict';
  function inverse(matrix){
    const a=Array.from({length:4},(_,r)=>Array.from({length:8},(_,c)=>c<4?matrix[c*4+r]:+(c-4===r)));
    for(let c=0;c<4;c++){
      let pivot=c;for(let r=c+1;r<4;r++)if(Math.abs(a[r][c])>Math.abs(a[pivot][c]))pivot=r;
      [a[c],a[pivot]]=[a[pivot],a[c]];const divisor=a[c][c];if(Math.abs(divisor)<1e-12)throw Error('Singular VFX camera');
      for(let j=0;j<8;j++)a[c][j]/=divisor;
      for(let r=0;r<4;r++)if(r!==c){const scale=a[r][c];for(let j=0;j<8;j++)a[r][j]-=scale*a[c][j];}
    }
    return Float32Array.from(Array.from({length:16},(_,i)=>a[i%4][4+Math.floor(i/4)]));
  }
  function stageState(t,scene,sample){
    const s=sample(t);
    return {clock:t,scene,casterPose:'idle',targetPose:s.power>.2?'hurt':'idle',targetX:s.target.x,
      targetLight:1-s.power*.04,characterLight:1,lightTint:[1,1,1],ambience:1,cameraOffset:[0,0],depthFloorFar:1200};
  }
  function build(gl,program,sample){
    const noise=createAmaterasuVolumeNoise(gl),blank=gl.createVertexArray();
    const volume=program(gl,`#version 300 es
      void main(){const vec2 q[3]=vec2[3](vec2(-1,-1),vec2(3,-1),vec2(-1,3));gl_Position=vec4(q[gl_VertexID],0,1);}`,
      `#version 300 es
      precision highp float;precision highp sampler3D;precision highp sampler2D;
      uniform mat4 inverseVP;uniform vec3 eye,base;uniform vec2 resolution;
      uniform sampler3D noiseField;uniform sampler2D sceneDepth;
      uniform vec4 roots[24],forms[24];uniform float age,strength,erosion,lowProfile;
      out vec4 O;
      vec2 hitBox(vec3 ro,vec3 rd,vec3 lo,vec3 hi){
        vec3 inv=1./rd,a=(lo-ro)*inv,b=(hi-ro)*inv;
        vec3 near=min(a,b),far=max(a,b);return vec2(max(max(near.x,near.y),near.z),min(min(far.x,far.y),far.z));
      }
      float density(vec3 p){
        p.y=-p.y;
        if(p.y<0.||p.y>205.)return 0.;
        vec3 q=vec3(p.x*.019,p.y*.010-age*.34,p.z*.024);
        float n=texture(noiseField,q).r,detail=texture(noiseField,q*vec3(2.2,.9,2.2)+vec3(.37,.13,.71)).r;
        vec2 xz=p.xz+vec2(detail-.5,n-.5)*vec2(6.,5.);
        // Separate attachment sites; no common floor-level mass or annular wall.
        float field=0.;
        for(int i=0;i<24;i++){
          vec4 root=roots[i],form=forms[i];
          float h=(p.y-form.z)/root.z;if(h<=-.45||h>=1.)continue;
          vec2 curl=vec2(sin(h*7.-age*6.+float(i)*2.3),cos(h*6.-age*4.+float(i)*1.7))*h*(1.-h*.4)*12.;
          vec2 center=root.xy+form.xy*h*h+curl;
          float foot=sqrt(max(0.,1.-pow(min(h,0.)/.45,2.)));
          float radius=root.w*pow(1.-max(0.,h),.67)*foot;
          float radial=length((xz-center)/vec2(1.,.75));
          float jet=1.-radial/max(radius,.1);
          float candidate=jet*form.w;
          if(candidate>0.){
            if(field<=0.)field=candidate;
            else {float h=clamp(.5+.5*(field-candidate)/.20,0.,1.);field=mix(candidate,field,h)+.20*h*(1.-h);}
          }
        }
        if(field<=.001)return 0.;
        float tear=field+(n-.5)*.32+(detail-.5)*.15-.12-erosion*.35;
        float cut=smoothstep(-.08,.12,tear);
        float top=1.-smoothstep(mix(185.,16.,lowProfile),mix(205.,30.,lowProfile),p.y);
        return cut*top*strength;
      }
      void main(){
        vec2 screen=gl_FragCoord.xy/resolution;
        vec4 farPoint=inverseVP*vec4(screen*2.-1.,1,1);
        vec3 rd=normalize(farPoint.xyz/farPoint.w-eye),ro=eye-base;
        vec2 bounds=hitBox(ro,rd,vec3(-135,-230,-90),vec3(135,1,90));
        float start=max(0.,bounds.x),finish=bounds.y;if(start>=finish)discard;
        float opaque=texture(sceneDepth,screen).r;
        if(opaque<.999999){vec4 world=inverseVP*vec4(screen*2.-1.,opaque*2.-1.,1);finish=min(finish,dot(world.xyz/world.w-eye,rd));}
        if(start>=finish)discard;
        float stepSize=(finish-start)/72.;vec4 accumulated=vec4(0);vec3 normal=vec3(0,1,0);bool lit=false;
        for(int i=0;i<72;i++){
          vec3 p=ro+rd*(start+(float(i)+.5)*stepSize);float d=density(p);if(d<.005)continue;
          if(!lit&&d>.25){
            // Locate the actual density surface. Shading at the first discrete
            // march sample creates concentric normal bands across smooth plumes.
            float lo=start+max(0.,float(i)-.5)*stepSize,hi=start+(float(i)+.5)*stepSize;
            for(int j=0;j<7;j++){float mid=(lo+hi)*.5;if(density(ro+rd*mid)>.25)hi=mid;else lo=mid;}
            vec3 surface=ro+rd*(lo+hi)*.5;
            const float e=1.5;
            vec3 gradient=vec3(density(surface+vec3(e,0,0))-density(surface-vec3(e,0,0)),density(surface+vec3(0,e,0))-density(surface-vec3(0,e,0)),density(surface+vec3(0,0,e))-density(surface-vec3(0,0,e)));
            normal=-gradient/max(.0001,length(gradient));lit=true;
          }
          float light=max(0.,dot(normal,normalize(vec3(-.45,-.7,-.55))));
          float layer=texture(noiseField,vec3(p.x*.026,-p.y*.006-age*.24,p.z*.026)).r;
          float fold=(1.-smoothstep(.15,.65,d))*(.30+.70*light)*(.65+.35*layer)*smoothstep(14.,48.,-p.y);
          // Long charcoal faces inside the flame, instead of a gray smoke cap.
          vec3 charcoal=vec3(.009,.008,.014)+vec3(.070,.064,.078)*(.25+.75*light)*(.60+.40*layer);
          vec3 color=mix(charcoal,vec3(.19,.175,.21),fold);
          float alpha=1.-exp(-d*stepSize*.23);
          accumulated.rgb+=(1.-accumulated.a)*color*alpha;accumulated.a+=(1.-accumulated.a)*alpha;
          if(accumulated.a>.995)break;
        }
        if(accumulated.a<.004)discard;O=accumulated;
      }`);
    const names=['inverseVP','eye','base','resolution','noiseField','sceneDepth','roots[0]','forms[0]','age','strength','erosion','lowProfile'];
    const u=Object.fromEntries(names.map(n=>[n,gl.getUniformLocation(volume,n)]));
    const ground=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 base;out vec2 uv;
      void main(){const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[gl_VertexID];gl_Position=vp*vec4(base+vec3(uv.x*43.,-.8,uv.y*27.),1.);}`,
      `#version 300 es
      precision highp float;precision highp sampler3D;uniform sampler3D noiseField;uniform float age,strength;in vec2 uv;out vec4 O;
      void main(){float n=texture(noiseField,vec3(uv*.6,age*.04)).r;
        float alpha=(1.-smoothstep(.20,.95,length(uv)+(n-.5)*.5))*strength*.20;
        if(alpha<.004)discard;O=vec4(vec3(.006,.007,.009)*alpha,alpha);}`);
    const gu=Object.fromEntries(['vp','base','noiseField','age','strength'].map(n=>[n,gl.getUniformLocation(ground,n)]));
    return (_time,stage,_hidden,depth)=>{
      const s=sample(stage.clock);if(!s.active)return;if(!depth)throw Error('Black fire requires opaque scene depth');
      gl.bindVertexArray(blank);gl.disable(gl.CULL_FACE);gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false);
      gl.activeTexture(gl.TEXTURE3);gl.bindTexture(gl.TEXTURE_3D,noise);
      gl.useProgram(ground);gl.enable(gl.DEPTH_TEST);gl.uniformMatrix4fv(gu.vp,false,stage.matrix);
      gl.uniform3fv(gu.base,s.ground);gl.uniform1i(gu.noiseField,3);gl.uniform1f(gu.age,Math.max(0,s.age));gl.uniform1f(gu.strength,s.residue);gl.drawArrays(gl.TRIANGLES,0,6);
      const roots=[],forms=[],a=Math.max(0,s.age);
      // Emission sites follow body parts, not a ground ring. Every volume lobe
      // actually travels up, narrows and dies; no permanent cone or fixed blob.
      // [x, depth, attachment height, width, rise speed, onset delay]
      const sites=[[-24,-8,33,25,74,.02],[18,16,23,27,88,.14],[30,-3,38,20,66,.25],
        [-3,-11,32,18,83,.33],[-19,-7,9,16,76,.12],[23,7,9,17,72,.24]];
      const smooth=(lo,hi,v)=>{const u=Math.max(0,Math.min(1,(v-lo)/(hi-lo)));return u*u*(3-2*u);};
      for(let i=0;i<24;i++){
        const siteIndex=Math.floor(i/4),site=sites[siteIndex],interval=.17+siteIndex*.007;
        const clock=a-site[5],birthIndex=Math.floor(clock/interval)-(i%4),elapsed=clock-birthIndex*interval;
        const raw=Math.sin(siteIndex*127.1+birthIndex*57.7+7.)*43758.5453,seed=raw-Math.floor(raw);
        const life=elapsed/(interval*3.95),born=birthIndex>=0&&elapsed>=0&&life<1;
        const appear=smooth(0,.055,elapsed),leave=1-smooth(.75,1,life);
        const exit=1-smooth(.10+seed*.35,.94,s.exit),visibility=born?appear*leave*exit:0;
        const drift=Math.sin(elapsed*5.+seed*5.)*elapsed*11+(seed-.5)*elapsed*elapsed*28;
        // One of every three left-shoulder lobes pulls its own upper mass free.
        // It stays large enough to read at gameplay size and follows that lobe's
        // continuous trajectory, rather than spawning an unrelated floating dot.
        const peel=siteIndex===0&&birthIndex%3===1?smooth(.52,.78,life):0;
        const height=(55+seed*16-life*22)*(1-peel)+14*peel;
        const radius=(site[3]*Math.pow(Math.max(0,1-life),1.55)*(1-peel)+5.5*peel)*(1-smooth(.90,1,life));
        roots.push(site[0]+drift-peel*8,site[1]+Math.sin(elapsed*3.+seed*4.)*elapsed*8,
          Math.max(.1,height*smooth(0,.15,elapsed)),radius*appear);
        forms.push((seed-.45)*22,Math.sin(seed*11)*10,
          site[2]+elapsed*site[4]+peel*35+s.exit*(12+seed*25),visibility);
      }
      gl.disable(gl.DEPTH_TEST);gl.useProgram(volume);gl.uniformMatrix4fv(u.inverseVP,false,inverse(stage.matrix));gl.uniform3fv(u.eye,stage.eye);
      gl.uniform2f(u.resolution,gl.drawingBufferWidth,gl.drawingBufferHeight);gl.uniform1i(u.noiseField,3);
      gl.activeTexture(gl.TEXTURE4);gl.bindTexture(gl.TEXTURE_2D,depth);gl.uniform1i(u.sceneDepth,4);
      gl.uniform4fv(u['roots[0]'],Float32Array.from(roots));gl.uniform4fv(u['forms[0]'],Float32Array.from(forms));
      gl.uniform1f(u.age,a);gl.uniform1f(u.erosion,s.exit);
      if(s.power>.001){gl.uniform3fv(u.base,s.body);gl.uniform1f(u.strength,s.power);gl.uniform1f(u.lowProfile,0);gl.drawArrays(gl.TRIANGLES,0,3);}
      if(s.residue>s.power+.02||Math.abs(s.body[0]-s.ground[0])>20){gl.uniform3fv(u.base,s.ground);gl.uniform1f(u.strength,s.residue*.48);gl.uniform1f(u.lowProfile,1);gl.drawArrays(gl.TRIANGLES,0,3);}
      gl.depthMask(true);
    };
  }
  async function create(mode,scene,controller){
    const canvas=document.createElement('canvas');canvas.width=960;canvas.height=mode==='study'?540:400;
    const sample=t=>controller.cast.sample(t),stageSample=(t,scene)=>stageState(t,scene,sample);
    const factory=(gl,p)=>mode==='study'?createAmaterasuStudyStage(gl,p,stageSample):createDragonArenaStage(gl,p,stageSample,null);
    const renderer=DragonBeamVolume.createStudy(canvas,factory,(gl,p)=>build(gl,p,sample),true);
    renderer.draw(1.2,{x:scene.casterX,y:scene.ground},{scene,camera:'reference',sceneKey:'warm'});
    return {draw(ctx,time,camera='reference'){
      const revision=controller.track.revision+'/'+controller.cast.revision;
      const frame=renderer.draw(time,{x:scene.casterX,y:scene.ground},{scene,camera,sceneKey:revision});ctx.drawImage(frame,0,0);
    }};
  }
  window.AmaterasuVolumeEffect={create};
})();
