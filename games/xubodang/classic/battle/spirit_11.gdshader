shader_type spatial;
render_mode unshaded,fog_disabled,cull_back,depth_draw_never,blend_premul_alpha,depth_test_disabled;
#include "source_hdr_transport.gdshaderinc"
#define STUDIO
#define ARENA_WAKE
#define ANIME_BURST
uniform mat4 source_transform;
uniform float age;
uniform vec3 eye;
uniform bool clipOpaque;
uniform float groundY;
uniform sampler2D opaqueDepth : hint_depth_texture,filter_nearest,repeat_disable;
varying vec3 interpolated_proxy;
varying flat mat4 actual_projection;




    
    
    
    
    #ifdef STUDIO
    float v_extentAt(float argument_age){
      #ifdef ARENA_WAKE
      #ifdef ANIME_BURST
      return 1.85+1.32*smoothstep(.54,1.29,argument_age);
      #else
      return 2.06+1.11*smoothstep(.84,1.29,argument_age);
      #endif
      #else
      return 2.06+.70*smoothstep(.72,1.42,argument_age);
      #endif
    }
    #else
    float v_extentAt(float argument_age){return 1.48;}
    #endif
    vec4 source_vertex(vec3 position,int source_vertex_id,int source_instance_id,out vec3 proxy){vec4 clip_result=vec4(0.0);
      proxy=vec3(0.,.98,0.)+position*v_extentAt(age);
      clip_result=source_transform*vec4(proxy,1.);
    return clip_result;}




    
    
    
    
    
    
    
    
    

    float f_hash3(vec3 p){
      p=fract(p*.1031);p+=dot(p,p.yzx+33.33);
      return fract((p.x+p.y)*p.z);
    }
    float f_noise3(vec3 p){
      vec3 c=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(f_hash3(c),f_hash3(c+vec3(1,0,0)),f.x),
                     mix(f_hash3(c+vec3(0,1,0)),f_hash3(c+vec3(1,1,0)),f.x),f.y),
                 mix(mix(f_hash3(c+vec3(0,0,1)),f_hash3(c+vec3(1,0,1)),f.x),
                     mix(f_hash3(c+vec3(0,1,1)),f_hash3(c+1.),f.x),f.y),f.z);
    }
    #ifdef STUDIO
    float f_extentAt(float argument_age){
      #ifdef ARENA_WAKE
      #ifdef ANIME_BURST
      return 1.85+1.32*smoothstep(.54,1.29,argument_age);
      #else
      return 2.06+1.11*smoothstep(.84,1.29,argument_age);
      #endif
      #else
      return 2.06+.70*smoothstep(.72,1.42,argument_age);
      #endif
    }

    vec4 f_groundVortex(vec3 p){
      vec2 plane=(p.xz-vec2(.04,-.02))*vec2(.98,1.06);
      float r=length(plane)*.73,a=atan(plane.y,plane.x);
      if(r>2.14||p.y>.95)return vec4(0.);
      float swing=a-age*1.75-3.7*r;
      vec3 flow=vec3(cos(swing)*r,p.y*2.3,sin(swing)*r);
      float vapor=f_noise3(flow*5.8+vec3(.2,age*.71,.45));
      float billow=f_noise3(flow*11.2+vec3(-.04,-age*.98,.78));
      float fleck=f_noise3(flow*18.1+vec3(.3,-age*1.38,.71));
      float roll=f_noise3(vec3(plane*8.6,p.y*7.1+.31*age));
      float curl=f_noise3(vec3(plane*4.1,p.y*3.3-age*.68));
      float margin=r+.42*(vapor-.50)+.29*(billow-.45)+.18*(roll-.40)+.073*sin(7.*a+age*.8);
      float outflow=1.-smoothstep(1.27,1.78,margin);
      float heat=abs(fract((a-3.93*r-age*1.61)*.477465+.32*vapor+.18*billow+.12*curl+.5)-.5);
      float shoulder=exp(-heat*5.9),streak=exp(-heat*(10.+16.*fleck));
      float upper=.16+.35*vapor+.27*smoothstep(.69,1.44,r);
      float height=exp(-p.y*p.y/(upper*upper));
      float core=1.-smoothstep(.99,1.52,r+.21*vapor);
      float tuft=smoothstep(.28,.71,curl*.37+roll*.41+billow*.22);
      float smoke=(.19+.96*smoothstep(.22,.76,vapor*.37+billow*.22+.41*tuft))*height;
      float soot=(.93+3.06*smoothstep(.65,1.40,r))*smoke;
      float gas=(soot+3.03*height*core*streak)*outflow*smoothstep(0.,.061,p.y);
      float taper=smoothstep(.24,.86,fleck+.30*vapor+.18*(roll-.5));
      float pulse=.28+.72*smoothstep(.21,.83,f_noise3(flow*8.8+vec3(age*5.,.2,1.)));
      float splinter=exp(-abs(fract(heat*3.+.36*billow+age*.48+.5)-.5)*19.)*shoulder;
      vec3 light=vec3(.010,.017,.027)*(1.+vapor);
      light+=vec3(.13,.27,.68)*core*shoulder*(.68+.65*vapor);
      light+=vec3(.92,1.33,2.29)*core*height*streak*(.62+1.53*taper*pulse);
      float eddy=smoothstep(.47,.80,billow*.62+curl*.38);
      light+=vec3(.34,.65,1.52)*splinter*core*eddy*pulse;
      light+=vec3(.032,.053,.081)*tuft*smoothstep(.82,1.42,r)*smoothstep(.05,.39,p.y);
      return vec4(light,gas*(1.-smoothstep(1.71,2.19,age)));
    }

    #ifdef ARENA_WAKE
    vec4 f_arenaAftershock(vec3 p){
      float r=length(p.xz),a=atan(p.z,p.x);
      if(r>3.10||p.y>1.05)return vec4(0.);
      float disperse=smoothstep(2.62,3.45,age);
      float tail=1.-smoothstep(2.86,3.44,age);
      vec2 plane=p.xz;
      float billow=f_noise3(vec3(plane*3.4,p.y*3.3-.74*age));
      float rag=f_noise3(vec3(plane*7.9+.19*billow,p.y*5.8-.32*age));
      float pattern=f_noise3(vec3(plane*2.27,p.y*3.05-.31*age));
      float asym=.16*sin(3.*a+.45*age)+.11*sin(7.*a-.31*age);
      float rim=2.13+asym+.28*(billow-.49)+.17*(rag-.43);
      float edge=1.-smoothstep(rim-.25,rim+.22,r);
      float banks=smoothstep(.87,1.57,r);
      float hole=smoothstep(.10,.30,pattern-.06*rag-disperse*.72);
      float clump=smoothstep(.30,.77,.53*billow+.47*rag);
      float rib=.5+.5*sin(6.*a+.73*billow+.32*age);
      float lobe=smoothstep(.36,.72,.59*clump+.24*rib+.17*pattern);
      float front=smoothstep(.24,.89,sin(a));
      float top=(.13+banks*(.16+.22*lobe)+.09*billow)*(1.-.50*disperse);
      float vertical=1.-smoothstep(top*.32,top+.13,p.y);
      float floor=smoothstep(.004,.053,p.y);
      float soot=vertical*edge*floor*hole*(.17+banks*(.49+3.10*lobe))*(1.-.43*front);

      // Arc filaments turn at several heights. The bright knots break
      // apart ahead of the heavier soot, which separates into lobes.
      float motion=a-1.43*age-1.57*r;
      vec3 flow=vec3(cos(motion)*r,p.y*3.1,sin(motion)*r);
      float stir=f_noise3(flow*5.6+vec3(.19,age*.91,.42));
      float sparks=f_noise3(flow*12.7+vec3(age*3.6,.74,-age*.5));
      float arms=(a*2.-r*5.40-age*3.12+p.y*2.18)/6.2831853;
      float twist=arms+.19*(stir-.5)+.043*sin(a*9.+r*8.-age*4.2);
      float band=abs(fract(twist+.5)-.5);
      float stretched=abs(fract(twist*2.0+.37+.092*stir+.5)-.5);
      float line=exp(-band*(10.+8.*rag));
      float lace=exp(-stretched*16.)*smoothstep(.32,.74,rag);
      float ridgeY=.31+.27*smoothstep(.25,1.53,r)+.17*stir+.09*sin(a*2.+r*4.-age*1.9);
      float lift=exp(-pow((p.y-ridgeY*(1.-.53*disperse))/.17,2.));
      float hot=1.-smoothstep(1.48+.17*stir,2.26+.18*stir,r);
      float knot=.35+.65*smoothstep(.20,.79,.60*sparks+.40*stir);
      float stream=hot*lift*(line+lace*.37)*knot*edge*floor;
      float sparksMask=smoothstep(.48,.82,sparks+.13*rag);
      float loss=1.-smoothstep(2.76+.14*stir,3.31+.09*rag,age);
      float embers=(.76+3.32*sparksMask)*stream*loss;
      vec3 smokeLight=vec3(.020,.033,.054)*(.56+.72*clump)+vec3(.020,.045,.090)*stream;
      vec3 emission=mix(vec3(.11,.25,.73),vec3(1.28,1.57,2.30),sparksMask*.87+line*.13);
      float density=soot*tail+embers;
      return vec4((smokeLight*soot*tail+emission*embers)/max(.00001,density),density);
    }
    #endif

    #ifdef ANIME_BURST
    vec4 f_animeBurstDust(vec3 p){
      float r=length(p.xz),a=atan(p.z,p.x);
      if(r>2.94||p.y>1.92)return vec4(0.);
      float edgeNoise=f_noise3(p*5.9+vec3(.3,age*2.1,.58));
      float breath=f_noise3(p*2.35+vec3(.8,-age*.43,.2));
      float ground=smoothstep(.009,.092,p.y);
      float dust=0.;
      vec3 dustLight=vec3(0.);
      float sector=floor(a*(8./6.2831853)+.5);
      for(int k=-1;k<=1;k++){
        float bank=mod(sector+float(k),8.);
        float seed=f_hash3(vec3(bank,.3,1.7));
        float jitter=f_hash3(vec3(bank,2.1,.82));
        float elapsed=age-.19-.43*seed;
        if(elapsed<=0.)continue;
        float roll=1.-exp(-elapsed*(1.29+1.63*jitter));
        float drop=smoothstep(.89,2.52,elapsed);
        float breakUp=smoothstep(1.12,2.57,elapsed);
        float az=(bank+.14*(seed-.5))*6.2831853/8.;
        vec2 facing=vec2(cos(az),sin(az));
        vec2 across=vec2(-facing.y,facing.x);
        float reach=.62+roll*(1.18+.47*seed);
        vec2 shift=p.xz-reach*facing;
        float height=.07+(.34+.53*jitter)*roll*(1.-.66*drop);
        float side=.23+.30*roll+seed*.13;
        float yScale=(.28+.42*jitter)*(.30+.70*roll)*(1.-.46*drop);
        vec3 local=vec3(dot(shift,facing)/(side*.93), (p.y-height)/yScale,
                        dot(shift,across)/(side*1.27));
        vec3 sideRoll=(local-vec3(.48,.29,.49*(2.*seed-1.)))/vec3(.68,.77,.79);
        vec3 topRoll=(local-vec3(-.29,.53,-.41*(2.*jitter-1.)))/vec3(.64,.69,.58);
        float wave=min(min(length(local),length(sideRoll)),length(topRoll))
          +.32*(breath-.50)+.21*(edgeNoise-.48);
        float lip=1.-smoothstep(.69,.89,wave);
        float gap=smoothstep(.10,.33,breath+.13*edgeNoise-.56*breakUp);
        float life=smoothstep(0.,.37,elapsed)*(1.-smoothstep(1.38,2.76,elapsed));
        float puff=ground*lip*gap*life*(3.1+1.21*seed);
        float crown=smoothstep(-.27,.54,local.y+.22*(edgeNoise-.5));
        vec3 shadow=vec3(.26,.235,.205)*(.77+.23*breath);
        vec3 pale=vec3(.85,.81,.70)*(.81+.19*edgeNoise);
        vec3 light=mix(shadow,pale,crown)+vec3(.029,.084,.117)*(1.-drop);
        dust+=puff;
        dustLight+=light*puff;
      }
      float retreat=1.-.62*smoothstep(.58,1.15,age);
      return vec4(dustLight/max(.00001,dust),dust*retreat*(1.-smoothstep(1.63,2.60,age)));
    }

    vec4 f_animeDustVortex(vec3 p){
      if(p.y<.0||p.y>.76)return vec4(0.);
      vec2 plane=p.xz;
      float r=length(plane),angle=atan(plane.y,plane.x);
      float lift=smoothstep(.32,.79,age);
      float sink=smoothstep(1.13,2.50,age);
      float survival=lift*(1.-smoothstep(1.81,2.66,age));
      float outer=mix(.71,2.03,lift)-.79*sink;
      if(r>outer+.25||r<.12)return vec4(0.);
      float spin=angle-3.85*age-.50*age*age;
      float winding=spin+2.75*log(.31+r);
      vec2 flow=vec2(cos(spin),sin(spin))*r;
      float swell=f_noise3(vec3(flow*4.2,p.y*5.9));
      float grain=f_noise3(vec3(flow*10.7,p.y*7.6+.09*age));
      float crest=cos(3.*winding+.32*sin(2.*spin)+.73*(swell-.5));
      float arm=smoothstep(.13,.88,crest+.38*(swell-.5));
      float taper=smoothstep(.12,.36,r)*(1.-smoothstep(outer-.36,outer+.14,r+.18*swell));
      float height=(.16+.26*swell+.09*arm)*(1.-.52*sink);
      float depth=smoothstep(.006,.059,p.y)*(1.-smoothstep(height*.34,height+.15,p.y));
      float rag=mix(.61+.39*grain,smoothstep(.22,.80,grain+.19*swell),sink);
      float plume=arm*taper*depth*survival*rag;
      float lit=smoothstep(.29,.80,p.y/max(.05,height)+.17*swell);
      vec3 base=vec3(.035,.15,.215)*(1.-.18*grain);
      vec3 rim=mix(vec3(.14,.64,.81),vec3(.60,1.18,1.28),lit);
      return vec4(mix(base,rim,.32+.68*lit)*mix(1.,.48,sink),4.1*plume);
    }
    #endif

    vec4 f_pressureDust(vec3 p,float argument_age){
      float r=length(p.xz),a=atan(p.z,p.x);
      float speed=1.-exp(-max(0.,argument_age-.05)*5.2);
      float front=(.61+1.92*speed)*(.91+.11*sin(3.*a+.9)+.055*sin(7.*a-argument_age*4.));
      float drift=f_noise3(p*6.+vec3(0.,argument_age*2.4,0.));
      float thickness=.11+.20*speed;
      float wave=exp(-pow((r-front+.085*(drift-.5))/thickness,2.));
      float spread=exp(-p.y*p.y/(.022+.12*speed*drift));
      float pulse=smoothstep(.065,.17,argument_age)*(1.-smoothstep(.25,.62,argument_age));
      float bands=smoothstep(.19,.72,drift+.20*cos(6.*a-r*4.+argument_age*4.));
      float density=1.84*wave*spread*pulse*(.33+.67*bands)*smoothstep(0.,.046,p.y);
      return vec4(mix(vec3(.19,.33,.42),vec3(.47,.69,.94),bands),density);
    }
    #else
    float f_extentAt(float argument_age){return 1.48;}
    #endif

    // One sample lies inside the burst. Radial flow and extinction use
    // the same field on both sides of the rotating energy.
    vec4 f_medium(vec3 p,float life,float collapse){
      #ifdef STUDIO
      vec3 above=p-vec3(.024,groundY,-.034);
      vec3 q=above;
      float drive=1.-exp(-age*11.4);
      q.xz/=mix(.58,1.58,drive)-.39*collapse;
      q.y/=mix(.57,1.48,drive)-1.19*collapse;
      #else
      vec3 q=p-vec3(.07,1.13-.79*collapse,-.04);
      q.yz=mat2(vec2(.95,-.31),vec2(.31,.95))*q.yz;
      q.xz/=1.-.32*collapse;
      q.y/=.98-.46*collapse;
      #endif
      float r=length(q.xz),a=atan(q.z,q.x);
      float twist=a+q.y*1.05-age*3.8;
      vec3 drift=vec3(cos(twist)*r,q.y,sin(twist)*r);
      float mass=f_noise3(drift*3.7+vec3(.05,age*.77,.61));
      float fiber=f_noise3(vec3(drift.xz*8.5,q.y*26.-age*4.));
      float shape=length(vec2(r*.92,q.y));
      float envelope=1.-smoothstep(.70,.99,shape+.16*(mass-.48));
      #ifdef STUDIO
      float baseFade=smoothstep(0.,.062,above.y);
      envelope*=1.-smoothstep(.97,1.06,q.y);
      float folding=smoothstep(.33,.81,collapse);
      #ifdef ANIME_BURST
      vec4 groundGas=age>.45?f_animeBurstDust(above):vec4(0.);
      groundGas.a*=smoothstep(.45,.75,age);
      if(age>.32){
        vec4 swirl=f_animeDustVortex(above);
        float total=groundGas.a+swirl.a;
        groundGas=vec4((groundGas.rgb*groundGas.a+swirl.rgb*swirl.a)/max(.00001,total),total);
      }
      #else
      #ifdef ARENA_WAKE
      vec4 groundGas=folding>.001?f_arenaAftershock(above):vec4(0.);
      #else
      vec4 groundGas=folding>.001?f_groundVortex(above):vec4(0.);
      #endif
      groundGas.a*=folding;
      if(age<.62)groundGas=f_pressureDust(above,age);
      #endif
      #ifdef ANIME_BURST
      if(envelope*baseFade<.002)return groundGas;
      #else
      if(envelope*baseFade<.002&&(age>=.34||length(above-vec3(.16,.48,-.04))>1.37))return groundGas;
      #endif
      #else
      float baseFade=smoothstep(.0,.15,p.y);
      if(envelope*baseFade<.002)return vec4(0.);
      #endif

      float contraction=clamp(q.y+.30,0.,1.4);
      #ifdef STUDIO
      // The emissive wave is an upper dome. Its widest cross section
      // meets the floor instead of hovering at the center of a sphere.
      float domeY=clamp(q.y,0.,1.);
      float radius=.93*sqrt(1.-domeY*domeY)+.075*(mass-.5);
      float layer=exp(-pow((r-radius)/(.153-.022*contraction),2.));
      #else
      float radius=.76-.19*contraction+.12*(mass-.5);
      float layer=exp(-pow((r-radius)/(.119-.028*contraction),2.));
      #endif
      float spine=exp(-3.6*shape*shape)*(1.-.89*smoothstep(.05,.52,q.y));
      float axis=(q.y+.20*r+.07*sin(a+.7))*5.5+a/6.2831853-age*.93;
      float warp=.14*sin(2.*twist+5.7*q.y)+.22*(mass-.5)+.052*(fiber-.5);
      float spiral=abs(fract(axis+warp+.5)-.5);
      float band=1.-smoothstep(.044+.07*fiber,.19+.059*fiber,spiral);
      float filament=exp(-abs(fract((axis+warp)*2.+.35*fiber+.5)-.5)*11.);
      float surge=.21+.79*smoothstep(-.47,.81,cos(twist+.58-q.y*1.4));
      float wisps=smoothstep(.26,.72,mass*.70+fiber*.30);
      vec3 hotspot=(q-vec3(.37,.32,.47))*vec3(1.24,1.40,1.13);
      float knot=exp(-4.8*dot(hotspot,hotspot));
      float pulse=exp(-pow((age-.29)/.115,2.));
      float hotArc=layer*smoothstep(-.63,.70,cos(twist-.2-q.y*.9));
      float hotBands=hotArc*band*(.64+.36*wisps)+.43*pulse*layer*band;

      float density=(.15+.54*wisps+1.72*layer*(.29+.71*band)+.55*spine+.32*knot)*baseFade*envelope*life;
      vec3 emission=vec3(.046,.23,.40)*(.68+wisps);
      emission+=vec3(.51,.83,1.07)*layer*surge*(.47+.65*filament);
      emission+=vec3(2.20,2.77,3.31)*layer*band*(.43+.57*surge);
      emission+=vec3(3.05,3.47,3.84)*hotBands+vec3(1.22,1.46,1.63)*knot;
      #ifdef STUDIO
      emission*=.48+.25*pulse;
      float push=1.-exp(-max(0.,age-.009)*11.2);
      float basalEdge=exp(-pow((length(above.xz)-1.48*push)/(.11+.05*push),2.));
      float basalSheet=exp(-pow((above.y-.07)/(.067+.04*mass),2.));
      float basalFlash=1.-smoothstep(.33,.88,age);
      float front=basalSheet*basalEdge*basalFlash;
      density+=2.25*front*life*baseFade;
      emission+=vec3(.48,1.47,2.12)*front*(.48+.52*wisps);
      float fissure=smoothstep(-.55,.53,sin(3.*a+q.y*4.6-age*4.1)+.58*(2.*mass-1.));
      density*=.48+.52*fissure;
      float helicalPhase=(q.y+.16*r)*6.1+a/6.2831853-age*1.04+.15*mass;
      float sheet=exp(-abs(fract(helicalPhase+.5)-.5)*13.);
      emission+=vec3(.73,1.07,1.52)*sheet*layer*(.48+.52*surge);
      float unwound=(q.y+.12*r)*9.1+a/6.2831853-age*1.23+.14*mass;
      float threads=exp(-abs(fract(unwound+.5)-.5)*(16.+10.*fiber));
      float whiteArc=smoothstep(-.62,.88,cos(twist+.60+q.y*1.15));
      float wake=(.16+.84*smoothstep(.10,.77,fiber))*layer;
      emission+=vec3(.92,1.30,1.84)*threads*wake*(.35+.65*whiteArc);
      emission+=vec3(.37,.56,.91)*filament*layer;
      float settle=smoothstep(.59,.94,collapse);
      emission=mix(emission,emission*vec3(.34,.47,.81),settle);
      #ifdef ANIME_BURST
      float upperGas=density*(1.-folding),sigma=upperGas+groundGas.a;
      return vec4((emission*upperGas+groundGas.rgb*groundGas.a)/max(.00001,sigma),sigma);
      #else
      float shockTiming=smoothstep(.072,.166,age)*(1.-smoothstep(.193,.340,age));
      vec3 focus=vec3((above.x-.16)*.93,above.y-.48,above.z+.04);
      float shockShape=1.-smoothstep(.48+shockTiming*.27,.93+shockTiming*.22,length(focus)+.18*(mass-.5));
      float ignition=6.9*shockTiming*shockShape*baseFade*(.62+.38*mass);
      vec3 flash=vec3(2.37,2.83,3.14)*(.76+.24*fiber);
      float upperGas=density*(1.-folding),sigma=upperGas+groundGas.a+ignition;
      vec3 energy=emission*upperGas+groundGas.rgb*groundGas.a+flash*ignition;
      return vec4(energy/max(.00001,sigma),sigma);
      #endif
      #else
      return vec4(emission,density);
      #endif
    }

    vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
      vec3 ray=normalize(interpolated_proxy-eye),delta=eye-vec3(0.,.98,0.);
      float extent=f_extentAt(age);
      float b=dot(delta,ray),h=b*b-dot(delta,delta)+extent*extent;
      if(h<=0.)discard;
      vec2 span=vec2(max(0.,-b-sqrt(h)),-b+sqrt(h));
      #ifdef STUDIO
      float floorOffset=groundY-eye.y;
      #else
      float floorOffset=-eye.y;
      #endif
      if(ray.y<-.0001)span.y=min(span.y,floorOffset/ray.y);
      if(ray.y>.0001)span.x=max(span.x,floorOffset/ray.y);
      if(clipOpaque){
        float scene=texture(opaqueDepth,sample_uv).r;
        if(scene>0.000001){
          vec4 origin=actual_projection*vec4(eye,1.),direction=actual_projection*vec4(ray,0.);
          float z=scene*2.-1.;
          span.y=min(span.y,(z*origin.w-origin.z)/(direction.z-z*direction.w));
        }
      }
      if(span.y<=span.x)discard;
      #ifdef STUDIO
      float life=smoothstep(.048,.17,age)*(1.-smoothstep(1.04,2.06,age));
      #ifdef ARENA_WAKE
      #ifdef ANIME_BURST
      float collapse=smoothstep(.87,1.80,age);
      #else
      float collapse=smoothstep(.83,1.36,age);
      #endif
      #else
      float collapse=smoothstep(.87,1.80,age);
      #endif
      #else
      float life=smoothstep(.058,.32,age)*(1.-smoothstep(.83,1.34,age));
      float collapse=smoothstep(.79,1.37,age);
      #endif
      #ifdef STUDIO
      const int samples=69;
      #else
      const int samples=52;
      #endif
      float stride=(span.y-span.x)/float(samples);
      vec3 accumulated=vec3(0.);
      float transmission=1.;
      for(int i=0;i<samples;i++){
        float t=span.x+(float(i)+.5)*stride;
        vec4 gas=f_medium(eye+ray*t,life,collapse);
        float alpha=1.-exp(-gas.a*stride);
        accumulated+=transmission*gas.rgb*alpha;
        transmission*=1.-alpha;
        if(transmission<.025)break;
      }
      pixel_result=vec4(accumulated,1.-transmission);
    return pixel_result;}
void vertex(){
vec3 local_proxy;
vec4 point=source_vertex(CUSTOM0.xyz,int(UV.x),int(UV.y),local_proxy);
interpolated_proxy=local_proxy;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
actual_projection=PROJECTION_MATRIX*MODELVIEW_MATRIX*source_transform;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb);ALPHA=light.a;}
