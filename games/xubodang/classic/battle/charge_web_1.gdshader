shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform float age;
uniform float cut;
uniform float focus;
uniform vec3 right;
uniform vec3 up;
uniform vec3 eye;
uniform vec2 pivot;
uniform bool study;
uniform sampler2D field : filter_linear,repeat_enable;
uniform int layer;
uniform bool front;
uniform bool native_body_projection;
varying vec3 interpolated_point;
varying vec3 interpolated_normal;
varying vec2 interpolated_uv;
varying float interpolated_weight;

    
    
    
    
    
    
    
    float v_rand(float k){return fract(sin(k*37.14+5.)*4127.37);}
    float v_noise(vec2 p){
      vec2 f=fract(p);
      return textureLod(field,(floor(p)+f*f*(3.-2.*f)+.5)/256.,0.).r-.5;
    }
    vec4 v_project(vec3 p){return vec4(p,1.);}
    const float v_pi=3.14159265;
    float v_openTime(){return smoothstep(.08,.21,age);}
  
    
    
    
    vec4 source_vertex(int source_vertex_id,int source_instance_id,out vec3 point,out vec3 normal,out vec2 uv,out float weight){vec4 clip_result;
      float i=float(source_instance_id);
      float s=float(source_vertex_id/2)/8.,b=float(source_vertex_id%2);
      float a=i*2.39996;
      vec3 dir=vec3(cos(a),0.,sin(a));
      float life=fract(age*(3.+v_rand(i))+v_rand(i+9.));
      float amp=sin(life*v_pi);
      vec3 p;
      uv=vec2(s,b);normal=vec3(0.);
      float w=(b-.5)*(1.-s);
      float len=(16.+v_rand(i+11.)*30.)*(.82+.23*amp);
      p=dir*(s*len+8.)+vec3(0.,-22.+s*s*v_rand(i+1.)*12.,0.);
      
      p+=up*w*9.;
      if(!study)p.y-=p.z*.44+3.;
      weight=(.6+.4*amp)*smoothstep(.0,.12,age);
      point=p;clip_result=v_project(p-right*3.35);
    return clip_result;}

    
    
    
    
    
    
    
    float f_rand(float k){return fract(sin(k*37.14+5.)*4127.37);}
    float f_noise(vec2 p){
      vec2 f=fract(p);
      return textureLod(field,(floor(p)+f*f*(3.-2.*f)+.5)/256.,0.).r-.5;
    }
    vec4 f_project(vec3 p){
      vec3 q=p-vec3(0.,study?114.:0.,0.);
      float w=study?1.-dot(q,eye)/610.:1.;
      vec2 screen=vec2(dot(q,right),dot(q,up))*focus+pivot*w;
      return vec4(screen/vec2(480.,200.),-dot(q,eye)/1100.,w);
    }
    const float f_pi=3.14159265;
    float f_openTime(){return smoothstep(.08,.21,age);}
  
    
    
    
    
    
    vec4 source_fragment(){vec4 pixel_result;
      if((dot(interpolated_point,eye)>0.)!=front||interpolated_weight<.001)discard;
      float off=max(0.,age-cut);
      float a=interpolated_weight;
      vec3 tint=vec3(.96,1.,1.);
      if(layer==0){
        
        
        vec3 n=normalize(interpolated_normal);
        
        
        vec3 radii=vec3(106.,134.,104.);
        vec3 sight=normalize((study?eye*610.+vec3(0.,114.,0.)-interpolated_point+right*3.35:eye)/radii);
        vec3 column=n-sight*dot(n,sight);
        vec3 basis=normalize(cross(up,sight));
        vec2 q=vec2(dot(column,basis),dot(column,cross(sight,basis)));
        float r=length(q);
        vec2 dir=q/max(.001,r);
        float top=smoothstep(-.34,.94,dir.y);
        float t=age*1.32;
        vec2 flow=vec2(q.x*3.45,q.y*3.4-t*5.7);
        float drift=f_noise(flow*.71+vec2(t*.7,0.));
        flow.x+=.29*drift;
        float wave=f_noise(flow)+.39*f_noise(flow*2.18);
        float plume=f_noise(vec2(flow.x*2.15,flow.y*.73)+drift*.34);
        float grit=f_noise(flow*vec2(7.,1.7))+.44*f_noise(flow*vec2(12.,3.9));
        float crest=pow(max(0.,plume+.49),2.);
        float lateral=f_noise(vec2(flow.y*1.47,flow.x*.56));
        float broad=(.099*wave+.062*drift+.053*lateral)*(.58+.42*top);
        float mid=.687-.098*dir.y*(1.-dir.y*dir.y)-.045*dir.y*dir.y+.82*broad;
        float bunched=f_noise(vec2(dir.x*6.+dir.y*3.,dir.y*4.-age*6.));
        float tongue=pow(max(0.,bunched+.54),3.);
        float jet=f_noise(vec2(flow.x*4.7+dir.y*4.,flow.y*.51));
        float sweep=f_noise(dir*24.+vec2(t*2.,r*6.-t*8.));
        float trail=(.066*jet+.12*grit)*(.28+.72*top);
        float width=.044+.048*top+.021*wave;
        float ragged=.035*plume+.106*top*crest+.12*tongue*top+trail+.042*sweep;
        mid+=.053*top*max(0.,bunched);
        float outward=mid+width+ragged;
        float inward=mid-width+.44*ragged-.039*sweep;
        float edge=min(outward-r,r-inward);
        float hot=smoothstep(-.032,.024,edge);
        float soft=smoothstep(-.082,.011,edge);
        float body=1.-smoothstep(inward-.12,outward,r);
        float sheet=front?.38:1.;
        a*=min(1.,(hot*.82+soft*.21)*sheet+body*(front?.038:.46));
        tint=mix(vec3(.48,.56,.62),vec3(.979,1.,1.),soft);
      }else if(layer==1){
        tint=vec3(.87,1.,.98);
        a*=1.-.32*smoothstep(.25,.51,abs(interpolated_uv.y-.5));
        a*=smoothstep(.04,.12,age);
        float torn=f_noise(vec2(interpolated_uv.x*12.-age*6.,interpolated_uv.y*1.3+age*4.));
        float strand=f_noise(vec2(interpolated_uv.x*3.,interpolated_uv.y*11.));
        a*=smoothstep(-.37,-.18,torn+.23*strand+.28-abs(interpolated_uv.y-.5));
        a*=smoothstep(.03,.32,interpolated_uv.x);
      }else if(layer==2){
        a*=smoothstep(-.33,-.14,f_noise(interpolated_uv*vec2(15.,2.)+vec2(age*3.,0.))+.18-abs(interpolated_uv.y-.5)*.45);
      }
      float n=f_noise(interpolated_point.xy/vec2(17.,29.)+interpolated_point.z*.037);
      a*=1.-smoothstep(.005,.16,off+.15*n*step(.001,off));
      if(layer!=5)a*=smoothstep(-48.,-31.,interpolated_point.y);
      pixel_result=vec4(tint*a,a);
    return pixel_result;}
void vertex(){vec3 local_point;vec3 local_normal;vec2 local_uv;float local_weight;vec4 p=source_vertex(int(UV.x),int(UV.y),local_point,local_normal,local_uv,local_weight);interpolated_point=local_point;interpolated_normal=local_normal;interpolated_uv=local_uv;interpolated_weight=local_weight;POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*p;if(native_body_projection){vec4 pivot_clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);vec4 offset_clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(p.xyz,0.);POSITION.xy=(pivot_clip.xy+offset_clip.xy)/pivot_clip.w*POSITION.w;}}
void fragment(){vec4 ink=source_fragment();ALBEDO=transported(ink.rgb);ALPHA=ink.a;}
