shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 source_transform;
uniform vec3 eye;
uniform float clock;
uniform float age;
varying vec2 interpolated_uv;
varying float interpolated_life;
varying flat float interpolated_seed;

      
    float v_hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float v_noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(v_hash(i),v_hash(i+vec3(1,0,0)),f.x),mix(v_hash(i+vec3(0,1,0)),v_hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(v_hash(i+vec3(0,0,1)),v_hash(i+vec3(1,0,1)),f.x),mix(v_hash(i+vec3(0,1,1)),v_hash(i+1.),f.x),f.y),f.z);}
    float v_fbm(vec3 p){return v_noise3(p)*.53+v_noise3(p*2.03)*.27+v_noise3(p*4.13)*.13+v_noise3(p*8.3)*.07;}
    vec3 v_turnY(vec3 p,float a){return vec3(p.x*cos(a)+p.z*sin(a),p.y,p.z*cos(a)-p.x*sin(a));}
    vec3 v_spin(vec3 p,vec3 axis,float a){return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));}
  
      vec4 source_vertex(int source_vertex_id,int source_instance_id,out vec2 uv,out float life,out float seed){vec4 clip_result=vec4(0.0);const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[source_vertex_id];float id=float(source_instance_id);seed=fract(sin(id*127.1+7.)*43758.5453);
        float t=mod(clock+seed*.9,.9),born=clock-t;
        float a=id*2.399963,y=.12+.78*fract(sin(id*39.7)*8943.217);
        vec3 direction=vec3(cos(a)*sqrt(1.-y*y),y,sin(a)*sqrt(1.-y*y));
        vec3 source=vec3(520,-557.0226646258101,90)+vec3(0,170,0)*born+vec3(0.,.5*300.0*born*born,0.);
        vec3 base=source+direction*180.+vec3(sin(a*1.7)*45.*t,-(300.+seed*400.)*t,cos(a*1.3)*45.*t);
        float size=(32.+seed*55.)*(.25+smoothstep(0.,.13,t))*(1.-t*.48);
        vec3 facing=normalize(eye-base),right=normalize(cross(vec3(0,1,0),facing)),up=cross(facing,right);
        life=smoothstep(0.,.04,t)*(1.-smoothstep(.45,.9,t))*(1.-smoothstep(1.68,1.7149999999999999,born));
        clip_result=source_transform*vec4(base+right*uv.x*size+up*uv.y*size*(1.+t*.8),1.);
      return clip_result;}

      
    float f_hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float f_noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(f_hash(i),f_hash(i+vec3(1,0,0)),f.x),mix(f_hash(i+vec3(0,1,0)),f_hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(f_hash(i+vec3(0,0,1)),f_hash(i+vec3(1,0,1)),f.x),mix(f_hash(i+vec3(0,1,1)),f_hash(i+1.),f.x),f.y),f.z);}
    float f_fbm(vec3 p){return f_noise3(p)*.53+f_noise3(p*2.03)*.27+f_noise3(p*4.13)*.13+f_noise3(p*8.3)*.07;}
    vec3 f_turnY(vec3 p,float a){return vec3(p.x*cos(a)+p.z*sin(a),p.y,p.z*cos(a)-p.x*sin(a));}
    vec3 f_spin(vec3 p,vec3 axis,float a){return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));}
  
      vec4 source_fragment(){vec4 pixel_result=vec4(0.0);float flow=f_fbm(vec3(interpolated_uv*3.6+interpolated_seed*8.,clock*1.8));
        float d=length(interpolated_uv*vec2(1.,.90))+.4*(flow-.5);
        float alpha=(1.-smoothstep(.25,.98,d))*interpolated_life*.56;
        vec3 color=mix(vec3(1.2,.115,.008),vec3(2.9,1.0,.17),flow);
        pixel_result=vec4(color*alpha,alpha);
      return pixel_result;}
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
void fragment(){vec4 light=source_fragment();ALBEDO=transported(light.rgb);ALPHA=light.a;}
