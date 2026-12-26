// Generated from kaioken-05.html materialVS/materialFS. Rebuild with bake_kaioken.py.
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
varying vec2 p;

    
    void vertex(){
 int vertex_id=int(VERTEX.x); int instance_id=int(VERTEX.y);
      vec2 corner=vec2(float(vertex_id%2),float(vertex_id/2));
      p=mix(vec2(-248.,-72.),vec2(248.,343.),corner);
      VERTEX=project(p,1.);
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

    uniform sampler2D pose : filter_linear_mipmap, repeat_disable;
uniform sampler2D field : filter_linear, repeat_enable;
uniform vec2 mask_cell;
    
    float noise(vec2 q){
      vec2 f=fract(q);
      return texture(field,(floor(q)+.5+f*f*(3.-2.*f))/256.).r;
    }
    float coverage(vec2 xy,float radius){
      vec2 uv=vec2(.5,150.78/151.2)+xy*vec2(1.,-1.)/151.2;
      float lod=log2(radius*512.0/151.2);
      return pose_alpha(uv,max(0.,lod));
    }
    vec4 shade(){vec4 color;
      vec2 d=p-vec2(0.,63.);
      float r=length(d);
      if(prep>0.){
        float t=age+16./30.;
        float pulse=0.;
        for(int i=0;i<2;i++){
          float u=(t-.039*float(i))/.17;
          float edge=(r-185.*u)/18.;
          pulse+=exp(-edge*edge)*(1.-smoothstep(.53,1.,u))*smoothstep(0.,.23,u);
        }
        float rim=0.;
        if(abs(p.x)<74. && p.y>0. && p.y<155.)
          rim=(1.-coverage(p,1.))*smoothstep(.03,.39,coverage(p,11.));
        float mist=exp(-dot(d,d)/6300.)*(.43+.48*sin(t*5.8));
        color=prep*(vec4(.29,.47,.62,.44)*pulse+vec4(.97,1.,1.,.81)*rim+vec4(.22,.42,.57,.29)*mist);
        return color;
      }
      float flare=exp(-dot(d,d)/(1100.+flash*6900.))*flash;
      vec3 light=vec3(.99,.28,.22)*flare+vec3(.52,.29,.29)*flare*flare;
      float alpha=flare*.68;
      if(burst>.0 && p.y>0.){
        // Short, translucent column at activation. Dissolves from the ground.
        vec2 uv=vec2(.16*p.x,(p.y-482.*age)/31.);
        float n=noise(uv)+.39*noise(2.55*uv+age);
        float threads=noise(vec2(.41*p.x,(p.y-714.*age)/61.));
        float split=noise(vec2(.23*p.x,(p.y-361.*age)/87.)+uv*.17);
        float h=p.y/238.;
        float extent=31.+46.*sin(min(1.,h)*2.64)+25.*(n-.63);
        float pressure=1.-abs(p.x)/extent-.72*h*h+.63*(n-.66)+.25*(threads-.5);
        float mask=smoothstep(-.05,.24,pressure)*(1.-smoothstep(260.,330.,p.y));
        float feed=1.-smoothstep(.93,1.20,age-p.y*.0007);
        float vapor=mask*burst*feed*smoothstep(0.,28.,p.y);
        light+=vec3(.59,.094,.19)*vapor*(.28+.61*n);
        light+=vec3(.82,.31,.43)*vapor*(1.-smoothstep(.08,.23,pressure));
        float shards=smoothstep(.61,.83,split*.61+threads*.39+.19*(n-.61));
        light+=vec3(.83,.31,.46)*vapor*shards;
        alpha+=(.25+.33*shards)*vapor;
      }
      if(abs(p.x)<79. && p.y<174. && p.y> -14.){
        vec2 uv=vec2(p.x/5.,(p.y-125.*age)/11.);
        float a=noise(uv),b=noise(uv*2.26-age*2.);
        float phase=noise(vec2(.067*p.x,(p.y-age*88.)/26.));
        float cells=.57*a+.26*b+.17*phase;
        vec2 flow=vec2((b-.5)*5.,-max(0.,cells-.32)*(18.+15.*phase)+release*74.);
        float solid=coverage(p,.9);
        float nearBody=coverage(p+flow*.42,7.5);
        float broad=coverage(p+flow,16.);
        float halo=coverage(p+flow,27.);
        float tongue=smoothstep(.05,.36,broad+.51*(cells-.58))*smoothstep(.008,.12,broad);
        float rim=smoothstep(.075,.41,nearBody+.11*(cells-.53));
        float outside=1.-solid;
        float energy=power*(1.-smoothstep(137.,171.,p.y));
        float hot=outside*(rim+.63*tongue*smoothstep(.36,.78,cells));
        light+=energy*(vec3(1.,.53,.46)*hot+vec3(.84,.099,.052)*tongue*outside
              +vec3(.25,.018,.029)*halo*outside+vec3(.048,.012,.015)*solid);
        light+=vec3(.50,.35,.29)*energy*hot*smoothstep(.35,.79,b);
        alpha+=energy*(.46*hot+.3*tongue*outside);
      }
      color=vec4(light,min(.95,alpha));
    return color;}
void fragment(){vec4 c=shade();ALBEDO=c.rgb; ALPHA=clamp(c.a,0.0,1.0);}
