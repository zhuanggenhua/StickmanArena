shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
#define DIFFUSE_ORB_CORE
uniform int layer;
uniform float phase;
uniform vec4 inlets[3];
uniform mat4 source_transform;
uniform vec3 center;
uniform vec3 radii;
uniform vec3 haloRight;
uniform vec3 haloDown;
uniform vec3 momentum;
uniform float energy;
varying vec3 interpolated_sphereNormal;
varying vec2 interpolated_glowPoint;

    
    
    
    
    
    
    
    
    vec4 source_vertex(vec3 objectPosition,int source_vertex_id,int source_instance_id,out vec3 sphereNormal,out vec2 glowPoint) {vec4 clip_result=vec4(0.0);
      if(layer==0){
        vec2 v=vec2(float((source_vertex_id<<1)&2),float(source_vertex_id&2));
        glowPoint=(v*2.-1.)*1.65;
        clip_result=source_transform*vec4(center+haloRight*glowPoint.x*radii.x+haloDown*glowPoint.y*radii.y,1.);
        sphereNormal=vec3(0,0,1);return clip_result;
      }
      sphereNormal=objectPosition;glowPoint=vec2(0.);
      vec2 planar=objectPosition.xy*vec2(1.,-1.);
      vec2 unit=normalize(planar+vec2(.000001,0.));
      float angle=atan(unit.y,unit.x);
      float wave=.0035*sin(angle*7.+phase)+.0024*cos(angle*13.-phase);
      for(int i=0;i<3;i++){
        vec4 inlet=inlets[i];float age=inlet.z;
        float angular=max(0.,1.-dot(unit,inlet.xy));
        float column=exp(-angular/(.017+.077*age));
        wave+=.058*column*sin(3.14159*age)*inlet.w*cos(age*5.3);
      }
      vec3 surface=objectPosition*(1.+wave*smoothstep(.60,.97,length(planar)));
      clip_result=source_transform*vec4(center+surface*vec3(radii.x,-radii.y,-radii.z),1.);
    return clip_result;}


    
    
    
    
    
    
    
    
    
    mat2 f_turn(float a){float c=cos(a),s=sin(a);return mat2(vec2(c,s),vec2(-s,c));}
    float f_hash3(vec3 p){
      p=fract(p*vec3(.1031,.11369,.13787)); p+=dot(p,p.yxz+19.19);
      return fract((p.x+p.y)*p.z);
    }
    float f_noise(vec3 p){
      vec3 c=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(f_hash3(c),f_hash3(c+vec3(1,0,0)),f.x),
                     mix(f_hash3(c+vec3(0,1,0)),f_hash3(c+vec3(1,1,0)),f.x),f.y),
                 mix(mix(f_hash3(c+vec3(0,0,1)),f_hash3(c+vec3(1,0,1)),f.x),
                     mix(f_hash3(c+vec3(0,1,1)),f_hash3(c+vec3(1,1,1)),f.x),f.y),f.z);
    }
    float f_knot(vec2 q,vec2 argument_center,vec2 axes,float tilt){
      vec2 v=f_turn(tilt)*(q-argument_center)/axes;
      return exp(-dot(v,v));
    }
    float f_feather(vec2 q,vec2 root,float theta,float reach,float width,float curve,float grain){
      vec2 axis=vec2(cos(theta),sin(theta));
      vec2 delta=q-root;
      float u=dot(delta,axis)/reach;
      float v=dot(delta,vec2(-axis.y,axis.x));
      float s=clamp(u,0.,1.);
      v-=curve*s*(1.-.45*s)+.012*sin(s*5.+grain)*s;
      float taper=width*(.29+.71*sin(3.14159*pow(s,.75)));
      float brush=exp(-v*v/(taper*taper));
      float fine=exp(-abs(v/taper-.22*sin(s*9.+grain))*3.);
      return brush*(.65+.35*fine)*smoothstep(-.12,.07,u)*(1.-smoothstep(.64,1.08,u));
    }
    vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);
      vec3 normal=normalize(interpolated_sphereNormal);
      vec2 p=layer==0 ? interpolated_glowPoint
                      : normal.xy*vec2(1.,-1.);
      float r=length(p),ang=atan(p.y,p.x+.00001);
      vec2 unit=p/max(r,.00001);
      float z=normal.z;
      float tick=sin(phase), beat=cos(phase);
      float warp=f_noise(vec3(p*4.6+vec2(.31*tick,-.43*beat),.42*z));
      float rimWobble=.0035*sin(ang*7.+phase)+.0024*cos(ang*13.-phase);
      float absorbed=0., compressed=0.;
      for(int i=0;i<3;i++){
        vec4 inlet=inlets[i];
        float age=inlet.z, strength=inlet.w;
        float angular=max(0.,1.-dot(unit,inlet.xy));
        float spread=.017+.077*age;
        float column=exp(-angular/spread);
        float pulse=sin(3.14159*age)*strength;
        rimWobble+=column*pulse*(.058*cos(age*5.3));
        float wave=r-(1.-.66*age);
        absorbed+=column*pulse*exp(-wave*wave/(.009+.011*age));
        compressed+=column*pulse*exp(-(wave+.098)*(wave+.098)/(.003+.006*age));
      }
      float radius=1.+rimWobble;
      if(layer==0){
        if(r<radius-.03||r>1.65)discard;
        float outside=max(0.,r-radius);
        float hazeNoise=f_noise(vec3(unit*7.4+vec2(.23*tick,.34*beat),.61*tick));
        float halo=exp(-outside/(.072+.065*hazeNoise));
        float shafts=smoothstep(.38,.84,f_noise(vec3(unit*50.,1.2*outside+.38*tick)))*
          exp(-outside/(.111+.090*hazeNoise));
        float sparkle=f_noise(vec3(unit*45.,.62*tick)),filmy=0.;
        for(int i=0;i<3;i++){
          float k=float(i),bend=ang*(3.+k)+phase*.87+k*2.3;
          float edge=radius+.023+.02*k+.026*sin(bend)+.011*sin(ang*9.-phase+k);
          float arc=smoothstep(-.47,.42,cos(ang*(2.+k)+k-phase)+.32*sin(9.*ang+k));
          filmy+=exp(-abs(r-edge)*224.)*arc*(.28+.18*sparkle);
        }
        float glow=clamp(.77*halo+.22*shafts+filmy,0.,1.)*(1.-smoothstep(1.40,1.65,r));
        vec3 haze=mix(vec3(.012,.55,.83),vec3(.66,1.,1.),clamp(.45*halo+filmy+.14*shafts,0.,1.));
        pixel_result=vec4(haze*glow*.72*energy,glow*.52*energy);return pixel_result;
      }
      // Soft clouds and short brushes share a depth-warped domain, while
      // each hot cluster has its own position, direction, width and reach.
      vec2 heading=momentum.xy;
      float flow=momentum.z;
      float slip=dot(p,heading);
      vec2 q=p+.046*(vec2(warp,f_noise(vec3(p*6.1-.27*tick,.9*beat)))-.5);
      // The inner filaments shear back along the launch vector.
      q+=heading*flow*(.09+.14*slip)*(1.-smoothstep(.55,1.,r));
      float drift=smoothstep(.29,.98,phase/6.2831853);
      vec2 focus=vec2(.04-.20*drift,.075+.068*sin(phase*.75));
      vec2 disk=q-focus;
      vec2 d=f_turn(-.12+.29*drift)*(disk/vec2(1.,1.04));
      #ifdef DIFFUSE_ORB_CORE
      vec2 driftOffset=vec2(.37*tick,.30*beat);
      float cloud=f_noise(vec3(d*3.3+driftOffset,.76*z+.37*beat));
      float grain=f_noise(vec3(d*9.2+vec2(cloud,-warp)*.57-driftOffset,.93*z+.52*tick));
      float broken=f_noise(vec3(d*5.4+.70*cloud,1.47*z-.46*beat));
      float kernel=f_knot(d+vec2(.12*(cloud-.5),.09*(warp-.5)),
        vec2(.03,-.01),vec2(.46,.39),-.24);
      float haze=f_knot(d,vec2(-.07,.08),vec2(.67,.53),.18);
      float density=kernel*(.51+.23*cloud+.19*smoothstep(.26,.74,grain))
        +.18*haze*smoothstep(.29,.72,broken);
      #else
      float density=0.;
      for(int g=0;g<4;g++){
        float f=float(g);
        vec2 center;
        float az,strength;
        if(g==0){center=vec2(.33-.42*drift,.023+.08*tick);az=.38+.68*drift;strength=.99-.17*drift;}
        else if(g==1){center=vec2(-.01-.13*drift,.34-.06*beat);az=1.71-.26*tick;strength=.89;}
        else if(g==2){center=vec2(-.36+.06*beat,-.13+.18*drift);az=3.40+.27*tick;strength=.62+.31*drift;}
        else{center=vec2(.05+.07*tick,-.31);az=-1.29+.33*beat;strength=.41+.14*drift;}
        float heat=f_knot(d,center,vec2(.125+.022*sin(f*3.+phase),.096+.014*f),-az);
        float mist=f_knot(d,center,vec2(.29,.165+.018*f),-az);
        density+=strength*(.71*heat+.30*mist);
        for(int j=0;j<8;j++){
          float k=float(j), a=f_hash3(vec3(f,k,1.)),b=f_hash3(vec3(f,k,2.));
          float theta=az+(k-3.5)*.236+(a-.5)*.31+.13*sin(phase+f+k);
          vec2 root=center+vec2(cos(theta),sin(theta))*(.024+.043*b);
          density+=strength*(.26+.39*b)*f_feather(d,root,theta,.15+.25*a+.04*tick,
            .018+.038*b,(a-.33)*.155+.028*sin(phase+k),k+phase);
        }
      }
      // Broken striations run along the outflow. Noise across the angular
      // coordinate splits them into uneven tufts, independent of the lobes.
      vec2 split=d+.15*(vec2(f_noise(vec3(d*9.4,.6*tick)),f_noise(vec3(d*8.3+.74,.48*beat)))-.5);
      float dist=length(split);
      float a=atan(split.y,split.x+.0001);
      float swirl=a+.36*dist+.17*sin(3.*a-4.*dist+phase)
        +.10*sin(6.*a+4.*dist+beat)+.06*(warp-.5);
      vec2 ray=vec2(cos(swirl),sin(swirl));
      float broad=f_noise(vec3(ray*10.+vec2(.9,-.5)*dist,.45*tick));
      float grain=f_noise(vec3(ray*28.+vec2(1.7,.3)*dist,3.7*dist+.5*beat));
      float broken=f_noise(vec3(ray*12.+dist*vec2(2.,-1.),dist*12.-.5*tick));
      float plume=smoothstep(.11,.29,dist)*(1.-smoothstep(.29+.22*broad,.51+.35*broad,dist));
      density+=plume*(.19*smoothstep(.35,.75,broad)+.58*smoothstep(.46,.77,grain)
        *smoothstep(.24,.69,broken));
      #endif
      float central=1.-smoothstep(.39,.85,r+.13*(warp-.48)+.04*sin(3.*ang+phase));
      float streaking=exp(-abs(dot(p,vec2(-heading.y,heading.x)))*10.)
        *smoothstep(-.84,-.24,slip)*(1.-smoothstep(.28,.72,slip));
      #ifdef DIFFUSE_ORB_CORE
      density+=.10*streaking*flow*(.65+.35*grain);
      #else
      density+=streaking*.32*flow*(.65+.35*grain);
      #endif
      vec3 body=mix(vec3(.565,.953,.978),vec3(.785,.889,.982),central);
      body+=vec3(.075,.036,.015)*(warp-.5);
      body-=vec3(.042,.034,.015)*central*smoothstep(.48,.75,grain)*(1.-smoothstep(.33,.60,broken));
      body=mix(body,vec3(1.),clamp(density,0.,.998));

      body=mix(body,vec3(.31,.84,.97),min(.46,.49*compressed));
      body=mix(body,vec3(.985,1.,1.),min(.91,absorbed));
      float film=f_noise(vec3(unit*14.+p*2.6,.70*z+tick*.46));
      body+=vec3(.052,.018,.009)*(film-.39)*smoothstep(.38,.82,r);
      // A projected wavy great circle naturally disappears behind the core on
      // its far half and briefly protrudes past the rim near a tangent.
      for(int i=0;i<7;i++){
        float k=float(i),sg=i<4?1.:-1.;
        float limit=1.012+.036*f_hash3(vec3(k,3.,2.))+.014*sin(ang*3.+phase+k);
        float depth=sqrt(max(0.,limit*limit-r*r))*sg;
        vec3 n=vec3(p,depth);
        vec3 pole=normalize(vec3(cos(1.58*k+.24*phase),sin(1.58*k+.24*phase),.16+.22*sin(1.17*k+phase)));
        float shift=(f_hash3(vec3(k,1.,6.))-.5)*.68;
        float flake=dot(n,pole)-shift+(.165+.08*sin(k))*sin(dot(n,vec3(6.9,-3.2,4.5))+k+phase)
          +.088*cos(dot(n,vec3(-5.,5.,3.6))+k*.41-phase);
        float wire=exp(-abs(flake)/((i%3==0?.014:.009)*(.66+.67*warp)))*(1.-smoothstep(limit-.003,limit+.008,r));
        float show=wire*(.34+.49*smoothstep(.21,.76,warp))*(sg<0.?.48:1.);
        body=mix(body,vec3(.965,1.,1.),show*(.35+.65*smoothstep(.35,.90,r)));

      }
      float sparkle=f_noise(vec3(unit*45.,.62*tick));
      float rim=exp(-abs(r-.987)*mix(60.,132.,sparkle));
      body=mix(body,vec3(.94,1.,1.),rim*(.67+.33*sparkle));
      pixel_result=vec4(body*(1.+.115*density)*energy,energy);
    return pixel_result;}
void vertex(){
vec3 local_sphereNormal;
vec2 local_glowPoint;
vec4 point=source_vertex(CUSTOM0.xyz,int(UV.x),int(UV.y),local_sphereNormal,local_glowPoint);
interpolated_sphereNormal=local_sphereNormal;
interpolated_glowPoint=local_glowPoint;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb);ALPHA=light.a;}
