shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"

uniform vec3 position;
uniform vec3 scale;
uniform float rotation;
uniform vec4 color;
uniform int material;
varying vec3 source_normal;
void vertex(){
 float c=cos(rotation),s=sin(rotation);
 mat3 R=mat3(vec3(c,s,0.0),vec3(-s,c,0.0),vec3(0.0,0.0,1.0));
 vec3 q=R*VERTEX;source_normal=normalize(q);VERTEX=position+q*scale;
}
void fragment(){
 float light=0.35+0.65*max(0.0,dot(source_normal,normalize(vec3(-0.6,-1.0,-0.7))));
 vec3 c=material==0?color.rgb:color.rgb*light;
 ALBEDO=transported(c*color.a);ALPHA=color.a;
}
