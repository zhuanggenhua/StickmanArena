/* Neutral perspective inspection stage. Effects and sprites share one matrix. */
(() => {
  'use strict';
  const dot=(a,b)=>a.reduce((s,x,i)=>s+x*b[i],0),cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  const unit=a=>{const n=Math.hypot(...a);return a.map(x=>x/n);};
  function camera(name){
    const yaw=name==='side'?0:name==='reverse'?2.55:.47,pitch=name==='side'?.08:.40,distance=1120,look=[520,155,0];
    const back=[Math.sin(yaw)*Math.cos(pitch),-Math.sin(pitch),-Math.cos(yaw)*Math.cos(pitch)],eye=look.map((x,i)=>x+distance*back[i]);
    const right=unit(cross([0,-1,0],back)),up=cross(back,right);
    const view=[right[0],up[0],back[0],0,right[1],up[1],back[1],0,right[2],up[2],back[2],0,-dot(right,eye),-dot(up,eye),-dot(back,eye),1];
    const f=1/Math.tan(.35),near=20,far=6000,projection=[f*540/960,0,0,0,0,f,0,0,0,0,-(far+near)/(far-near),-1,0,0,-2*far*near/(far-near),0];
    const matrix=new Float32Array(16);
    for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let i=0;i<4;i++)matrix[c*4+r]+=projection[i*4+r]*view[c*4+i];
    return {matrix,eye,right};
  }
  window.createAmaterasuStudyStage=(gl,program,sample)=>{
    const blank=gl.createVertexArray();
    const floor=program(gl,`#version 300 es
      uniform mat4 vp;out vec3 world;
      void main(){const vec2 q[6]=vec2[6](vec2(-1800,-800),vec2(2800,-800),vec2(2800,2000),vec2(-1800,-800),vec2(2800,2000),vec2(-1800,2000));
        world=vec3(q[gl_VertexID].x,319.,q[gl_VertexID].y);gl_Position=vp*vec4(world,1.);}`,
      `#version 300 es
      precision highp float;in vec3 world;out vec4 O;
      void main(){vec2 p=world.xz/40.,line=abs(fract(p-.5)-.5)/fwidth(p);float grid=1.-min(min(line.x,line.y),1.);
        O=vec4(vec3(.19,.215,.24)+grid*.07,1.);}`);
    const floorVp=gl.getUniformLocation(floor,'vp');
    const sprite=program(gl,`#version 300 es
      uniform mat4 vp;uniform vec3 base,right;out vec2 uv;
      void main(){const vec2 q[6]=vec2[6](vec2(0,0),vec2(1,0),vec2(1,1),vec2(0,0),vec2(1,1),vec2(0,1));
        uv=q[gl_VertexID];gl_Position=vp*vec4(base+right*(uv.x-.5)*151.2+vec3(0,(uv.y-1.)*151.2,0),1.);}`,
      `#version 300 es
      precision highp float;uniform sampler2D art;uniform bool mirrored;in vec2 uv;out vec4 O;
      void main(){vec4 c=texture(art,vec2(mirrored?1.-uv.x:uv.x,uv.y));if(c.a<.05)discard;O=vec4(c.rgb*c.a,c.a);}`);
    const su=Object.fromEntries(['vp','base','right','art','mirrored'].map(n=>[n,gl.getUniformLocation(sprite,n)])),textures=new WeakMap();
    const stage={study:true};
    stage.draw=(time,view)=>{
      const state=sample(time,view.scene);Object.assign(stage,state,camera(view.camera),{clock:time});
      gl.clearColor(.115,.14,.17,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.bindVertexArray(blank);gl.enable(gl.DEPTH_TEST);gl.depthMask(true);
      gl.useProgram(floor);gl.uniformMatrix4fv(floorVp,false,stage.matrix);gl.drawArrays(gl.TRIANGLES,0,6);
      gl.useProgram(sprite);gl.uniformMatrix4fv(su.vp,false,stage.matrix);gl.uniform3fv(su.right,stage.right);gl.uniform1i(su.art,0);
      gl.enable(gl.BLEND);gl.blendFunc(gl.ONE,gl.ONE_MINUS_SRC_ALPHA);
      for(const [i,role,x,pose] of [[0,'caster',view.scene.casterX,state.casterPose],[1,'target',state.targetX,state.targetPose]]){
        const image=view.scene.fighterFrame(role,pose);let tex=textures.get(image);gl.activeTexture(gl.TEXTURE0);
        if(!tex){tex=gl.createTexture();textures.set(image,tex);gl.bindTexture(gl.TEXTURE_2D,tex);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,image);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);}
        gl.bindTexture(gl.TEXTURE_2D,tex);gl.uniform3f(su.base,x,view.scene.ground,i===1?18:5);gl.uniform1i(su.mirrored,i);gl.drawArrays(gl.TRIANGLES,0,6);
      }
    };
    return stage;
  };
})();
