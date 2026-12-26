shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"

uniform mat4 source_transform;
uniform vec3 across;
varying vec2 interpolated_uv;
varying flat vec3 interpolated_cloud;

      
      
      
      
      
      
      
      vec4 source_vertex(vec3 base,vec4 shape,float opacity,int source_vertex_id,int source_instance_id,out vec2 uv,out vec3 cloud){vec4 clip_result=vec4(0.0);
        const vec2 corners[6]=vec2[6](vec2(-1,0),vec2(1,0),vec2(1,1),vec2(-1,0),vec2(1,1),vec2(-1,1));
        uv=corners[source_vertex_id];cloud=vec3(shape.zw,opacity);
        clip_result=source_transform*vec4(base+across*(uv.x*shape.x)+vec3(0.,-uv.y*shape.y,0.),1.);
      return clip_result;}

      
      
      
      
      float f_hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
      float f_noise(vec2 p){
        vec2 c=floor(p),f=fract(p);f=f*f*(3.-2.*f);
        return mix(mix(f_hash(c),f_hash(c+vec2(1,0)),f.x),mix(f_hash(c+vec2(0,1)),f_hash(c+1.),f.x),f.y);
      }
      vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
        float seed=interpolated_cloud.y,t=interpolated_cloud.x;
        vec2 p=interpolated_uv+vec2(.10*(1.-interpolated_uv.y)*sin(2.4*seed),0.);
        float grain=f_noise(p*13.+seed),roll=f_noise(p*5.6+vec2(seed,-t*.39));
        float a=length((p-vec2(-.13,.34))/vec2(.74,.38));
        float b=length((p-vec2(.22,.55))/vec2(.55,.38));
        float c=length((p-vec2(-.43,.44+.07*sin(seed)))/vec2(.39,.34));
        float body=min(a,min(b,c))+.24*(roll-.51)+.095*(grain-.5);
        float envelope=1.-smoothstep(.65,1.,body);
        float fade=smoothstep(.0,.13,interpolated_uv.y)*(1.-smoothstep(.88,1.,interpolated_uv.y));
        float crown=smoothstep(.25,.73,interpolated_uv.y+.21*roll-.10*body);
        vec3 shadow=vec3(.36,.32,.25),lit=vec3(.86,.83,.72);
        vec3 dust=mix(shadow,lit,crown)*(.88+.14*grain);
        float alpha=interpolated_cloud.z*envelope*fade*(.74+.26*roll);
        pixel_result=vec4(dust*alpha,alpha);
      return pixel_result;}
void vertex(){
vec2 local_uv;
vec3 local_cloud;
vec4 point=source_vertex(CUSTOM0.xyz,CUSTOM1.xyzw,CUSTOM2.x,int(UV.x),int(UV.y),local_uv,local_cloud);
interpolated_uv=local_uv;
interpolated_cloud=local_cloud;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb);ALPHA=light.a;}
