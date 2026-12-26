shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 source_transform;
uniform vec3 eye;
uniform float age;
varying vec2 interpolated_uv;
varying float interpolated_life;
varying flat float interpolated_seed;

      
      vec4 source_vertex(int source_vertex_id,int source_instance_id,out vec2 uv,out float life,out float seed){vec4 clip_result=vec4(0.0);const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[source_vertex_id];float id=float(source_instance_id);seed=fract(sin(id*127.1+5.)*43758.5453);
        float t=max(0.,age-seed*.16),a=id*2.399963;
        vec3 v=vec3(cos(a)*(170.+seed*440.),-140.-seed*490.,sin(a)*(110.+seed*340.));
        vec3 base=vec3(508.0277383512434,318,122.34128845783172)+v*t+vec3(0.,300.*t*t,0.);v.y+=600.*t;
        vec3 tangent=normalize(v),right=normalize(cross(normalize(eye-base),tangent));
        life=smoothstep(0.,.025,t)*(1.-smoothstep(.26+seed*.3,.7+seed*.4,t));
        clip_result=source_transform*vec4(base+right*uv.x*(1.1+seed)+tangent*uv.y*(7.+seed*15.),1.);
      return clip_result;}

      
      vec4 source_fragment(){vec4 pixel_result=vec4(0.0);float shape=(1.-smoothstep(.1,1.,abs(interpolated_uv.x)))*pow(1.-abs(interpolated_uv.y),.6)*interpolated_life;
        pixel_result=vec4(vec3(2.4,.65,.09)*shape,0.);return pixel_result;}
void vertex(){
vec2 local_uv;
float local_life;
float local_seed;
vec4 point=source_vertex(int(UV.x),int(UV.y),local_uv,local_life,local_seed);
interpolated_uv=local_uv;
interpolated_life=local_life;
interpolated_seed=local_seed;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment();ALBEDO=transported(light.rgb);ALPHA=1.0;}
