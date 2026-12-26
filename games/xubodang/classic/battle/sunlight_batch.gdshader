shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add,depth_test_disabled;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D batch : filter_linear,repeat_disable;
varying mat4 clip_to_source;
void vertex(){
 clip_to_source=inverse(PROJECTION_MATRIX*MODELVIEW_MATRIX);
 POSITION=vec4(UV*vec2(2.,-2.)+vec2(-1.,1.),0.,1.);
}
vec2 source_pixel(vec2 screen){
 vec2 ndc=screen*2.-1.;
 vec4 a=clip_to_source*vec4(ndc,-1.,1.),b=clip_to_source*vec4(ndc,1.,1.);
 vec3 near=a.xyz/a.w,far=b.xyz/b.w;
 return mix(near,far,(1.-near.z)/(far.z-near.z)).xy;
}

void fragment(){
 vec2 uv=source_pixel(SCREEN_UV)/vec2(960,400);
 vec3 rgb=vec3(0);
 if(all(greaterThanEqual(uv,vec2(0)))&&all(lessThanEqual(uv,vec2(1))))rgb=texture(batch,uv).rgb;
 ALBEDO=transported(rgb);ALPHA=1.0;
}
