shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
#define STUDIO
#define ARENA_WAKE
#define ANIME_BURST
uniform mat4 source_transform;
uniform float age;
uniform int layer;
uniform float groundY;
uniform vec3 eye;
varying vec3 interpolated_world;
varying vec3 interpolated_surface;




    
    
    
    
    
    
    
    
    

    float v_ease(float a,float b){return smoothstep(a,b,age);}
    vec3 v_corePoint(vec3 n){
      float open=v_ease(.035,.46),land=v_ease(.85,1.31);
      float ripple=sin(4.*atan(n.z,n.x)+age*5.+n.y*9.)*.009*open;
      float s=1.+.077*open-.33*land+ripple;
      vec3 q=n;
      // The north pole actually folds into the core. A side or elevated
      // camera therefore sees the far lip and can see only part of the pit.
      q.y-=open*.75*pow(max(0.,n.y),6.0);
      float tilt=.49*open;
      q.yz=mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)))*q.yz;
      #ifdef STUDIO
      float rupture=v_ease(.013,.114);
      q.y*=1.-.52*rupture;
      q.xz*=1.+rupture*(.22+.19*sin(5.*atan(n.z,n.x)+n.y*5.));
      q.y-=.16*rupture;
      #endif
      q.xz*=1.+.047*exp(-pow((age-.15)/.11,2.));
      q.y*=1.-.16*exp(-pow((age-.15)/.11,2.))-.51*land;
      return vec3(0.,1.-.08*open-.62*land,0.)+s*q;
    }
    vec3 v_shellPoint(vec3 n){
      float open=v_ease(.06,.52),land=v_ease(.82,1.29);
      float a=atan(n.z,n.x);
      #ifdef STUDIO
      float h=.5+.5*n.y;
      float spread=v_ease(.24,.72);
      // The equator follows the floor. Surface flow does not displace the dome.
      float rim=sqrt(max(0.,1.-h*h));
      #ifdef ANIME_BURST
      float growth=1.-exp(-max(0.,age-.0465)*8.8);
      float reach=.82+1.20*growth+.17*spread+.18*land;
      float radius=rim*reach;
      float lift=mix(.37,1.03,growth)*reach*(1.-.69*land);
      float height=groundY+.008+h*lift;
      #else
      float delay=.025+.043*(.5+.5*sin(a*3.+.8));
      float growth=1.-exp(-max(0.,age-delay)*8.8);
      float edge=.043*sin(3.*a-5.*h+age*1.7)+.038*cos(5.*a+7.*h-age*2.1);
      float lobe=.052*pow(.5+.5*sin(2.*a-age*.65),3.);
      float reach=.82+1.28*growth+.18*spread+.18*land;
      float radius=rim*reach*(1.+edge+lobe);
      float lift=mix(.37,1.03,growth)*reach*(1.-.69*land);
      float height=groundY+.008+h*lift*(1.+rim*edge*.83);
      #endif
      return vec3(cos(a)*radius,height,sin(a)*radius);
      #else
      float deform=.010*sin(3.*a+5.*n.y+age*4.)+.007*cos(7.*a-n.y*8.-age*5.);
      float r=1.005+.675*open+.13*land+deform*open;
      vec3 p=n*r;
      p.y*=1.-.10*open-.45*land;
      p.y+=1.-.17*open-.57*land;
      // The underside becomes a real cap 
      return p;
      #endif
    }
    vec4 source_vertex(vec3 position,int source_vertex_id,int source_instance_id,out vec3 world,out vec3 surface){vec4 clip_result=vec4(0.0);
      surface=normalize(position);
      if(layer==4){
        float t=v_ease(.89,1.31);
        float r=(.84+.70*t)*(1.-.18*v_ease(1.38,1.62));
        vec2 ground=surface.xz*r;
        float phase=atan(ground.y,ground.x)*2.-length(ground)*6.+age*4.;
        float crest=.045*sin(phase)*surface.y;
        world=vec3(ground.x,.035+(1.-surface.z)*.104+surface.y*(.26-.15*t)+crest,ground.y);
      }else world=layer==1?v_corePoint(surface):v_shellPoint(surface);
      clip_result=source_transform*vec4(world,1.);
    return clip_result;}




    
    
    
    
    
    
    
    
    const float source_PI=3.14159265,source_TAU=6.2831853;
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
    float f_abscomb(float turns){return abs(fract(turns+.5)-.5);}
    vec2 f_az(float a){return vec2(cos(a),sin(a));}
    void f_put(vec3 rgb,float a,out vec4 pixel_result){pixel_result=vec4(rgb*a,a);}
    vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
      vec3 n=normalize(interpolated_surface),v=normalize(eye-interpolated_world);
      float a=atan(n.z,n.x),lat=asin(clamp(n.y,-1.,1.));
      float turn=age*3.1,open=smoothstep(.055,.44,age);
      float breakup=smoothstep(.75,1.27,age);
      #ifdef STUDIO
      if(interpolated_world.y<-.008&&layer!=0&&layer!=3)discard;
      #else
      if(interpolated_world.y<-.008)discard;
      #endif
      if(layer==4){
        if(n.y<0.)discard;
        float radius=length(n.xz),spin=a-age*3.9;
        vec3 coord=vec3(f_az(spin+radius*4.6)*radius*6.8,radius*4.9+age*.54);
        float coarse=f_noise3(coord),grain=f_noise3(coord*3.9);
        float vapor=.59*coarse+.41*grain;
        float twist=spin*2./source_TAU-radius*2.05+.17*coarse+.047*grain+.034*sin(3.*spin+radius*7.);
        float arc=f_abscomb(twist),fine=f_abscomb(twist*3.+.24*grain-.12*cos(spin*4.));
        float shoulder=exp(-arc*(5.+4.*grain));
        float white=exp(-arc*20.)*(.34+.66*smoothstep(.25,.74,vapor));
        float lace=exp(-fine*13.)*shoulder*grain;
        float lip=1.-smoothstep(.67+.15*coarse,.91+.09*grain,radius);
        float birth=smoothstep(.91,1.16,age),decline=smoothstep(1.28,1.63,age);
        float remain=smoothstep(decline-.13,decline+.13,.21+.62*vapor+.18*shoulder);
        float alpha=(.23+.54*vapor+.42*shoulder)*lip*birth*remain;
        if(alpha<.018)discard;
        vec3 s=mix(vec3(.013,.046,.060),vec3(.12,.35,.42),smoothstep(.28,.80,vapor));
        float spray=pow(max(0.,1.-2.*f_abscomb(twist*5.1+.73*grain)),3.)*grain*shoulder;
        s+=vec3(.14,.40,.49)*shoulder+vec3(.90,1.37,1.49)*white+vec3(.43,.76,.84)*lace+vec3(.24,.49,.52)*spray;
        f_put(s,alpha,pixel_result);return pixel_result;
      }
      float rotating=a-turn-.78*lat;
      vec3 dir=vec3(f_az(rotating),n.y);
      float grain=f_noise3(vec3(dir.xy*7.,n.y*16.+.22*age));
      float broad=f_noise3(vec3(dir.xy*2.7,3.3*n.y-.41*age));
      float widthNoise=.14*sin(3.*rotating+lat*6.)+.09*sin(5.*rotating-lat*11.);
      float bank=lat*1.74+a/source_TAU-.44*age+widthNoise+.135*(broad-.5);
      float curl=f_abscomb(bank);
      #ifdef STUDIO
      #ifdef ANIME_BURST
      // 82d24da: rim and skirt from the approved impact, before the broad ignition.
      if(layer==0||layer==3){
        float h=.5+.5*n.y,side=cos(a-.68+age*.64);
        float ripple=.055*sin(3.*a+age*1.8)+.042*(broad-.5);
        float skew=.038*sin(3.*a+.5)+.022*cos(5.*a-.4);
        float sweep=smoothstep(.020+.077*h+skew,.13+.11*h+skew,age);
        float collapse=smoothstep(.63,1.44,age);
        float peak=exp(-pow((age-.29)/.15,2.));
        float torn=smoothstep(.10,.50,grain+.26*cos(a*3.1-h*14.+age));
        float split=cos(3.*a-2.*h-age*.68)+.47*cos(7.*a+h*6.2+age);
        float splitGate=smoothstep(-.81,-.12,split+.32*(grain-.5));
        float web=1.-smoothstep(.24,.77,collapse*1.22+.24*torn);
        web*=mix(.46,1.,splitGate);
        float shoulder=.81+.096*sin(a+age*1.1)+ripple;
        float crest=exp(-pow((h-shoulder)/(.032+.02*grain),2.));
        float darkBody=smoothstep(.03,.26,h)*(1.-smoothstep(shoulder-.05,shoulder+.04,h));
        float broadEdge=exp(-pow((h-shoulder+.061)/(.073+.029*grain),2.));
        float turbulent=.28+.72*smoothstep(.22,.7,grain*.69+.31*broad);
        float bandA=.14+.102*sin(a+.63-age*.55)+ripple;
        float bandB=.41+.19*sin(a+1.2-age*.71)+ripple*.7;
        float tracking=.26+.74*smoothstep(-.74,.75,cos(a*1.0+age*.85+.35));
        float nearA=exp(-pow((h-bandA)/(.087+.039*grain),2.));
        float nearB=exp(-pow((h-bandB)/(.069+.029*grain),2.))*tracking;
        float filament=exp(-f_abscomb(h*11.5+.37*sin(a+age*.92)+.22*grain)*17.);
        float outline=exp(-pow((h-bandA-.065)/.035,2.));
        vec3 soot=mix(vec3(.019,.032,.054),vec3(.076,.103,.152),.27+.50*broad);
        vec3 ash=mix(vec3(.048,.071,.111),vec3(.19,.235,.32),filament*.71+broad*.26);
        vec3 edge=mix(vec3(.15,.34,.71),vec3(.39,.66,1.18),grain);
        float cut=smoothstep(-.86,-.16,side+.20*(grain-.5));
        // The high rear arc stays behind the glow. The near skirt crosses
        // the bottom of the core and leaves the cap open toward the camera.
        float orientation=dot(f_az(a),normalize(eye.xz+vec2(.0001,0.)));
        float rear=1.-smoothstep(-.20,.13,orientation);
        if(layer==0){
          float alpha=sweep*web*max(.89*darkBody,.90*crest)*rear;
          if(alpha<.012)discard;
          vec3 tint=soot+ash*filament*.61+edge*(crest*.88+broadEdge*.33)*(.71+1.68*peak)*turbulent;
          f_put(tint,alpha,pixel_result);
        }else{
          float nearMask=max(nearA*.98,nearB*cut*.96);
          float upperLip=crest*(.10+.38*cut)*smoothstep(.47,.70,broad+.19*side)*(1.-collapse);
          float shear=smoothstep(-.65,.48,cos(2.*a+h*3.+age*1.4)+.44*broad);
          float alpha=sweep*web*max(nearMask*(.30+.70*shear),upperLip)*(1.-rear);
          if(alpha<.017)discard;
          vec3 near=ash*(.85+.60*grain)+edge*(.65*outline+.88*upperLip)*(1.+peak*.7);
          f_put(near,alpha*.91,pixel_result);
        }
        return pixel_result;
      }
      #else
      if(layer==0||layer==3){
        float h=.5+.5*n.y,side=cos(a-.68+age*.64);
        float ripple=.055*sin(3.*a+age*1.8)+.042*(broad-.5);
        float skew=.038*sin(3.*a+.5)+.022*cos(5.*a-.4);
        float sweep=smoothstep(.020+.077*h+skew,.13+.11*h+skew,age);
        float collapse=smoothstep(.63,1.44,age);
        float peak=exp(-pow((age-.25)/.21,2.));
        float strike=smoothstep(.079,.157,age)*(1.-smoothstep(.28,.54,age));
        float torn=smoothstep(.10,.50,grain+.26*cos(a*3.1-h*14.+age));
        float split=cos(3.*a-2.*h-age*.68)+.47*cos(7.*a+h*6.2+age);
        float splitGate=smoothstep(-.81,-.12,split+.32*(grain-.5));
        float web=1.-smoothstep(.24,.77,collapse*1.22+.24*torn);
        web*=mix(.46,1.,splitGate);
        float shoulder=.81+.096*sin(a+age*1.1)+ripple;
        float crest=exp(-pow((h-shoulder)/(.032+.02*grain),2.));
        float darkBody=smoothstep(.03,.26,h)*(1.-smoothstep(shoulder-.05,shoulder+.04,h));
        float broadEdge=exp(-pow((h-shoulder+.061)/(.073+.029*grain),2.));
        float turbulent=.28+.72*smoothstep(.22,.7,grain*.69+.31*broad);
        float bandA=.14+.102*sin(a+.63-age*.55)+ripple;
        float elbow=smoothstep(.092,.34,age);
        float bandB=.51+.113*elbow+.19*sin(a+1.2-age*.71)+ripple*.44;
        float tracking=.39+.61*smoothstep(-.82,.69,cos(a+age*.85+.35));
        float nearA=exp(-pow((h-bandA)/(.091+.037*grain),2.));
        float nearB=1.-smoothstep(.055+.017*grain,.130+.042*strike,abs(h-bandB));
        nearB*=tracking;
        float lip=exp(-pow((h-bandB-.083)/(.023+.014*grain),2.))*tracking;
        float filament=exp(-f_abscomb(h*11.5+.37*sin(a+age*.92)+.22*grain)*17.);
        float outline=exp(-pow((h-bandA-.065)/.035,2.));
        vec3 soot=mix(vec3(.019,.032,.054),vec3(.076,.103,.152),.27+.50*broad);
        vec3 ash=mix(vec3(.048,.071,.111),vec3(.19,.235,.32),filament*.71+broad*.26);
        vec3 edge=mix(vec3(.15,.34,.71),vec3(.39,.66,1.18),grain);
        float cut=smoothstep(-.86,-.16,side+.20*(grain-.5));
        // The high rear arc stays behind the glow. The near skirt crosses
        // the bottom of the core and leaves the cap open toward the camera.
        float orientation=dot(f_az(a),normalize(eye.xz+vec2(.0001,0.)));
        float rear=1.-smoothstep(-.20,.13,orientation);
        if(layer==0){
          float alpha=sweep*web*max(.89*darkBody,.90*crest)*rear;
          if(alpha<.012)discard;
          vec3 tint=soot+ash*filament*.61+edge*(crest*.94+broadEdge*.44)*(.97+2.78*peak)*turbulent;
          tint+=vec3(.23,.38,.58)*strike*exp(-pow((h-.52-ripple)/.17,2.));
          f_put(tint,alpha,pixel_result);
        }else{
          float nearMask=max(nearA*.98,nearB*cut*.96);
          float upperLip=crest*(.10+.38*cut)*smoothstep(.47,.70,broad+.19*side)*(1.-collapse);
          float shear=smoothstep(-.65,.48,cos(2.*a+h*3.+age*1.4)+.44*broad);
          float nearProfile=max(nearMask*(.32+.68*shear),upperLip);
          nearProfile=max(nearProfile,(.83*nearB+.12*lip)*strike);
          float alpha=sweep*web*nearProfile*(1.-rear);
          float slab=1.-smoothstep(.049+.015*grain,.096+.014*broad,abs(h-bandB));
          float hitMask=strike*slab*smoothstep(-.10,.36,orientation);
          alpha=max(alpha*.88,hitMask*.986);
          if(alpha<.017)discard;
          vec3 near=ash*(.85+.60*grain)+edge*(.68*outline+.88*upperLip)*(1.+peak*.85);
          vec3 pressure=vec3(.52,.58,.63)*(.69+.31*grain)+vec3(.26,.40,.59)*lip;
          near=mix(near,pressure,clamp(max(hitMask,strike*nearB)+.34*lip*strike,0.,1.));
          f_put(near,alpha,pixel_result);
        }
        return pixel_result;
      }
      #endif
      #else
      if(layer==0||layer==3){
        if(age>=1.30)discard;
        // A pressure wave grows upward from the contact patch, along the
        // sphere. Most of the camera-facing shell is open at the peak.
        float sweep=smoothstep(.047+.085*(n.y+1.),.128+.085*(n.y+1.),age);
        if(sweep<.014)discard;
        float bandLat=n.y+.10*sin(a*2.+age*2.2)+.085*cos(a-age*1.7);
        float lowBand=abs(bandLat+.31+.047*sin(a*3.-age*3.));
        float rim=abs(dot(n,v));
        float hair=f_abscomb(n.y*7.2+.52*sin(a+age*1.7)+.16*sin(5.*a-age*2.4)+.31*broad);
        float streak=exp(-hair*16.)*(.17+.83*smoothstep(.33,.69,grain));
        vec3 normal=normalize(n+.071*(grain-.5)*vec3(sin(a*11.),cos(lat*20.),cos(a*9.)));
        vec3 refl=reflect(-v,normal);
        float panel=pow(max(0.,dot(refl,normalize(vec3(-.58,.66,.48)))),9.);
        float reflectedLine=exp(-abs(refl.y-.47-.15*sin(3.*a-age*2.)-.19*(broad-.5))*18.)
                            *smoothstep(-.58,.49,refl.x+.45*broad);
        float shine=pow(1.-rim,11.)*(.28+.72*smoothstep(.24,.70,grain));
        float surge=exp(-pow((age-.29)/.117,2.));
        float micro=f_noise3(vec3(f_az(a)*37.,n.y*63.-age*1.92));
        float speck=smoothstep(.71,.88,micro)*smoothstep(.50,.72,grain);
        float fault=f_abscomb(2.25*lat+a/source_TAU+.16*sin(a*2.+lat*6.-age*4.)-.52*age);
        float jag=.09*grain+.065*broad;
        // The shell separates along the visible flow. The lowest intact
        // strip lasts longer and then curls down to the ground.
        float fracture=1.-smoothstep(.77,1.245,age);
        float survival=max(fracture+.14*(.52-rim),1.-smoothstep(.038,.15,lowBand));
        float fragments=1.-smoothstep(survival*.80-.012,survival*.80+.047,fault+jag);
        if(breakup>.001)sweep*=fragments;
        if(age>1.035&&smoothstep(1.035,1.30,age)>.46*broad+.36*(1.-rim)+.25*(1.-smoothstep(.0,.13,lowBand)))discard;
        vec3 navy=mix(vec3(.025,.052,.069),vec3(.068,.116,.145),broad);
        if(layer==0){
          float innerRim=pow(1.-rim,3.7);
          vec3 shell=navy+vec3(.041,.083,.12)*streak+vec3(.08,.21,.29)*innerRim;
          shell+=vec3(.18,.34,.40)*panel+vec3(.19,.41,.53)*reflectedLine;
          shell+=vec3(.85,1.55,1.80)*shine+vec3(1.21,1.66,1.82)*speck*(.25+.75*innerRim);
          shell+=vec3(1.13,1.55,1.70)*surge*innerRim;
          float abrasion=pow(grain,5.)*streak;
          shell+=vec3(.18,.38,.48)*abrasion;
          float curlBank=f_abscomb(.82*lat+.44*sin(a+.4)+.20*broad-.14*age);
          float curlWake=1.-smoothstep(.16,.35,curlBank);
          float gap=.27+.73*max(curlWake,streak*.7);
          f_put(shell,sweep*(.61+.28*rim)*gap,pixel_result);return pixel_result;
        }
        float opening=.26+.16*(broad-.5)+.073*sin(rotating*2.+lat*5.);
        float rimCoverage=1.-smoothstep(opening-.075,opening+.046,rim);
        float lipBreak=smoothstep(-.45,.48,cos(3.*a+lat*4.5-age*1.25)+.29*(broad-.5));
        rimCoverage*=.46+.54*lipBreak;
        float bandWidth=.095+.033*cos(a-age*2.);
        float belt=1.-smoothstep(bandWidth-.023,bandWidth+.012,lowBand);
        float bridge=1.-smoothstep(.030,.052,abs(bandLat+.46));
        // A broken diagonal lip crosses only the lower left of the core.
        float brushHeight=-.11-.27*n.x+.065*sin(a*3.+age*2.3);
        float overlapDist=abs(n.y-brushHeight);
        float overlap=(1.-smoothstep(.037,.092,overlapDist))*(1.-smoothstep(-.27,.19,n.x+.06*sin(age*4.)));
        float mask=max(rimCoverage,max(overlap,max(belt*.98,bridge*.64)));
        if(mask<.024)discard;
        float edge=exp(-abs(lowBand-bandWidth*.68)*46.);
        float shard=rimCoverage*pow(1.-rim,4.2);
        vec3 shell=navy*(.78+.60*streak)+vec3(.21,.23,.29)*edge*belt;
        shell+=vec3(.12,.38,.50)*shard+vec3(.020,.055,.070)*bridge;
        shell+=vec3(.35,.48,.52)*panel+vec3(.22,.47,.56)*reflectedLine;
        shell+=vec3(.31,.49,.52)*overlap*exp(-abs(n.y-brushHeight-.034)*22.);
        shell+=vec3(.73,1.40,1.55)*shine+vec3(1.10,1.62,1.70)*speck*(.31+.65*rimCoverage);
        shell+=vec3(.64,.85,1.)*surge*(.34*overlap+.15*belt+1.08*shard);
        shell+=vec3(.08,.35,.45)*pow(1.-smoothstep(.0,.14,abs(fault-.28*fracture)),3.)*breakup;
        f_put(shell,mask*sweep*(.72+.23*belt),pixel_result);return pixel_result;
      }

      #endif

      // The compressed incoming ball hands its light to the gas inside it.
      #ifdef STUDIO
      float handoff=smoothstep(.008,.033,age)*(1.-smoothstep(.038,.124,age));
      #else
      float handoff=smoothstep(.027,.14,age)*(1.-smoothstep(.095,.38,age));
      #endif
      if(handoff<.005)discard;
      float fres=pow(1.-abs(dot(v,n)),2.1);
      float inlet=f_noise3(n*3.3+vec3(.2,age*2.,.4));
      float flare=smoothstep(.35,.91,1.-length(n-vec3(.14,.25,.89))*.79);
      vec3 initial=mix(vec3(.43,.86,.97),vec3(.66,.95,1.04),.59*inlet+.38*fres);
      initial+=vec3(.36,.40,.39)*flare*(.58+.42*inlet);
      #ifdef STUDIO
      float crackLife=smoothstep(.018,.100,age);
      float crackField=abs(sin(3.*a+lat*6.1+(inlet-.5)*3.4));
      float aperture=.015+crackLife*(.35+.22*inlet);
      float rim=exp(-abs(crackField-aperture)*13.)*crackLife;
      float solid=smoothstep(aperture-.027,aperture+.083,crackField);
      f_put(initial+vec3(1.49,1.67,1.89)*rim,handoff*mix(.19,1.,solid),pixel_result);
      #else
      f_put(initial,handoff,pixel_result);
      #endif
    return pixel_result;}
void vertex(){
vec3 local_world;
vec3 local_surface;
vec4 point=source_vertex(CUSTOM0.xyz,int(UV.x),int(UV.y),local_world,local_surface);
interpolated_world=local_world;
interpolated_surface=local_surface;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb);ALPHA=light.a;}
