"""Translate existing 040 shader expressions, keeping its ordinary LDR output."""
from pathlib import Path
import re
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'games/xubodang/classic/battle'
src=(ROOT/'assets/presentation/fx/sunlight/sunlight.glsl').read_text('utf8')
body=src[src.index('    float hash'):]
body=body.replace('void main()', 'void fragment()')
body=body.replace('vec2 uv=gl_FragCoord.xy/vec2(960,400),p=vec2(uv.x,1.-uv.y)*vec2(960,400);','vec2 p=UV*vec2(960,400);')
body=body.replace('vec3 base=texture(scene,uv).rgb*mix(vec3(1),vec3(.30,.235,.19),dim*layers.x);','')
body=body.replace('color=vec4(base+fx,1.);','ALBEDO=transported(clamp(fx,vec3(0),vec3(1)));ALPHA=1.0;')
# Ground terms are kept in a separate material on the real floor. Main light
# retains the original authored side-view surface instead of claiming volume.
ground=body
body=body.replace('gold(pool+focus*','gold(focus*')
body=body.replace('fx+=gold(.51*open*reach*gauss((q.y-66.)/18.)*(.35+flow));','')
body=body.replace('height*column*(.32+.76*wake)+ground*(.28+f)+ember*.65+skirt*.44','height*column*(.32+.76*wake)+ember*.65+skirt*.44')
# A domain switch selects original ground terms in the same source shader.
# Its numerical masks remain unchanged; this avoids a second drawn glow.
ground=ground.replace('gold(pool+focus*(.48*gauss(blade/38.)+1.56*gauss(blade/(2.+5.*power))))','gold(pool)')
ground=ground.replace('fx+=layers.x*gold(focus*focus*(gauss(tip.y/1.45)*gauss(tip.x/83.)+.44*gauss(length(tip)/23.)));','')
start=ground.index('        fx+=gold(open*(reach*')
end=ground.index('        fx+=gold(.51*open*reach',start)
ground=ground[:start]+ground[end:]
start=ground.index('        fx+=gold(flash*')
end=ground.index('        float ground=',start)
ground=ground[:start]+ground[end:]
ground=ground.replace('height*column*(.32+.76*wake)+ground*(.28+f)+ember*.65+skirt*.44','ground*(.28+f)')
ground=ground.replace('fx+=gold(surge*mix(blast*1.6+flame,guard*1.38+blast*.4,block));','fx+=gold(surge*flame*(1.-block));')
start=ground.index('        for(int i=0;i<3;i++){');ground=ground[:start]+ground[ground.index('\n      }',start):]
header='''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 lineEnds;
uniform vec4 events;
uniform vec4 layers=vec4(1,1,1,0);
'''
foreground='''varying mat4 clip_to_source;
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
'''
front_header=header.replace('blend_add;','blend_add,depth_test_disabled;')+foreground
(OUT/'sunlight.gdshader').write_text(front_header+body.replace('vec2 p=UV*vec2(960,400);','vec2 p=source_pixel(SCREEN_UV);'),'utf8')
(OUT/'sunlight_ground.gdshader').write_text(header+ground,'utf8')
particle=(ROOT/'tools/animation/vfx-web/outputs/remaining/vfx-sprite-particles.js').read_text('utf8')
particle=particle.split('const fragment = `',1)[1].split('`;',1)[0]
particle=particle[particle.index('  float hash'):].replace('void main()','void fragment()')
particle=particle.replace('vec2 p=uv;','vec2 p=UV*2.0-1.0;')
particle=particle.replace('color=vec4(rgb*alpha*variation.y,alpha);','ALBEDO=transported(rgb*alpha*variation.y);ALPHA=alpha;')
header='''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 tintOverride=vec4(1,.83,.22,.58);
uniform vec4 material;
uniform vec2 variation;
'''
(OUT/'sunlight_particle.gdshader').write_text(header+particle,'utf8')
canvas=particle.replace('ALBEDO=transported(rgb*alpha*variation.y);ALPHA=alpha;','COLOR=vec4(rgb*alpha*variation.y,alpha);')
(OUT/'sunlight_particle_canvas.gdshader').write_text('''shader_type canvas_item;
render_mode blend_premul_alpha;
uniform vec4 tintOverride=vec4(1,.83,.22,.58);
uniform vec4 material;
uniform vec2 variation;
'''+canvas,'utf8')
(OUT/'sunlight_batch.gdshader').write_text('''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add,depth_test_disabled;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D batch : filter_linear,repeat_disable;
PLACEHOLDER
void fragment(){
 vec2 uv=source_pixel(SCREEN_UV)/vec2(960,400);
 vec3 rgb=vec3(0);
 if(all(greaterThanEqual(uv,vec2(0)))&&all(lessThanEqual(uv,vec2(1))))rgb=texture(batch,uv).rgb;
 ALBEDO=transported(rgb);ALPHA=1.0;
}
'''.replace('PLACEHOLDER',foreground),'utf8')
print('SUNLIGHT_SHADER_OK original LDR side-view light + floor material + original sprite material')
