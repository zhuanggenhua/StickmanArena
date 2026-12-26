shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"

uniform mat4 source_transform;
uniform vec3 eye;
uniform float age;
uniform float groundY;
varying vec3 interpolated_world;
varying vec4 interpolated_strip;
varying flat vec3 interpolated_style;

      
      
      
      
      
      
      
      const int segments=92;
      const float tau=6.2831853;
      float v_seed(float n){return fract(sin(n*39.137+2.91)*14437.37);}
      vec3 v_path(float t,float id,float elapsed,float outer){
        float group=(id+.5)/29.;
        float grow=1.-exp(-max(0.,elapsed)*10.6);
        float rise=1.-exp(-max(0.,elapsed)*7.8);
        float fall=smoothstep(.69,1.26,age);
        float a0=tau*v_seed(id*2.7+8.);
        float spin=age*(3.35+.53*v_seed(id+4.))+age*age*.62;
        float turn=a0+spin+t*mix(2.4,7.5,v_seed(id+73.));
        float level=.049+group*.91;
        float rounded=sqrt(1.-level*level);
        float reach=1.47*rounded*mix(.66,1.02,grow);
        float rag=.037*sin(7.*turn+id*.7)+.020*cos(13.*turn-id);
        float taper=1.-.59*fall;
        float y=.026+1.50*level*(.62+.38*rise)*taper
          + min(level,.23)*(.53*(t-.5)+.30*sin(turn*2.2+id*.67));
        if(outer>.5){
          float n=id-29.;
          float fan=1.-exp(-max(0.,elapsed)*(6.2+v_seed(n+77.)*4.));
          turn=a0+age*(.6+1.25*v_seed(n+57.))+(t-.4)*(.74+1.35*v_seed(n+6.));
          reach=(.70+fan*(1.20+.46*v_seed(n+7.)))*(.83+.25*t);
          rag*=2.3;
          y=.13+(fan*(.32+.64*v_seed(n+3.)))*sin(t*2.35+.36)*(1.-.77*fall);
          if(n>=4.){
            float aim=a0+.105*sin(t*4.7+n)+.091*t*t;
            turn=aim+age*.44;
            reach=.36+.32*fan+t*(.18+fan*(1.65+.59*v_seed(n+94.)));
            y=.12+fan*(.36+.89*v_seed(n+19.))*pow(t,.83)*(1.-.68*fall);
            rag*=.63;
          }
        }
        return vec3(cos(turn)*(reach+rag)+.039*sin(age*3.+group*3.),groundY+y,sin(turn)*(reach+rag));
      }
      vec3 v_wakePath(float t,float id,float drift,float melt){
        float start=.18+.85*v_seed(id+43.);
        float r=start+t*(.27+.75*v_seed(id+57.));
        float turn=tau*v_seed(id+16.)+age*1.64+t*(1.65+2.34*v_seed(id+79.))+drift*.52;
        float jitter=sin(36.*t+id*3.3)*.021+sin(64.*t-id*5.2)*.012;
        float y=.32+.31*exp(-r*r*1.02)+.13*sin(turn*1.9)+.11*v_seed(id+77.)+.036*cos(29.*t+id);
        if(id>=12.){
          r=(.18+.29*v_seed(id+43.))*t+.055*sin(t*15.+id);
          turn=t*1.79+id;
          y=.36+t*(1.14+.25*v_seed(id+77.))+.048*sin(t*37.+id);
        }
        y*=1.-.59*melt;
        return vec3(cos(turn)*(r+jitter),groundY+y,sin(turn)*(r+jitter));
      }
      vec4 source_vertex(int source_vertex_id,int source_instance_id,out vec3 world,out vec4 strip,out vec3 style){vec4 clip_result=vec4(0.0);
        const vec2 corner[6]=vec2[6](vec2(0,-1),vec2(1,-1),vec2(1,1),vec2(0,-1),vec2(1,1),vec2(0,1));
        vec2 c=corner[source_vertex_id%6];
        float t=(float(source_vertex_id/6)+c.x)/float(segments);
        float id=float(source_instance_id),outer=step(29.,id);
        if(id>=39.){
          float n=id-39.,melt=smoothstep(2.73,3.32,age);
          float flick=fract(age*(2.2+v_seed(n+11.)*1.9)+v_seed(n+59.));
          float flare=.18+.82*smoothstep(.01,.12,flick)*(1.-smoothstep(.57,.94,flick));
          float life=smoothstep(1.07,1.32,age)*(1.-smoothstep(2.62+.31*v_seed(n+87.),3.27+.11*v_seed(n+39.),age));
          if(n>=12.){
            life=smoothstep(1.074+n*.003,1.15+n*.002,age)*(1.-smoothstep(1.175+n*.004,1.29+n*.005,age));
            flare*=.74;
          }
          vec3 p=v_wakePath(t,n,flick,melt);
          vec3 tangent=v_wakePath(t+.002,n,flick,melt)-v_wakePath(t-.002,n,flick,melt);
          float taper=smoothstep(0.,.15,t)*(1.-smoothstep(.77,1.,t));
          float w=(.014+.024*v_seed(n+113.))*taper*(.72+.28*sin(t*19.+n));
          world=p+c.y*w*normalize(cross(eye-p,tangent));
          strip=vec4(t,c.y,life*flare*taper,.84);
          style=vec3(id,0.,v_seed(n+22.));
          clip_result=source_transform*vec4(world,1.);return clip_result;
        }
        if(age>1.4){clip_result=vec4(2.,2.,2.,1.);return clip_result;}
        float jet=step(33.,id);
        float birth=mix(.055+.16*v_seed(id+19.),.031+.28*v_seed(id+27.),outer);
        birth=mix(birth,.051+.103*v_seed(id+47.),jet);
        float elapsed=age-birth;
        float exitAt=mix(.77+.30*v_seed(id+83.),.18+.35*v_seed(id+83.),outer);
        exitAt=mix(exitAt,.16+.19*v_seed(id+71.),jet);
        float life=smoothstep(0.,mix(.10,.042,outer),elapsed)*(1.-smoothstep(exitAt,exitAt+mix(.33,.23,outer),elapsed));
        vec3 p=v_path(t,id,elapsed,outer);
        vec3 tangent=v_path(t+.002,id,elapsed,outer)-v_path(t-.002,id,elapsed,outer);
        vec3 ribbonNormal=normalize(cross(eye-p,tangent));
        float taper=smoothstep(0.,.13,t)*(1.-smoothstep(.74,1.,t));
        float width=mix(.008+v_seed(id+71.)*.018,.021+v_seed(id+31.)*.047,outer);
        width*=taper*(.7+.3*sin(t*13.+id));
        world=p+c.y*width*ribbonNormal;
        float nearSide=.50+.50*dot(normalize(eye-vec3(0.,1.,0.)),normalize(vec3(p.x,.2,p.z)));
        strip=vec4(t,c.y,life*taper,nearSide);
        style=vec3(id,outer,v_seed(id+13.));
        clip_result=source_transform*vec4(world,1.);
      return clip_result;}

      
      
      
      
      
      
      vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
        if(interpolated_world.y<groundY||interpolated_strip.z<.008)discard;
        float t=interpolated_strip.x,edge=abs(interpolated_strip.y),id=interpolated_style.x,outer=interpolated_style.y;
        float skip=smoothstep(-.42,.09,sin(t*19.+id*2.9)+.51*sin(t*41.-id*2.+age*9.));
        float bristle=.72+.28*sin(t*109.+id*2.13+age*17.);
        float profile=exp(-edge*edge*3.7)*(1.-smoothstep(.73,1.,edge));
        float pulse=.50+.50*sin(t*11.+id*.94-age*7.6);
        float intensity=(.44+.56*interpolated_strip.w)*(.48+interpolated_style.z*.56)*(.51+.49*pulse);
        float opacity=interpolated_strip.z*profile*bristle*mix(.58+.42*skip,.10+.90*skip,outer);
        vec3 dye=mix(vec3(.12,.53,1.12),vec3(3.07,3.70,4.12),(.43+.57*pulse)*(1.-.55*edge));
        float snap=step(33.,id)*(1.-smoothstep(.22,.47,age));
        if(id>=39.){
          dye=mix(vec3(.18,.42,1.24),vec3(1.98,2.38,3.55),(.27+.73*pulse)*(1.-.63*edge));
          intensity*=1.47;
        }
        pixel_result=vec4(dye*intensity*opacity*(1.+.92*snap),opacity*.24);
      return pixel_result;}
void vertex(){
vec3 local_world;
vec4 local_strip;
vec3 local_style;
vec4 point=source_vertex(int(UV.x),int(UV.y),local_world,local_strip,local_style);
interpolated_world=local_world;
interpolated_strip=local_strip;
interpolated_style=local_style;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb/max(light.a,0.000001));ALPHA=light.a;}
