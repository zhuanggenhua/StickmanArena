shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 source_transform;
uniform float age;
varying vec2 interpolated_local;
varying vec3 interpolated_world;

      
      vec4 source_vertex(int source_vertex_id,int source_instance_id,out vec2 local,out vec3 world){vec4 clip_result=vec4(0.0);const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        local=q[source_vertex_id]*620.;world=vec3(508.0277383512434,316.8,122.34128845783172)+vec3(local.x,0,local.y);clip_result=source_transform*vec4(world,1.);return clip_result;}

      
    float f_hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float f_noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(f_hash(i),f_hash(i+vec3(1,0,0)),f.x),mix(f_hash(i+vec3(0,1,0)),f_hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(f_hash(i+vec3(0,0,1)),f_hash(i+vec3(1,0,1)),f.x),mix(f_hash(i+vec3(0,1,1)),f_hash(i+1.),f.x),f.y),f.z);}
    float f_fbm(vec3 p){return f_noise3(p)*.53+f_noise3(p*2.03)*.27+f_noise3(p*4.13)*.13+f_noise3(p*8.3)*.07;}
    vec3 f_turnY(vec3 p,float a){return vec3(p.x*cos(a)+p.z*sin(a),p.y,p.z*cos(a)-p.x*sin(a));}
    vec3 f_spin(vec3 p,vec3 axis,float a){return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));}
  
      vec4 source_fragment(){vec4 pixel_result=vec4(0.0);float cloud=f_fbm(vec3(interpolated_local*.021,1.)),d=length(interpolated_local),r=230.+(cloud-.5)*85.;
        float scorch=(1.-smoothstep(r-30.,r+28.,d))*smoothstep(0.,.12,age)*(1.-smoothstep(2.6,3.7,age));
        float front=max(0.,age)*1050.,wave=exp(-pow((d-front+(cloud-.5)*70.)/(22.+age*38.),2.))*smoothstep(.40,.72,cloud)*smoothstep(0.,.025,age)*(1.-smoothstep(.35,.75,age));
        float hot=exp(-d*d/21000.)*exp(-max(0.,age)*3.2)*smoothstep(0.,.012,age);
        vec3 color=vec3(.045,.028,.017)*scorch+vec3(.75,.44,.20)*wave+vec3(2.6,1.35,.48)*hot;
        pixel_result=vec4(color,scorch*.72+wave*.18);
      return pixel_result;}
void vertex(){
vec2 local_local;
vec3 local_world;
vec4 point=source_vertex(int(UV.x),int(UV.y),local_local,local_world);
interpolated_local=local_local;
interpolated_world=local_world;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment();ALBEDO=transported(light.rgb);ALPHA=light.a;}
