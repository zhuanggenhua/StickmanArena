shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform float age;
void fragment(){
 float q=age/.86;
 float ramp=clamp((length((UV-.5)*128.)-4.)/60.,0.,1.);
 vec3 rgb=mix(vec3(1.,223./255.,134./255.),vec3(1.,190./255.,72./255.),ramp);
 float alpha=(1.-ramp)*sin(3.14159265359*clamp(q,0.,1.))*.24;
 ALBEDO=transported(rgb*alpha);ALPHA=alpha;
}
