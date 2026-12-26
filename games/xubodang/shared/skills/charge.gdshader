shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Port of remaining/charge-volume.js (003, volume). The rig origin is at
// the feet. Only the ground sparks need their old negative offset removed.
uniform float phase;
uniform float brightness = 1.0;
uniform float peak;
uniform bool rear;
uniform vec3 actor_normal = vec3(0.0,0.0,1.0);
uniform sampler2D field : filter_linear, repeat_enable;
const float pi = 3.14159265;
const float unit = 0.0096;
const float cut = 1.4666667;
varying vec3 point;
varying vec3 normal;
varying float weight;
varying flat int layer;
varying vec2 uv;

float elapsed(float frame) {
    // 16: ignite, 53: stop feeding, 60: clear, 63: idle.
    return (frame-peak)*cut/(53.0/64.0-peak);
}

float ki_rand(float k){return fract(sin(k*37.14+5.0)*4127.37);}
float ki_noise(vec2 p){
      vec2 f=fract(p);
      return textureLod(field,(floor(p)+f*f*(3.0-2.0*f)+0.5)/256.0,0.0).r-0.5;
    }

void vertex(){
    float age=elapsed(phase);
    vec3 right=INV_VIEW_MATRIX[0].xyz;
    vec3 up=INV_VIEW_MATRIX[1].xyz;
    float s=VERTEX.x, b=VERTEX.y, id=VERTEX.z, t=age;
    layer=int(UV2.x+0.5);
    vec3 p;
    if(layer==5){
        float i=id;
float a=i*2.39996;
      vec3 dir=vec3(cos(a),0.0,sin(a));
      float life=fract(age*(3.0+ki_rand(i))+ki_rand(i+9.0));
      float amp=sin(life*pi);

      uv=vec2(s,b);normal=vec3(0.0);
      float w=(b-0.5)*(1.0-s);
      float len=(16.0+ki_rand(i+11.0)*30.0)*(0.82+0.23*amp);
      p=dir*(s*len*1.18+2.0)+vec3(0.0,2.0+s*s*ki_rand(i+1.0)*12.0,0.0);
      // Short ground-facing sparks retain their spread from the low arena camera.
      p+=up*w*9.0;

      weight=(0.6+0.4*amp)*smoothstep(0.0,0.12,age);

    }else{
float off=max(0.0,age-cut),u=smoothstep(0.08,0.21,age);

      normal=vec3(0.0);
      weight=1.0;uv=vec2(s,b);
      if(layer==0){
        float v=(id+b)/80.0;
        float a=s*2.0*pi;
        vec2 dir=vec2(cos(a),sin(a));
        float l=(v-0.5)*pi;
        float y=sin(l),h=cos(l);
        // The mesh is a carrier. Its silhouette lies beyond the visible rim.
        float r=(0.62+0.38*u)*(1.0-0.55*smoothstep(0.0,0.19,off));
        normal=vec3(dir.x*h,y,dir.y*h);
        p=normal*vec3(106.0,134.0,104.0)*r;
        p.y+=69.0+off*94.0;
        // Gather the lower edge into the foot sparks above the solid arena.
        p.xz*=mix(0.57,1.0,smoothstep(-8.0,41.0,p.y));
        weight=u;
      }else if(layer==1){
        // Launch staggered crescent sheets from the lower flanks.
        float side=mod(id,2.0)*2.0-1.0;
        float life=clamp((t-0.027*floor(id*0.5))/0.57,0.0,1.0);
        float v=s*(0.92+0.16*ki_rand(id+43.0))+0.98*life*life;
        float phi=side*((v-0.62)*4.05+0.65*life)+1.57+floor(id*0.5)*2.46;
        phi+=0.26*sin(id*4.0+v*4.6+life)+0.26*id;
        phi+=side*max(0.0,v-0.54)*2.74;
        float r=34.0+sin(v*2.7)*27.0+6.0*sin(6.0*v+id);
        float w=(b-0.5)*pow(max(0.0,sin(pi*s)),1.08)*(id<2.0?17.0:10.0);
        float split=ki_noise(vec2(v*12.0-t*6.0,id));
        w*=1.0+0.99*split;
        p=vec3(cos(phi)*r,v*(213.0+ki_rand(id+2.0)*42.0)-28.0+w*0.58,sin(phi)*r);
        p+=right*w;
        weight=smoothstep(0.0,0.19,life)*(1.0-smoothstep(0.64,1.0,life));
      }else if(layer==2){
        // Detached pressure shreds peel outwards in a tilted plane.
        float life=clamp((t-0.054-0.139*floor(id/4.0))/0.52,0.0,1.0);
        float a=2.5*id+life*3.8+s*(1.14+ki_rand(id+22.0)*1.52);
        float r=72.0+life*198.0;
        float w=(b-0.5)*pow(max(0.0,sin(s*pi)),1.18)*(3.0+27.0*ki_rand(id));
        float tilt_phase=id*0.75;
        float slope=mix(0.55,0.19,smoothstep(2.0,12.0,id));
        p=vec3(cos(a)*r,63.0+ki_rand(id+32.0)*38.0+w+sin(a+tilt_phase)*slope*r,sin(a)*r);
        p+=right*w*0.53;
        weight=sin(pi*life)*0.71;
      }else{
        float a=id*2.39996;
        float h=sin(s*pi*0.5);
        float r=h*(53.0+64.0*ki_rand(id));
        float w=(b-0.5)*(1.0-s)*(6.0+ki_rand(id+8.0)*54.0);
        p=vec3(cos(a)*r,280.0*s,sin(a)*r)+right*w;
        weight=(1.0-smoothstep(0.03,0.112,t))*(1.0-smoothstep(0.42,1.0,s));
      }

    }
    point=p;
    VERTEX=p*unit;
}

void fragment(){
    float age=elapsed(phase);
    bool front=!rear;
    if(age<0.0 || (dot(point,actor_normal)>0.0)!=front || weight<0.001) discard;
    vec3 eye=(CAMERA_POSITION_WORLD-NODE_POSITION_WORLD)/unit;
    vec3 up=INV_VIEW_MATRIX[1].xyz;
float off=max(0.0,age-cut);
      float a=weight;
      if(layer==3 && front) a*=0.46;
      if(layer==2) a*=1.0-smoothstep(170.0,265.0,length(point.xz));
      vec3 tint=vec3(0.96,1.0,1.0);
      if(layer==0){
        // Tangent-space rim: sample a vertically advected, correlated field.
        // A wide low-frequency crest drives both edges; fine detail only erodes the tips.
        vec3 n=normalize(normal);
        // Closest approach of the view ray in ellipsoid space. Both surfaces
        // sample the same column even with a perspective camera.
        vec3 radii=vec3(106.0,134.0,104.0);
        vec3 sight=normalize((eye-point)/radii);
        vec3 column=n-sight*dot(n,sight);
        vec3 basis=normalize(cross(up,sight));
        vec2 q=vec2(dot(column,basis),dot(column,cross(sight,basis)));
        float r=length(q);
        vec2 dir=q/max(0.001,r);
        float top=smoothstep(-0.34,0.94,dir.y);
        float t=age*1.32;
        vec2 flow=vec2(q.x*3.45,q.y*3.4-t*5.7);
        float drift=ki_noise(flow*0.71+vec2(t*0.7,0.0));
        flow.x+=0.29*drift;
        float wave=ki_noise(flow)+0.39*ki_noise(flow*2.18);
        float plume=ki_noise(vec2(flow.x*2.15,flow.y*0.73)+drift*0.34);
        float grit=ki_noise(flow*vec2(7.0,1.7))+0.44*ki_noise(flow*vec2(12.0,3.9));
        float crest=pow(max(0.0,plume+0.49),2.0);
        float lateral=ki_noise(vec2(flow.y*1.47,flow.x*0.56));
        float broad=(0.099*wave+0.062*drift+0.053*lateral)*(0.58+0.42*top);
        float mid=0.687-0.098*dir.y*(1.0-dir.y*dir.y)-0.045*dir.y*dir.y+0.82*broad;
        float bunched=ki_noise(vec2(dir.x*6.0+dir.y*3.0,dir.y*4.0-age*6.0));
        float tongue=pow(max(0.0,bunched+0.54),3.0);
        float jet=ki_noise(vec2(flow.x*4.7+dir.y*4.0,flow.y*0.51));
        float sweep=ki_noise(dir*24.0+vec2(t*2.0,r*6.0-t*8.0));
        float trail=(0.066*jet+0.12*grit)*(0.28+0.72*top);
        float width=0.044+0.048*top+0.021*wave;
        float ragged=0.035*plume+0.106*top*crest+0.12*tongue*top+trail+0.042*sweep;
        mid+=0.053*top*max(0.0,bunched);
        float outward=mid+width+ragged;
        float inward=mid-width+0.44*ragged-0.039*sweep;
        float edge=min(outward-r,r-inward);
        float hot=smoothstep(-0.032,0.024,edge);
        float soft=smoothstep(-0.082,0.011,edge);
        float body=1.0-smoothstep(inward-0.12,outward,r);
        float sheet=front?0.38:1.0;
        a*=min(1.0,(hot*0.82+soft*0.21)*sheet+body*(front?0.038:0.46));
        tint=mix(vec3(0.48,0.56,0.62),vec3(0.979,1.0,1.0),soft);
      }else if(layer==1){
        tint=vec3(0.87,1.0,0.98);
        a*=1.0-0.32*smoothstep(0.25,0.51,abs(uv.y-0.5));
        a*=smoothstep(0.04,0.12,age);
        float torn=ki_noise(vec2(uv.x*12.0-age*6.0,uv.y*1.3+age*4.0));
        float strand=ki_noise(vec2(uv.x*3.0,uv.y*11.0));
        a*=smoothstep(-0.37,-0.18,torn+0.23*strand+0.28-abs(uv.y-0.5));
        a*=smoothstep(0.03,0.32,uv.x);
      }else if(layer==2){
        a*=smoothstep(-0.33,-0.14,ki_noise(uv*vec2(15.0,2.0)+vec2(age*3.0,0.0))+0.18-abs(uv.y-0.5)*0.45);
      }
      float n=ki_noise(point.xy/vec2(17.0,29.0)+point.z*0.037);
      a*=1.0-smoothstep(0.005,0.16,off+0.15*n*step(0.001,off));
      if(layer!=5)a*=smoothstep(-48.0,-31.0,point.y);

    ALBEDO=tint*brightness;
    ALPHA=clamp(a,0.0,1.0);
}
