"""Original shared WebGL2 sprite fragment in the real Godot stage plane."""
from pathlib import Path
import re
ROOT=Path(__file__).resolve().parents[2]
source=(ROOT/'tools/animation/vfx-web/outputs/remaining/vfx-sprite-particles.js').read_text('utf8')
fragment=re.search(r'const fragment = `(.*?)`;',source,re.S).group(1)
fragment=re.sub(r'#version[^\n]*\n|precision highp float;|out vec4 color;','',fragment)
fragment=re.sub(r'  in vec2 uv;\s*flat in vec4 material;\s*flat in vec2 variation;', '  uniform vec4 source_material;\n  uniform vec2 variation;',fragment)
fragment=re.sub(r'\bmaterial\b','source_material',fragment)
fragment=fragment.replace('void main(){','void fragment(){\n    vec2 uv=UV*2.0-1.0;')
# Convert premultiplied RGB to the spatial pipeline's straight-alpha output.
fragment=fragment.replace('color=vec4(rgb*alpha*variation.y,alpha);','ALBEDO=rgb*variation.y; ALPHA=alpha;')
shader='shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;\n'+fragment.strip()+'\n'
(ROOT/'games/xubodang/classic/battle/web_particle.gdshader').write_text(shader,'utf8')
print('WEB_PARTICLE_SHADER_OK original types 0 through 4')
