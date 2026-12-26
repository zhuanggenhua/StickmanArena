shader_type spatial;
render_mode unshaded,fog_disabled,cull_back,depth_draw_always,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 source_transform;
uniform vec3 center;
uniform float age;
uniform float turn;
uniform vec3 eye;
uniform float clock;
varying vec3 interpolated_world;
varying vec3 interpolated_N;
varying vec3 interpolated_local;
varying float interpolated_inside;
varying float interpolated_life;
varying float interpolated_alpha;

      
      
      
    float v_hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float v_noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(v_hash(i),v_hash(i+vec3(1,0,0)),f.x),mix(v_hash(i+vec3(0,1,0)),v_hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(v_hash(i+vec3(0,0,1)),v_hash(i+vec3(1,0,1)),f.x),mix(v_hash(i+vec3(0,1,1)),v_hash(i+1.),f.x),f.y),f.z);}
    float v_fbm(vec3 p){return v_noise3(p)*.53+v_noise3(p*2.03)*.27+v_noise3(p*4.13)*.13+v_noise3(p*8.3)*.07;}
    vec3 v_turnY(vec3 p,float a){return vec3(p.x*cos(a)+p.z*sin(a),p.y,p.z*cos(a)-p.x*sin(a));}
    vec3 v_spin(vec3 p,vec3 axis,float a){return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));}
  
      vec4 source_vertex(vec3 point,vec3 normal,vec3 pivot,float seed,float interior,float bound,int source_vertex_id,int source_instance_id,out vec3 world,out vec3 N,out vec3 local,out float inside,out float life,out float alpha){vec4 clip_result=vec4(0.0);
        vec3 surface=v_turnY(pivot,0.41);float born=.018+length(surface-vec3(-11.972261648756607,152.5226646258101,32.34128845783172))/1450.;
        life=max(0.,age-born);vec3 axis=normalize(vec3(.25+seed,.8-seed,.45));float angle=life*(.75+seed*2.1);
        vec3 p=v_spin(point-pivot,axis,angle);
        vec3 parent=v_turnY(pivot,turn),piece=v_turnY(p,turn);
        vec3 base=center+parent;
        if(age>=0.)base=vec3(520,165.4773353741899,90)+parent+vec3(0,24.*(1.-exp(-min(age,born)/.06)),0);
        vec3 direction=normalize(surface-vec3(-11.972261648756607,152.5226646258101,32.34128845783172)+vec3(sin(seed*55.)*42.,-60.,cos(seed*83.)*42.));
        vec2 lateral=normalize(direction.xz+vec2(sin(seed*53.),cos(seed*71.))*.08);
        vec3 velocity=vec3(lateral.x*(330.+seed*680.),-50.-(1.-seed)*300.+180.*smoothstep(.5,.9,seed),lateral.y*(110.+seed*200.));
        vec3 travel=velocity*life;travel.y+=290.*life*life;
        float bottom=318.-bound*.72,first=(-velocity.y+sqrt(velocity.y*velocity.y+1160.*max(0.,bottom-base.y)))/580.;
        if(life>first){float after=life-first;travel.xz=velocity.xz*(first+(1.-exp(-after*4.))*.25);
          travel.y=bottom-base.y-abs(velocity.y+580.*first)*.24*after+290.*after*after;
          travel.y=min(travel.y,bottom-base.y);}
        world=base+piece+travel;N=v_turnY(v_spin(normal,axis,angle),turn);local=point;
        inside=interior;alpha=1.-smoothstep(1.15+seed*.45,2.40+seed*.75,age);
        clip_result=source_transform*vec4(world,1.);
      return clip_result;}

      
    float f_hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
    float f_noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(mix(f_hash(i),f_hash(i+vec3(1,0,0)),f.x),mix(f_hash(i+vec3(0,1,0)),f_hash(i+vec3(1,1,0)),f.x),f.y),
      mix(mix(f_hash(i+vec3(0,0,1)),f_hash(i+vec3(1,0,1)),f.x),mix(f_hash(i+vec3(0,1,1)),f_hash(i+1.),f.x),f.y),f.z);}
    float f_fbm(vec3 p){return f_noise3(p)*.53+f_noise3(p*2.03)*.27+f_noise3(p*4.13)*.13+f_noise3(p*8.3)*.07;}
    vec3 f_turnY(vec3 p,float a){return vec3(p.x*cos(a)+p.z*sin(a),p.y,p.z*cos(a)-p.x*sin(a));}
    vec3 f_spin(vec3 p,vec3 axis,float a){return p*cos(a)+cross(axis,p)*sin(a)+axis*dot(axis,p)*(1.-cos(a));}
  
      vec4 source_fragment(){vec4 pixel_result=vec4(0.0);if(interpolated_alpha<.004)discard;
        float fine=f_fbm(interpolated_local*.13),crust=f_fbm(interpolated_local*.024),molten=smoothstep(.52,.73,crust+fine*.10);
        vec3 n=normalize(interpolated_N),dx=dFdx(interpolated_world),dy=dFdy(interpolated_world);
        vec3 gradient=cross(dy,n)*dFdx(fine)+cross(n,dx)*dFdy(fine);
        n=normalize(n-gradient*(2.0/(abs(dot(dx,cross(dy,n)))+.001)));
        float light=.30+.70*max(0.,dot(n,normalize(vec3(-.45,-.65,-.7))));
        float heat=age<0.?1.:exp(-interpolated_life*.9)*(1.-smoothstep(1.4,2.8,age));
        vec3 stone=mix(vec3(.14,.105,.078),vec3(.40,.25,.17),crust)*(.65+.55*fine)*light;
        float fresh=interpolated_inside*smoothstep(0.,.055,interpolated_life),rim=pow(1.-abs(dot(n,normalize(eye-interpolated_world))),3.);
        vec3 hot=mix(vec3(.7,.12,.015),vec3(1.75,.48,.045),fine);
        vec3 color=stone+hot*heat*(molten*.55+fresh*(.23+.60*fine)+rim*.15);
        float dissolve=smoothstep(0.,.10,interpolated_alpha-f_fbm(interpolated_local*.07)*.40);
        pixel_result=vec4(color*dissolve,dissolve);
      return pixel_result;}
void vertex(){
vec3 local_world;
vec3 local_N;
vec3 local_local;
float local_inside;
float local_life;
float local_alpha;
vec4 point=source_vertex(CUSTOM0.xyz,CUSTOM1.xyz,CUSTOM2.xyz,CUSTOM3.x,CUSTOM3.y,CUSTOM3.z,int(UV.x),int(UV.y),local_world,local_N,local_local,local_inside,local_life,local_alpha);
interpolated_world=local_world;
interpolated_N=local_N;
interpolated_local=local_local;
interpolated_inside=local_inside;
interpolated_life=local_life;
interpolated_alpha=local_alpha;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment();ALBEDO=transported(light.rgb);ALPHA=light.a;}
