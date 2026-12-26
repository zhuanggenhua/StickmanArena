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
      int k=source_vertex_id/2;
      float s=float(k)/160.,b=float(source_vertex_id%2);
      float id=float(source_instance_id),t=age;
      float off=max(0.,age-cut),u=v_openTime();
      vec3 p;
      normal=vec3(0.);
      weight=1.;uv=vec2(s,b);
      if(layer==0){
        float v=(id+b)/80.;
        float a=s*2.*v_pi;
        vec2 dir=vec2(cos(a),sin(a));
        float l=(v-.5)*v_pi;
        float y=sin(l),h=cos(l);
        
        float r=(.62+.38*u)*(1.-.55*smoothstep(.0,.19,off));
        normal=vec3(dir.x*h,y,dir.y*h);
        p=normal*vec3(106.,134.,104.)*r;
        p.y+=69.+off*94.;
        weight=u;
      }else if(layer==1){
        
        float side=mod(id,2.)*2.-1.;
        float life=clamp((t-.027*floor(id*.5))/.57,0.,1.);
        float v=s*(.92+.16*v_rand(id+43.))+.98*life*life;
        float phi=side*((v-.62)*4.05+.65*life)+1.57+floor(id*.5)*2.46;
        phi+=.26*sin(id*4.+v*4.6+life)+.26*id;
        phi+=side*max(0.,v-.54)*2.74;
        float r=34.+sin(v*2.7)*27.+6.*sin(6.*v+id);
        float w=(b-.5)*pow(max(0.,sin(v_pi*s)),1.08)*(id<2.?17.:10.);
        float split=v_noise(vec2(v*12.-t*6.,id));
        w*=1.+.99*split;
        p=vec3(cos(phi)*r,v*(213.+v_rand(id+2.)*42.)-28.+w*.58,sin(phi)*r);
        p+=right*w;
        weight=smoothstep(0.,.19,life)*(1.-smoothstep(.64,1.,life));
      }else if(layer==2){
        
        float life=clamp((t-.054-.139*floor(id/4.))/.52,0.,1.);
        float a=2.5*id+life*3.8+s*(1.14+v_rand(id+22.)*1.52);
        float r=72.+life*198.;
        float w=(b-.5)*pow(max(0.,sin(s*v_pi)),1.18)*(3.+27.*v_rand(id));
        float phase=id*.75;
        float slope=mix(.55,.19,smoothstep(2.,12.,id));
        p=vec3(cos(a)*r,63.+v_rand(id+32.)*38.+w+sin(a+phase)*slope*r,sin(a)*r);
        p+=right*w*.53;
        weight=sin(v_pi*life)*.71;
      }else{
        float a=id*2.39996;
        float h=sin(s*v_pi*.5);
        float r=h*(81.+95.*v_rand(id));
        float w=(b-.5)*(1.-s)*(6.+v_rand(id+8.)*54.);
        p=vec3(cos(a)*r,388.*s,sin(a)*r)+right*w;
        weight=1.-smoothstep(.035,.112,t);
      }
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
