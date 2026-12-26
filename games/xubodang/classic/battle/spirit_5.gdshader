shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_always,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"

uniform mat4 source_transform;
uniform float age;
uniform vec3 eye;
uniform bool castShadow;
uniform bool impactStudy;
uniform float groundFront;
varying vec3 interpolated_rgb;
varying float interpolated_fade;



    float v_hash(float n){return fract(sin(n*32.127+9.71)*17489.27);}
    float v_n1(float x,float id){float f=fract(x);return mix(v_hash(floor(x)+id),v_hash(floor(x)+id+1.),f*f*(3.-2.*f));}
  
    
    
    
    
    mat3 v_rot(vec3 axis,float a){float c=cos(a),s=sin(a),v=1.-c;vec3 k=axis;return mat3(vec3(
      c+k.x*k.x*v,k.y*k.x*v+k.z*s,k.z*k.x*v-k.y*s),vec3(
      k.x*k.y*v-k.z*s,c+k.y*k.y*v,k.z*k.y*v+k.x*s),vec3(
      k.x*k.z*v+k.y*s,k.y*k.z*v-k.x*s,c+k.z*k.z*v));}
    vec4 source_vertex(vec3 pos,vec3 normal,vec4 attr,int source_vertex_id,int source_instance_id,out vec3 rgb,out float fade){vec4 clip_result=vec4(0.0);float id=attr.w,life=.50+.66*v_hash(id+92.),u=(age-attr.y)/life;
      if(u<=0.||u>=1.){clip_result=vec4(3,3,3,1);fade=0.;rgb=vec3(0);return clip_result;}
      float az=attr.x,range=.84+v_hash(id+4.)*.91;
      float r=range+.84*u+.34*v_hash(id)*u;
      vec3 origin=vec3(r*cos(az)+.10,.028+(1.25+.83*v_hash(id+81.))*4.*u*(1.-u)*(.38+.62*v_hash(id+55.)),r*sin(az));
      mat3 spin=v_rot(normalize(vec3(.3+v_hash(id),.87,v_hash(id+347.)-.4)),id+u*(7.*v_hash(id+9.)-3.3));
      vec3 P=origin+spin*pos*attr.z,N=normalize(spin*normal);
      float facing=max(.0,dot(N,normalize(vec3(-.42,1.,.25))));float rim=max(.0,dot(N,normalize(vec3(-origin.x,.65,-origin.z))));
      float pale=smoothstep(.47,.74,v_hash(id+29.));
      vec3 rock=mix(vec3(.079,.099,.125),vec3(.42,.67,.73),pale);
      rgb=rock*(.58+.92*facing)+vec3(.18,.57,.78)*rim*(.32+.61*facing)*(.51+.59*pale);
      if(impactStudy){
        float burst=exp(-pow((age-.28)/.21,2.));
        float edge=pow(rim,1.44)*(.28+.72*pale);
        rgb+=vec3(.40,.61,.78)*edge*(.32+1.12*burst);
      }
      fade=smoothstep(0.,.09,u)*(1.-smoothstep(.76,1.,u));
      if(castShadow){
        fade*=.28*exp(-origin.y*1.1);
        P.xz+=vec2(.25,.08)*P.y;P.y=.013;rgb=vec3(.015,.065,.092);
        fade*=1.-smoothstep(groundFront-.09,groundFront,P.z);
      }
      clip_result=source_transform*vec4(P,1.);return clip_result;}

vec4 source_fragment(vec2 sample_uv,vec4 sample_coord){vec4 pixel_result=vec4(0.0);if(interpolated_fade<.035)discard;pixel_result=vec4(interpolated_rgb*interpolated_fade,interpolated_fade);return pixel_result;}
void vertex(){
vec3 local_rgb;
float local_fade;
vec4 point=source_vertex(CUSTOM0.xyz,CUSTOM1.xyz,CUSTOM2.xyzw,int(UV.x),int(UV.y),local_rgb,local_fade);
interpolated_rgb=local_rgb;
interpolated_fade=local_fade;
POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;
}
void fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported(light.rgb);ALPHA=light.a;}
