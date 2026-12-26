shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D actor_tex : source_color,filter_linear,repeat_disable;
uniform vec2 edge_uv;
uniform float gain;
void fragment(){
 float edge=0.;
 for(int i=0;i<8;i++){
  float a=float(i)*.7854;
  edge=max(edge,texture(actor_tex,UV+vec2(cos(a),sin(a))*edge_uv).a);
 }
 vec4 body=texture(actor_tex,UV);
 vec4 ink=mix(vec4(.84,1.,1.,1.)*edge*gain,vec4(body.rgb,1.),body.a);
 ALBEDO=transported(ink.rgb);ALPHA=ink.a;
}
