/* Small orthographic WebGL layer for the impact volume, in stage-pixel units. */
(() => {
  const size = 192;
  const vertex = `#version 300 es
  void main() {
    vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
    gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
  }`;
  const fragment = `#version 300 es
  precision highp float;
  uniform float age;
  out vec4 color;

  float hash(vec3 p) {
    p = fract(p * vec3(.1031,.11369,.13787));
    p += dot(p,p.yzx + 19.19);
    return fract((p.x+p.y)*p.z);
  }
  float noise(vec3 p) {
    vec3 i = floor(p), u = fract(p);
    u = u*u*(3.0-2.0*u);
    return mix(
      mix(mix(hash(i),hash(i+vec3(1,0,0)),u.x),
          mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),u.x),u.y),
      mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),u.x),
          mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),u.x),u.y),u.z);
  }
  float join(float a,float b) {
    float h = max(.24-abs(a-b),0.0)/.24;
    return min(a,b)-h*h*.06;
  }
  float shell(vec3 p,float open) {
    vec3 q = p/vec3(1.14,1.0,.88);
    float d = length(q-vec3(-.13,.02,-.18))-.64;
    float sep = 1.0 + .37*open;
    d = join(d,length(q-vec3(-.34,.43,.19)*sep)-.49);
    d = join(d,length(q-vec3(.25,.54,-.18)*sep)-.37);
    d = join(d,length(q-vec3(.53,.14,.12)*sep)-.50);
    d = join(d,length(q-vec3(.20,-.47,.28)*sep)-.44);
    d = join(d,length(q-vec3(-.42,-.35,-.17)*sep)-.33);
    d = join(d,length(q-vec3(-.69,-.03,.21)*sep)-.27);
    return d;
  }
  void main() {
    float expand = 1.0-exp(-age*58.0);
    float open = smoothstep(.065,.29,age);
    float radius = 10.0 + 38.0*expand + 14.0*open;
    float squash = mix(.53,1.0,smoothstep(0.0,.042,age));
    vec2 uv = (gl_FragCoord.xy-vec2(96.0))/radius;
    uv.x += .16;
    uv.x /= squash;
    if(dot(uv,uv)>2.7) { color=vec4(0); return; }
    float cooling = smoothstep(.077,.28,age);
    float exitFade = 1.0-smoothstep(.27,.435,age);
    vec4 sum = vec4(0);
    for(int n=0;n<34;n++) {
      vec3 p = vec3(uv,1.33-float(n)*.081);
      float d = shell(p,open);
      if(d>.26) continue;
      vec3 advect = p*vec3(1.12,.94,1.0)+vec3(.3,-.06,.1);
      float billow = noise(advect*4.2);
      float detail = noise(advect*12.0+vec3(billow*1.6));
      d += (billow-.48)*.22+(detail-.50)*(.07+.08*open);
      if(d>.055) continue;
      // Coarse hot pockets open first. The same density field forms the warm cracks.
      float breakup = billow*.66 + detail*.34;
      float erosion = mix(.12,.64,smoothstep(.115,.39,age));
      float fill = (1.0-smoothstep(-.020,.033,d))*smoothstep(erosion-.05,erosion+.04,breakup);
      float seam = 1.0-smoothstep(.016,.076,abs(breakup-erosion-.046));
      float fissure = seam*smoothstep(.20,.66,detail)*open;
      float innerHeat = 1.03 + .43*(-d) - .62*billow + .24*detail - .96*cooling;
      // Front-facing surfaces separate into burnt facets and internally lit seams.
      vec3 shade = mix(vec3(.16,.072,.059),vec3(.44,.155,.067),smoothstep(.29,.73,billow));
      vec3 fire = mix(vec3(1.0,.28,.033),vec3(1.0,.74,.18),smoothstep(.34,.61,innerHeat));
      vec3 light = mix(shade,fire,smoothstep(.20,.46,innerHeat+fissure*.32));
      light = mix(light,vec3(1.0,.982,.82),smoothstep(.61,.79,innerHeat));
      light = mix(light,vec3(1.0,.69,.16),fissure*.92);
      float alpha = fill*mix(.39,.48,cooling);
      sum += vec4(light*alpha,alpha)*(1.0-sum.a);
      if(sum.a>.985) break;
    }
    color = sum*exitFade;
  }`;

  window.makeKiBlastVolume = () => {
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = size;
    const gl = canvas.getContext('webgl2', {
      alpha: true, premultipliedAlpha: true, depth: false, antialias: false
    });
    if (!gl) return null;
    function compile(type, source) {
      const shader = gl.createShader(type);
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
        throw new Error(gl.getShaderInfoLog(shader));
      }
      return shader;
    }
    const program = gl.createProgram();
    const shaders = [compile(gl.VERTEX_SHADER, vertex), compile(gl.FRAGMENT_SHADER, fragment)];
    for (const shader of shaders) gl.attachShader(program, shader);
    gl.linkProgram(program);
    for (const shader of shaders) gl.deleteShader(shader);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
    const time = gl.getUniformLocation(program, 'age');
    const vao = gl.createVertexArray();
    gl.bindVertexArray(vao);
    gl.useProgram(program);
    gl.viewport(0,0,size,size);
    return {
      canvas,
      draw(age) {
        if (gl.isContextLost()) return false;
        gl.uniform1f(time, age);
        gl.drawArrays(gl.TRIANGLES,0,3);
        return true;
      }
    };
  };
})();
