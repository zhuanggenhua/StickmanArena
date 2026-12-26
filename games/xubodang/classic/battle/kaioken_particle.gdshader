// Generated from kaioken-05.html particleVS/particleFS. Rebuild with bake_kaioken.py.
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,blend_add;
uniform float age=0.0;
uniform float release=0.0;
uniform float power=0.0;
uniform float burst=0.0;
uniform float flash=0.0;
uniform float prep=0.0;
const float tau=6.2831853;
float hash(float k){uint v=uint(k)*1664525u+1013904223u;v=(v^(v>>16u))*2246822519u;return float(v^(v>>13u))/4294967296.;}
vec3 project(vec2 p,float depth){return vec3(p.x,p.y,depth)*0.0125697;}
varying vec2 uv;
varying float brightness;
varying float hot;

    
    void vertex(){
 int vertex_id=int(VERTEX.x); int instance_id=int(VERTEX.y);
      float i=float(instance_id)*9.;hot=instance_id<120?1.:hash(i+7.);
      float a=hash(i)*tau;
      uv=vec2(float(vertex_id%2),float(vertex_id/2))*2.-1.;
      vec2 dir=vec2(cos(a),sin(a)),p;float reach,width,z;
      if(prep>0.){
        float u=fract((age+.534)*1.93+hash(i+1.));
        p=vec2(0.,64.)+dir*(37.+u*(44.+hash(i+2.)*87.));
        z=sin(i)*47.;width=1.2+hash(i+3.);reach=width*(1.+hash(i+4.));
        brightness=(instance_id<86?prep:0.0)*sin(u*3.14159);hot=-1.;
      }else if(instance_id<32){
        float u=clamp((age-.058*hash(i+1.))/.234,0.,1.);
        p=vec2(0.,64.)+dir*(18.+u*295.);
        reach=(27.+114.*hash(i+2.))*sin(3.14159*u);width=1.+2.*hash(i+3.);
        brightness=power*(1.-smoothstep(.33,1.,u));z=3.;
      }else if(instance_id<120){
        float u=clamp((age-.23*hash(i+1.))/(.52+.6*hash(i+2.)),0.,1.);
        p=vec2(0.,64.)+dir*(31.+u*(89.+211.*hash(i+3.)));
        p.y+=u*60.;z=sin(i)*54.;
        reach=width=(1.1+4.*hash(i+4.));brightness=power*sin(3.14159*u)*step(.23*hash(i+1.),age-release);
      }else{
        float life=.22+.37*hash(i+1.);
        float u=fract(age/life+hash(i+2.));
        p=vec2((hash(i+3.)-.5)*88.,hash(i+4.)*98.)+vec2(dir.x*17.,53.)*u;
        dir=normalize(vec2(dir.x*.33,1.));z=sin(i)*32.;
        reach=.78+2.7*hash(i+5.);width=1.12;
        brightness=sin(u*3.14159)*smoothstep(0.,.32,age)
          *(1.-smoothstep(.0,.61,release))*step(release,u*life);
      }
      vec2 q=p+dir*(reach*uv.y)+vec2(-dir.y,dir.x)*uv.x*width;
      VERTEX=project(q,z);
    }
uniform sampler2D pose0 : filter_linear, repeat_disable;
uniform sampler2D pose1 : filter_linear, repeat_disable;
uniform sampler2D pose2 : filter_linear, repeat_disable;
uniform sampler2D pose3 : filter_linear, repeat_disable;
uniform sampler2D pose4 : filter_linear, repeat_disable;
uniform sampler2D pose5 : filter_linear, repeat_disable;
uniform sampler2D pose6 : filter_linear, repeat_disable;
float pose_level(vec2 mask_uv,float level){if(level<1.0)return texture(pose0,mask_uv).a;
else if(level<2.0)return texture(pose1,mask_uv).a;
else if(level<3.0)return texture(pose2,mask_uv).a;
else if(level<4.0)return texture(pose3,mask_uv).a;
else if(level<5.0)return texture(pose4,mask_uv).a;
else if(level<6.0)return texture(pose5,mask_uv).a;
return texture(pose6,mask_uv).a;}
float pose_alpha(vec2 mask_uv,float lod){float level=clamp(lod,0.0,6.0);return mix(pose_level(mask_uv,floor(level)),pose_level(mask_uv,ceil(level)),fract(level));}

    
    vec4 shade(){vec4 color;color=(hot<0.?vec4(.86,1.2,1.5,.5):mix(vec4(1.33,.17,.08,.31),vec4(1.8,1.17,1.03,.45),hot))*max(0.,brightness)*(1.-smoothstep(.03,.97,length(uv)));return color;}
  
void fragment(){vec4 c=shade();ALBEDO=c.rgb; ALPHA=1.0;}
