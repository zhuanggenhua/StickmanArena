// Generated from kaioken-05.html bandVS/bandFS. Rebuild with bake_kaioken.py.
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,blend_premul_alpha;
uniform float age=0.0;
uniform float release=0.0;
uniform float power=0.0;
uniform float burst=0.0;
uniform float flash=0.0;
uniform float prep=0.0;
const float tau=6.2831853;
float hash(float k){uint v=uint(k)*1664525u+1013904223u;v=(v^(v>>16u))*2246822519u;return float(v^(v>>13u))/4294967296.;}
vec3 project(vec2 p,float depth){return vec3(p.x,p.y,depth)*0.0125697;}
varying float weight;
varying float across;

    
    void vertex(){
 int vertex_id=int(VERTEX.x); int instance_id=int(VERTEX.y);
      float i=float(instance_id/2),strand=float(instance_id%2);
      float wave=step(4.,i),id=mod(i,4.);
      float birth=.012+.037*id+wave*.51;
      float u=clamp((age-birth)/(.59+.024*id),0.,1.);
      float s=float(vertex_id/2)/128.,side=float(vertex_id%2)*2.-1.;
      float angle=(s-.5)*(2.88+.39*id)+id*4.03+u*5.74+wave*1.83;
      float radius=(72.+305.*pow(u,.67))*(.82+.065*id)+flash*85.;
      float tip=pow(max(0.,sin(s*3.141593)),1.36);
      float thick=tip*(4.+(7.+wave*4.)*sin(3.141593*u)+22.*flash);
      float lift=40.+id*34.+u*(38.+id*6.)-wave*14.+radius*cos(angle)*(.042-id*.023)+radius*sin(angle)*.102;
      float flank=thick*(strand*(.85+s)+side*(1.-.83*strand));
      across=side;
      radius+=flank*1.10;
      lift+=flank*.63+14.*(s-.5);
      VERTEX=vec3(radius*cos(angle),lift,-radius*sin(angle))*0.0125697;
weight=step(birth,age-release)*smoothstep(0.,.12,u)*(1.-smoothstep(.63,1.,u))*smoothstep(0.,.07,tip)*power;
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

    
    vec4 shade(){vec4 color;float aa=clamp(fwidth(across),.04,1.);
      color=vec4(.99,.699,.75,.79)*weight*(1.-smoothstep(1.-aa,1.,abs(across)));return color;}
void fragment(){vec4 c=shade();ALBEDO=c.rgb; ALPHA=clamp(c.a,0.0,1.0);}
