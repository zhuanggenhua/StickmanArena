shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 world_to_source;
uniform float impact_age;
uniform float impact_x;
varying vec3 point;
void vertex(){point=(world_to_source*MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}

    vec3 spiritGroundImpulse(vec2 offset,float age){
      float r=length(offset);
      float hit=smoothstep(0.,.18,age)*(1.-smoothstep(.72,1.86,age));
      float bounce=hit*(.17+.46*exp(-pow((r-109.-27.*age)/69.,2.)))*exp(-r*r/38000.);
      float push=1.-exp(-max(0.,age-.014)*6.8);
      float phase=smoothstep(.014,.085,age)*(1.-smoothstep(.27,.61,age));
      float angle=atan(offset.y,offset.x);
      float split=.88+.21*sin(3.*angle+age*6.)+.16*sin(5.*angle-age*7.);
      float radius=(242.+21.*cos(3.*angle-age*3.2)+11.*sin(angle*7.))*push;
      float ridge=exp(-pow((r-radius)/(14.+33.*push),2.));
      float wash=.64*exp(-r*r/35800.)+ridge*split*.87;
      float radial=pow(.5+.5*sin(angle*7.2+sin(angle*4.)*.85),4.);
      float splitRay=radial*exp(-pow((r-radius+41.)/(45.+15.*push),2.));
      vec3 scatter=vec3(.44,.56,.69)*phase*(.24*wash+.30*splitRay);
      return (bounce+phase*.77*wash)*vec3(.082,.26,.52)+scatter;
    }
    vec3 spiritImpactFlash(vec3 offset,float age,float facing){
      float flash=smoothstep(.08,.16,age)*(1.-smoothstep(.24,.39,age));
      return flash*vec3(.24,.40,.59)*(.31+.69*facing)*exp(-dot(offset,offset)/41000.);
    }
void fragment(){
 vec2 offset=vec2(impact_x-point.x,-point.z);
 vec3 light=spiritGroundImpulse(offset,impact_age)+spiritImpactFlash(vec3(offset.x,-72.0,offset.y),impact_age,0.72);
 ALBEDO=transported(light*0.70);ALPHA=1.0;
}
