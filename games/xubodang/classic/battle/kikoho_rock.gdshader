shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
varying vec3 shape;
uniform vec3 size;
uniform float spin;
uniform float pixel_size;
uniform vec3 tone;
uniform float alpha;
void vertex(){
 shape=VERTEX;float c=cos(spin),s=sin(spin);vec3 p=VERTEX*size;
 p.xz=mat2(vec2(c,s),vec2(-s,c))*p.xz;p.xy=mat2(vec2(c,s),vec2(-s,c))*p.xy;
 VERTEX=vec3(p.x,-p.y,p.z)*pixel_size;
}
      void fragment(){
        vec3 n=normalize(cross(dFdx(shape),dFdy(shape)));
        ALBEDO=transported(tone*(.63+.58*abs(dot(n,vec3(.48,-.75,-.44))))*alpha);ALPHA=alpha;
      }