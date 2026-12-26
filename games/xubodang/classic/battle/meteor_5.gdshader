shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 source_transform;
uniform vec3 eye;
uniform float age;
varying vec2 interpolated_uv;

      
      vec4 source_vertex(int source_vertex_id,int source_instance_id,out vec2 uv){vec4 clip_result=vec4(0.0);vec2 q=vec2(float((source_vertex_id<<1)&2),float(source_vertex_id&2));uv=(q*2.-1.)*2.;
        vec3 base=vec3(508.0277383512434,243,122.34128845783172),f=normalize(eye-base),right=normalize(cross(vec3(0,1,0),f)),up=cross(f,right);
        clip_result=source_transform*vec4(base+right*uv.x*390.+up*uv.y*390.,1.);return clip_result;}

      
      vec4 source_fragment(){vec4 pixel_result=vec4(0.0);float strength=smoothstep(0.,.014,age)*(1.-smoothstep(.055,.23,age));
        float core=exp(-dot(interpolated_uv*vec2(.8,1.3),interpolated_uv*vec2(.8,1.3))*5.);
        pixel_result=vec4(vec3(3.0,2.25,1.3)*core*strength,0.);return pixel_result;}
void vertex(){
vec2 local_uv;
vec4 point=source_vertex(int(UV.x),int(UV.y),local_uv);
interpolated_uv=local_uv;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment();ALBEDO=transported(light.rgb);ALPHA=1.0;}
