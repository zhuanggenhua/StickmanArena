shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"

uniform sampler2D sceneDepth : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler3D noiseTex : filter_linear,repeat_enable;
uniform vec3 world_origin;
uniform vec3 axis_x;
uniform vec3 axis_z;
uniform float pixel_size;
uniform vec3 center;
uniform float clock;
uniform float age;
uniform float radius;
uniform float ground;
uniform int mode;
uniform int hasDepth=1;
uniform mat3 beam_space;
vec3 to_source(vec3 world){vec3 p=(world-world_origin)/pixel_size;return vec3(dot(p,axis_x)+245.0,318.0-p.y,dot(p,axis_z));}
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
      float source_noise(vec3 p){return texture(noiseTex,p/48.).r;}
      float source_fbm(vec3 p){return .68*source_noise(p)+.24*source_noise(p*2.03+17.3)+.08*source_noise(p*4.07+11.8);}
      vec2 source_box(vec3 ro,vec3 rd,vec3 extent){vec3 a=(-extent-ro)/rd,b=(extent-ro)/rd;vec3 mn=min(a,b),mx=max(a,b);return vec2(max(max(mn.x,mn.y),mn.z),min(min(mx.x,mx.y),mx.z));}
      float source_coreShape(vec3 p){
        float grow=1.-exp(-max(age,0.)*18.);
        vec3 q=p-vec3(6.,-min(age*153.,82.),0.);
        float shrink=1.-.64*smoothstep(.34,.85,age);
        return length(q/vec3(1.,1.23,.79))-(36.+75.*grow)*shrink+sin(q.y*.05+q.x*.028)*5.*grow;
      }
      float source_fireShape(vec3 p){
        float base=source_coreShape(p);
        for(int i=0;i<7;i++){
          float f=float(i),an=f*2.39996+.77;
          float delay=mod(f*19.,13.)*.010;
          float elapsed=max(0.,age-delay);
          float open=1.-exp(-elapsed*(10.+mod(f,3.)*2.));
          float settle=smoothstep(.30+delay,.72+delay,age);
          vec3 dir=normalize(vec3(cos(an),-.77+.43*sin(an*1.4),sin(an)));
          vec3 offset=dir*(49.+mod(f*21.,49.))*open+vec3(dir.x*settle*42.,-min(elapsed*106.,71.),dir.z*settle*25.);
          vec3 q=(p-offset)/vec3(1.16,1.14+mod(f,3.)*.26,.84);
          float rr=(32.+mod(f*17.,30.))*open*(1.-.68*settle);
          vec3 u=normalize(q+vec3(.001));
          float lip=sin(u.y*9.+u.x*6.-u.z*4.+f)+.5*sin(u.x*18.+u.y*7.+f);
          float d=length(q)-rr+lip*4.*open;
          // A tapered radial split lets the brighter interior show through.
          float seam=dot(u,normalize(vec3(cos(an+.8),.33,sin(an+.8))));
          float gap=(.044+.060*smoothstep(.21,.55,elapsed))-abs(seam+.20);
          d=max(d,gap*38.*smoothstep(.075,.24,elapsed)-(1.-smoothstep(.09,.23,elapsed))*10.);
          float join=max(17.-abs(base-d),0.)/17.;
          base=min(base,d)-join*join*4.25;
        }
        return base;
      }
      float source_smokeShape(vec3 p){
        float rise=max(0.,age-.38),spread=1.-exp(-rise*1.7);
        float a=atan(p.z,p.x),r=length(p.xz/vec2(1.,.74)),h=ground-center.y-p.y;
        float flank=sin(a*3.+.66)+.45*sin(a*7.-rise*2.);
        float smoke_radius=55.+spread*155.+14.*flank;
        float curl=1.-smoothstep(1.0,1.88,age);
        float splits=sin(a*5.+rise*2.)+.35*sin(a*10.+rise*4.-1.);
        float breakApart=smoothstep(.83,1.65,age);
        float crest=(.5+.5*sin(a*6.-rise*3.))*curl;
        float rim=length(vec2((r-smoke_radius)*(.74+.34*spread),(h-11.-flank*6.-crest*31.)*.86))-(6.+9.*curl);
        return max(rim,(splits-.3+1.12*breakApart)*29.);
      }
      vec4 shade(vec2 uv,mat4 invVP,vec3 eye){vec4 result=vec4(0.0);
        vec4 far=invVP*vec4(uv*2.0-1.0,CLIP_SPACE_FAR,1.0);vec3 rd=normalize(to_source(far.xyz/far.w)-eye),ro=eye-center;
        vec3 world_ray=rd;
if(mode==0&&age>=0.0){ro=beam_space*ro;rd=beam_space*rd;}
float flight=smoothstep(0.,.060,age);
        vec3 ballScale=vec3(1.+.46*flight,1.-.15*flight,1.-.15*flight);
        vec3 extent=mode==0?radius*ballScale+2.:vec3(325.,410.,310.);
        vec2 interval=source_box(ro,rd,extent);float begin=max(interval.x,0.),end=interval.y;if(begin>=end)discard;
        if(hasDepth==1){float d=texture(sceneDepth,uv).r;if(d>0.000001){vec4 p=invVP*vec4(uv*2.-1.,d*2.-1.,1);end=min(end,dot(to_source(p.xyz/p.w)-eye,world_ray));}}
        if(begin>=end)discard;
        if(mode==0){
          vec3 origin=ro/ballScale, ray=rd/ballScale;
          float a=dot(ray,ray), b=dot(origin,ray);
          float disc=b*b-a*(dot(origin,origin)-radius*radius);
          if(disc<0.)discard;
          float hit=(-b-sqrt(disc))/a;
          if(hit<begin||hit>end)discard;
          vec3 n=normalize(origin+ray*hit);
          float face=max(0.,dot(-normalize(ray),n));
          vec3 flow=n*3.2+vec3(.34,-.41,.25)*clock;
          float clouds=source_fbm(flow+source_fbm(flow*1.8-clock*.5)*1.8);
          float fleck=source_fbm(flow*5.3+vec3(.3,.6,-.2)*clock);
          float cap=clamp(.44-.41*n.y-.19*n.x+.42*(clouds-.5),0.,1.);
          vec3 color=mix(vec3(.053,.052,.111),vec3(.156,.137,.266),cap);
          color+=vec3(.045,.04,.082)*(clouds-.5)+vec3(.035,.027,.045)*(fleck-.5);
          color*=.64+.36*smoothstep(.0,.43,face);
          return vec4(color,1.);
        }
        float ds=(end-begin)/88.;vec4 acc=vec4(0.);
        bool fireSeen=false;
        float fireFade=1.-smoothstep(.48,.99,age);
        float dustFade=smoothstep(.11,.44,age)*(1.-smoothstep(1.04,2.20,age));
        for(int i=0;i<88;i++){
          float t=begin+(float(i)+.5)*ds;vec3 p=ro+rd*t;
          if(p.y+center.y>ground+.5)continue;
          float dustDistance=dustFade>.001?source_smokeShape(p):90.;
          if(dustDistance<23.){
            float winds=source_noise(p*.05+vec3(age*.7,-age,age*.29));
            float dust=(1.-smoothstep(-3.,23.,dustDistance+8.*winds))*dustFade*ds*.013;
            float warm=.6*exp(-length(p.xz)/180.)*(1.-smoothstep(.67,1.35,age));
            vec3 shade=mix(vec3(.19,.17,.19),vec3(.52,.34,.19),warm);
            acc+=vec4(shade*dust,dust)*(1.-acc.a);
          }
          if(fireSeen||fireFade<=.001||source_fireShape(p)>0.)continue;
          float lo=max(begin,t-ds),hi=t;
          for(int j=0;j<6;j++){
            float m=(lo+hi)*.5;vec3 q=ro+rd*m;
            if(source_fireShape(q)<=0.)hi=m;else lo=m;
          }
          p=ro+rd*hi;
          float band=sin(p.y*.021+p.x*.017-p.z*.019-age*3.8)+.64*sin(p.x*.013+p.z*.021+1.2);
          float notch=sin(p.x*.041-p.z*.025+p.y*.018-age*6.);
          fireSeen=true;
          float white=1.-smoothstep(.13,.34,age);
          vec3 axis=normalize(p-vec3(0,-min(age*81.,66.),0)+vec3(.001));
          float ribbon=sin(axis.x*7.+axis.z*8.+.7*sin(axis.y*11.)-age*4.);
          float face=axis.y*.14+axis.z*.11+band*.40+ribbon*.39;
          vec3 color=mix(vec3(.29,.041,.054),vec3(1.27,.26,.091),smoothstep(-.41,-.32,face));
          color=mix(color,vec3(1.95,.67,.23),smoothstep(-.08,.045,face));
          color=mix(color,vec3(2.23,1.54,.73),smoothstep(.29,.39,face));
          color=mix(color,vec3(.18,.034,.06),smoothstep(.94,1.,notch)*smoothstep(.17,.44,age)*.55);
          float core=1.-smoothstep(1.,8.,abs(source_coreShape(p)));
          color=mix(color,vec3(2.95,2.20,1.34),core*(.50+.46*smoothstep(-.4,.63,band)));
          color=mix(color,vec3(4.25,3.64,2.70),white*.91);
          float alpha=fireFade*.97;
          acc+=vec4(color*alpha,alpha)*(1.-acc.a);
          if(acc.a>.985)break;
        }
        if(acc.a<.004)discard;result=acc;
      return result;}
void fragment(){vec4 light=shade(SCREEN_UV,INV_VIEW_MATRIX*INV_PROJECTION_MATRIX,to_source(INV_VIEW_MATRIX[3].xyz));ALBEDO=transported(light.rgb);ALPHA=light.a;}
