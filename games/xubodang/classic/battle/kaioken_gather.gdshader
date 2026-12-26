// Generated from kaioken-05.html gatherVS/gatherFS. Rebuild with bake_kaioken.py.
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
      float i=float(instance_id);
      float t=age+16./30.;
      bool sweep=i<5.;
      float u=clamp((t-.066-.065*float(!sweep)-hash(i+2.)*.078)/(sweep?.48:.34),0.,1.);
      float s=float(vertex_id/2)/128.;
      across=float(vertex_id%2)*2.-1.;
      float tip=pow(max(0.,sin(s*3.14159)),1.45);
      float a=sweep?i*2.4+(s-.5)*2.95+u*4.3:(s-.5)*1.92+1.57+(u-.36)*3.85;
      float thickness=tip*(sweep?8.:17.)*(1.-.64*u);
      float radius=(sweep?56.+202.*u:132.-92.*u)+across*thickness;
      vec3 q=vec3(cos(a)*radius,sin(a)*radius,0.);
      float tilt=sweep?.145:.21+.19*hash(i);
      q.yz=q.y*vec2(sin(tilt),cos(tilt));
      float rot=sweep?0.:(i==5.?.76:i==6.?-.68:i==7.?2.95:1.53);
      q.xy=mat2(vec2(cos(rot),sin(rot)),vec2(-sin(rot),cos(rot)))*q.xy;
      if(!sweep){
        q.xy+=vec2(13.*cos(i*4.),12.*sin(i*4.));
        q.y+=across*thickness*.47;
      }
      q.y+=sweep?46.-35.*u+i*5.+across*thickness*.73:69.;
      VERTEX=project(q.xy,q.z*.31);
      weight=prep*smoothstep(0.,.24,u)*(1.-smoothstep(.66,1.,u))*smoothstep(0.,.1,tip);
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

    
    vec4 shade(){vec4 color;color=vec4(.56,.95,1.,.79)*weight*(1.-smoothstep(.67,1.,abs(across)));return color;}
void fragment(){vec4 c=shade();ALBEDO=c.rgb; ALPHA=clamp(c.a,0.0,1.0);}
