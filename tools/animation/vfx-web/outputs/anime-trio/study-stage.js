/* Shared perspective study: the same world, opaque depth and actors as the arena. */
(() => {
  'use strict';
  const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const unit=a=>{const n=Math.hypot(...a);return a.map(x=>x/n);};
  function camera(name){
    const yaw=name==='side'?0:name==='reverse'?2.55:.47,pitch=name==='side'?.08:.40,distance=1120,look=[500,155,0];
    const back=[Math.sin(yaw)*Math.cos(pitch),-Math.sin(pitch),-Math.cos(yaw)*Math.cos(pitch)],eye=look.map((x,i)=>x+distance*back[i]);
    const right=unit(cross([0,-1,0],back)),up=cross(back,right);
    const view=[right[0],up[0],back[0],0,right[1],up[1],back[1],0,right[2],up[2],back[2],0,-dot(right,eye),-dot(up,eye),-dot(back,eye),1];
    const f=1/Math.tan(.35),near=20,far=6000,projection=[f*540/960,0,0,0,0,f,0,0,0,0,-(far+near)/(far-near),-1,0,0,-2*far*near/(far-near),0];
    const matrix=new Float32Array(16);
    for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let i=0;i<4;i++)matrix[c*4+r]+=projection[i*4+r]*view[c*4+i];
    return {matrix,eye,right};
  }
  window.createAnimeTrioStudyStage=(gl,compile,sample)=>{
    const blank=gl.createVertexArray(),floor=compile(gl,`#version 300 es
      uniform mat4 vp;uniform float ground;out vec3 world;
      void main(){const vec2 q[6]=vec2[6](vec2(-1800,-800),vec2(2800,-800),vec2(2800,2300),vec2(-1800,-800),vec2(2800,2300),vec2(-1800,2300));
        world=vec3(q[gl_VertexID].x,ground+1.,q[gl_VertexID].y);gl_Position=vp*vec4(world,1.);}`,
      `#version 300 es
      precision highp float;uniform vec2 actors;uniform vec3 tint;uniform float ambience;in vec3 world;out vec4 O;
      void main(){vec2 p=world.xz/40.,line=abs(fract(p-.5)-.5)/fwidth(p);float grid=1.-min(min(line.x,line.y),1.);
        float shade=exp(-dot((world.xz-vec2(actors.x,5.))/vec2(32.,15.),(world.xz-vec2(actors.x,5.))/vec2(32.,15.)))+exp(-dot((world.xz-vec2(actors.y,18.))/vec2(32.,15.),(world.xz-vec2(actors.y,18.))/vec2(32.,15.)));
        O=vec4((vec3(.19,.215,.24)+grid*.07-shade*.10)*ambience*tint,1.);}`);
    const fu=Object.fromEntries(['vp','ground','actors','tint','ambience'].map(n=>[n,gl.getUniformLocation(floor,n)]));
    const sprite=compile(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 base,right;out vec2 uv;
      void main(){const vec2 q[6]=vec2[6](vec2(0,0),vec2(1,0),vec2(1,1),vec2(0,0),vec2(1,1),vec2(0,1));
        uv=q[gl_VertexID];gl_Position=vp*vec4(base+right*(uv.x-.5)*151.2+vec3(0,(uv.y-1.)*150.78,0),1.);}`,
      `#version 300 es
      precision highp float;uniform sampler2D art;uniform bool mirrored;uniform vec3 tint;uniform float gain;uniform vec4 actorWash;in vec2 uv;out vec4 O;
      void main(){
        vec2 q=vec2(mirrored?1.-uv.x:uv.x,uv.y);
        vec4 c=texture(art,q);if(c.a<.05)discard;
        if(actorWash.a>0.){
          float value=max(max(c.r,c.g),c.b);
          c.rgb=mix(c.rgb,actorWash.rgb*(.12+.88*value),actorWash.a);
          vec2 edge=vec2(.009,0.);
          float neighbor=min(min(texture(art,q+edge.xy).a,texture(art,q-edge.xy).a),
            min(texture(art,q+edge.yx).a,texture(art,q-edge.yx).a));
          c.rgb+=actorWash.rgb*(1.-neighbor)*actorWash.a*.48;
        }
        O=vec4(c.rgb*c.a*gain*tint,c.a);
      }`);
    const su=Object.fromEntries(['vp','base','right','art','mirrored','tint','gain','actorWash'].map(n=>[n,gl.getUniformLocation(sprite,n)])),textures=new WeakMap();
    const stage={study:true};
    stage.draw=(time,view)=>{
      const state=sample(time,view.scene);Object.assign(stage,state,camera(view.camera),{clock:time});
      const shake=state.cameraOffset??[0,0];for(let c=0;c<4;c++){stage.matrix[c*4]+=shake[0]/480*stage.matrix[c*4+3];stage.matrix[c*4+1]-=shake[1]/270*stage.matrix[c*4+3];}
      gl.clearColor(.115,.14,.17,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.bindVertexArray(blank);gl.disable(gl.CULL_FACE);gl.enable(gl.DEPTH_TEST);gl.depthMask(true);
      gl.useProgram(floor);gl.uniformMatrix4fv(fu.vp,false,stage.matrix);gl.uniform1f(fu.ground,view.scene.ground);
      gl.uniform2f(fu.actors,view.scene.casterX+(state.casterOffset??0),state.targetX);gl.uniform3fv(fu.tint,state.lightTint??[1,1,1]);gl.uniform1f(fu.ambience,state.ambience??1);gl.drawArrays(gl.TRIANGLES,0,6);
      gl.useProgram(sprite);gl.uniformMatrix4fv(su.vp,false,stage.matrix);gl.uniform3fv(su.right,stage.right);gl.uniform1i(su.art,0);gl.uniform3fv(su.tint,state.lightTint??[1,1,1]);
      gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
      for(const [i,role,x,pose,feet]of[[0,'caster',view.scene.casterX+(state.casterOffset??0),state.casterPose,state.casterGround??view.scene.ground],[1,'target',state.targetX,state.targetPose,state.targetGround??view.scene.ground]]){
        const image=view.scene.fighterFrame(role,pose);let tex=textures.get(image);gl.activeTexture(gl.TEXTURE0);
        if(!tex){tex=gl.createTexture();textures.set(image,tex);gl.bindTexture(gl.TEXTURE_2D,tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);}
        gl.bindTexture(gl.TEXTURE_2D,tex);gl.uniform3f(su.base,x,feet,i===1?18:state.casterDepth??5);gl.uniform1i(su.mirrored,i);gl.uniform1f(su.gain,role==='target'?(state.targetLight??1):(state.characterLight??1));
        gl.uniform4fv(su.actorWash,(role==='caster'?state.casterWash:null)??[0,0,0,0]);gl.drawArrays(gl.TRIANGLES,0,6);
      }
    };
    return stage;
  };
})();
