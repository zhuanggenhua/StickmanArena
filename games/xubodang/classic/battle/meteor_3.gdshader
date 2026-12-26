shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 source_transform;
uniform vec3 eye;
uniform float age;
varying vec2 interpolated_uv;
varying float interpolated_life;
varying flat float interpolated_seed;
varying flat float interpolated_dust;
varying vec3 interpolated_world;

      
    float v_hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float v_noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(v_hash(i),v_hash(i+vec3(1,0,0)),f.x),mix(v_hash(i+vec3(0,1,0)),v_hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(v_hash(i+vec3(0,0,1)),v_hash(i+vec3(1,0,1)),f.x),mix(v_hash(i+vec3(0,1,1)),v_hash(i+1.),f.x),f.y),f.z);}
    float v_fbm(vec3 p){return v_noise3(p)*.53+v_noise3(p*2.03)*.27+v_noise3(p*4.13)*.13+v_noise3(p*8.3)*.07;}
    vec3 v_turnY(vec3 p,float a){return vec3(p.x*cos(a)+p.z*sin(a),p.y,p.z*cos(a)-p.x*sin(a));}
    vec3 v_spin(vec3 p,vec3 axis,float a){return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));}
  
      vec4 source_vertex(int source_vertex_id,int source_instance_id,out vec2 uv,out float life,out float seed,out float dust,out vec3 world){vec4 clip_result=vec4(0.0);const vec2 q[6]=vec2[6](vec2(-1,-1),vec2(1,-1),vec2(1,1),vec2(-1,-1),vec2(1,1),vec2(-1,1));
        uv=q[source_vertex_id];float id=float(source_instance_id);seed=fract(sin(id*127.1+3.)*43758.5453);dust=step(24.,id);
        float born=.008+seed*.18,t=max(0.,age-born),a=id*2.399963;
        float reach=(180.+seed*380.)*(1.-exp(-t*4.));
        vec3 base=vec3(508.0277383512434,318,122.34128845783172)+vec3(cos(a)*reach,-(220.+seed*450.)*t+100.*t*t,sin(a)*reach);
        float size=(42.+seed*51.)*(.30+1.6*smoothstep(0.,.30,t));
        if(dust>.5){reach=(170.+seed*340.)*(1.-exp(-t*2.7));size=(23.+seed*39.)*(.30+1.9*smoothstep(0.,.45,t));
          base=vec3(508.0277383512434,318,122.34128845783172)+vec3(cos(a)*reach,-size*.32-18.*t,sin(a)*reach*.65);}
        vec3 facing=normalize(eye-base),right=normalize(cross(vec3(0,1,0),facing)),up=cross(facing,right);
        world=base+right*uv.x*size+up*uv.y*size;
        life=smoothstep(0.,.045,t)*(1.-smoothstep(.55+seed*.45,1.6+seed*.8,t));
        life*=1.-smoothstep(2.6,3.45,age);clip_result=source_transform*vec4(world,1.);
      return clip_result;}

      
    float f_hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float f_noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(f_hash(i),f_hash(i+vec3(1,0,0)),f.x),mix(f_hash(i+vec3(0,1,0)),f_hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(f_hash(i+vec3(0,0,1)),f_hash(i+vec3(1,0,1)),f.x),mix(f_hash(i+vec3(0,1,1)),f_hash(i+1.),f.x),f.y),f.z);}
    float f_fbm(vec3 p){return f_noise3(p)*.53+f_noise3(p*2.03)*.27+f_noise3(p*4.13)*.13+f_noise3(p*8.3)*.07;}
    vec3 f_turnY(vec3 p,float a){return vec3(p.x*cos(a)+p.z*sin(a),p.y,p.z*cos(a)-p.x*sin(a));}
    vec3 f_spin(vec3 p,vec3 axis,float a){return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));}
  
      vec4 source_fragment(){vec4 pixel_result=vec4(0.0);float cloud=f_fbm(vec3(interpolated_uv*3.7+interpolated_seed*7.,age*.75));
        float d=length(interpolated_uv)+.45*(cloud-.5),alpha=(1.-smoothstep(.26,.98,d))*interpolated_life;
        float burn=(1.-smoothstep(.12,1.05,age))*(.55+.45*cloud)*(1.-interpolated_dust*.60);
        vec3 smoke=mix(vec3(.12,.085,.055),vec3(.34,.25,.16),cloud);
        vec3 fire=mix(vec3(1.6,.22,.014),vec3(3.4,1.3,.20),cloud);
        vec3 color=mix(smoke,fire,burn);alpha*=mix(.60,.38,interpolated_dust);
        alpha*=1.-smoothstep(296.,319.,interpolated_world.y);pixel_result=vec4(color*alpha,alpha);
      return pixel_result;}
void vertex(){
vec2 local_uv;
float local_life;
float local_seed;
float local_dust;
vec3 local_world;
vec4 point=source_vertex(int(UV.x),int(UV.y),local_uv,local_life,local_seed,local_dust,local_world);
interpolated_uv=local_uv;
interpolated_life=local_life;
interpolated_seed=local_seed;
interpolated_dust=local_dust;
interpolated_world=local_world;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment();ALBEDO=transported(light.rgb);ALPHA=light.a;}
