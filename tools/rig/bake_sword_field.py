"""Use the current silver shader with its original UV/state/steel material."""
from pathlib import Path
import re
ROOT=Path(__file__).resolve().parents[2]
source=(ROOT/'assets/presentation/fx/sword-field/silver.glsl').read_text('utf8')
body=source[source.index('void main(){'):]
body=body.replace('void main()', 'void fragment()')
body=re.sub(r'if\(side>0\.&&v\.x<0\.\|\|side<0\.&&v\.x>=0\.\)discard;','',body)
body=body.replace('outColor=vec4(min(c,vec3(1.))*a,a);','ALBEDO=transported(min(c,vec3(1.))*a);ALPHA=a;')
shader='''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D steel : filter_linear_mipmap,repeat_disable;
uniform bool ground_pass=false;
uniform float world_lift=0.0;
varying vec2 uv;
varying vec4 v;
void vertex(){
 uv=UV;v=CUSTOM0;
 float z=ground_pass?(VERTEX.y-314.0)/0.265:v.x;
 float k=1.0+z*0.00062;
 float h=(314.0-VERTEX.y+z*0.265)/k;
 VERTEX=vec3(490.0+(VERTEX.x-490.0)/k,ground_pass?314.0+world_lift-0.3:314.0-h,z);
}
'''+body
(ROOT/'games/xubodang/classic/battle/sword_field.gdshader').write_text(shader,'utf8')
print('SWORD_FIELD_SHADER_OK original silver/steel/trail/shadow/flash shader; actual scene depth replaces screen side split')
