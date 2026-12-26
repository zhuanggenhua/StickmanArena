"""Keep the uploaded pressure/dust/ground/debris GLSL on Godot's real camera."""
import json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
DEST=ROOT/'games/xubodang/classic/battle'
shaders=json.loads((ROOT/'assets/presentation/fx/kikoho/shaders.json').read_text('utf8'))
body=shaders[0]['fragment'];body=body[body.index('      float h(vec3'):]
start=body.index('      void main(){');end=body.index('        if(finish<=start)discard;',start)
body=body[:start]+'''      vec4 shade(vec2 uv,mat4 inverseVP,vec3 worldEye){
        vec4 farP=inverseVP*vec4(uv*2.0-1.0,CLIP_SPACE_FAR,1.0);
        vec3 eye=to_source(worldEye),ray=normalize(to_source(farP.xyz/farP.w)-eye);
        vec2 bounds=hitbox(eye,ray);
        float start=max(0.0,bounds.x),finish=bounds.y;
        float depth=texture(scene_depth,uv).r;
        if(depth>0.000001){
          float ndc=depth;if(CLIP_SPACE_FAR<0.0)ndc=depth*2.0-1.0;
          vec4 world=inverseVP*vec4(uv*2.0-1.0,ndc,1.0);
          finish=min(finish,dot(to_source(world.xyz/world.w)-eye,ray));
        }
'''+body[end:]
body=body.replace('O=sum*fade;','return sum*fade;')
header='''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
uniform sampler2D scene_depth : hint_depth_texture,repeat_disable,filter_nearest;
uniform vec3 world_origin;
uniform vec3 axis_x=vec3(1,0,0);
uniform vec3 axis_y=vec3(0,1,0);
uniform vec3 axis_z=vec3(0,0,1);
uniform float pixel_size=0.012;
uniform vec3 origin;
uniform vec3 livePalm;
uniform vec3 aim[3];
uniform vec3 boxLo;
uniform vec3 boxHi;
uniform float clock;
uniform float charge;
uniform float castPower;
uniform float fade;
uniform float pulseAge[3];
uniform float launchAge[3];
uniform vec4 dust[24];
uniform vec4 dustForm[24];
vec3 to_source(vec3 world){
 vec3 p=world-world_origin;
 return vec3(dot(p,axis_x),-dot(p,axis_y),dot(p,axis_z))/pixel_size+vec3(245,318,0);
}
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
'''
(DEST/'kikoho_volume.gdshader').write_text(header+body+'''
void fragment(){vec4 color=shade(SCREEN_UV,INV_VIEW_MATRIX*INV_PROJECTION_MATRIX,INV_VIEW_MATRIX[3].xyz);ALBEDO=color.rgb;ALPHA=color.a;}
''','utf8')
ground=shaders[1]['fragment'];ground=ground[ground.index('      float h(vec2'):]
ground=ground.replace('void main(){','void fragment(){vec2 uv=UV*2.0-1.0;')
ground=ground.replace('O=vec4(max(col,0.)*event,max(pit*.97,ledge)*event);','ALBEDO=max(col,vec3(0.0))*event;ALPHA=max(pit*.97,ledge)*event;')
(DEST/'kikoho_ground.gdshader').write_text('''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
uniform float age;
uniform float flash;
uniform float fade;
'''+ground,'utf8')
(DEST/'kikoho_cut.gdshader').write_text('''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
void fragment(){ALBEDO=COLOR.rgb*COLOR.a;ALPHA=COLOR.a;}
''','utf8')
rock=shaders[3]['fragment'];rock=rock[rock.index('      void main()'):]
rock=rock.replace('void main(){','void fragment(){').replace('dFdx(shape)','dFdx(shape)').replace('dFdy(shape)','dFdy(shape)')
rock=rock.replace('O=vec4(tone*(.63+.58*abs(dot(n,vec3(.48,-.75,-.44))))*alpha,alpha);','ALBEDO=tone*(.63+.58*abs(dot(n,vec3(.48,-.75,-.44))))*alpha;ALPHA=alpha;')
(DEST/'kikoho_rock.gdshader').write_text('''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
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
'''+rock,'utf8')
# Transport the original outputs before Compatibility's SDR clamp.
for path in DEST.glob('kikoho_*.gdshader'):
 text=path.read_text('utf8')
 at=text.index('\n',text.index('render_mode'))
 text=text[:at+1]+'#include "source_hdr_transport.gdshaderinc"\n'+text[at+1:]
 import re
 text=re.sub(r'ALBEDO=([^;]+);',r'ALBEDO=transported(\1);',text)
 path.write_text(text,'utf8')
print('KIKOHO_SHADERS_OK 4 original material programs')
