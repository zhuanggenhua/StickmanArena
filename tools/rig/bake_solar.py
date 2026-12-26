"""Translate the existing 120 optical and shared sprite GLSL, preserving math."""
import hashlib
import json
from pathlib import Path
import re
import subprocess

ROOT=Path(__file__).resolve().parents[2]
WEB=ROOT/'tools/animation/vfx-web/outputs/remaining'
OUT=ROOT/'assets/presentation/fx/solar'
BATTLE=ROOT/'games/xubodang/classic/battle'
OUT.mkdir(parents=True,exist_ok=True)
source=(WEB/'solar-flare.js').read_text('utf8')
particles=(WEB/'vfx-sprite-particles.js').read_text('utf8')
prefix=source[source.index('  const events'):source.index('  const canvas')]
code="const vm=require('node:vm');let c={};vm.createContext(c);vm.runInContext("+json.dumps(prefix+';this.result={events,rays};')+",c);process.stdout.write(JSON.stringify(c.result))"
data=json.loads(subprocess.check_output(['C:/Program Files/nodejs/node.exe','-e',code]))

def adapt(shader):
 shader=re.sub(r'#version[^\n]*\n|precision highp float;|out vec4 color;','',shader)
 shader=re.sub(r'uniform (\w+) ([\w,]+);',lambda m:'\n'.join(f'uniform {m[1]} {name};' for name in m[2].split(',')),shader)
 shader=shader.replace('void main()', 'void fragment()').replace('color=','COLOR=').replace('color =','COLOR =')
 return 'shader_type canvas_item;\nrender_mode unshaded, blend_premul_alpha;\n'+shader.strip()+'\n'

optical=re.search(r'const fs=shader\(gl.FRAGMENT_SHADER,`(.*?)`\)',source,re.S).group(1)
optical=optical.replace('vec2(gl_FragCoord.x,resolution.y-gl_FragCoord.y)','FRAGCOORD.xy').replace('gl_FragCoord.x','FRAGCOORD.x')
# Source pixels follow the same registered body scale; optical veil stays full view.
optical=optical.replace('uniform float age,showFace,showVeil;','uniform float age,showFace,showVeil;\n      uniform float bodyScale = 1.0;')
optical=optical.replace('FRAGCOORD.xy-origin','(FRAGCOORD.xy-origin)/bodyScale')
(BATTLE/'solar_optical.gdshader').write_text(adapt(optical),'utf8')
fragment=re.search(r'const fragment = `(.*?)`;',particles,re.S).group(1)
fragment=re.sub(r'  in vec2 uv;\s*flat in vec4 material;\s*flat in vec2 variation;', '  uniform vec4 source_material;\n  uniform vec2 variation;',fragment)
fragment=re.sub(r'\bmaterial\b','source_material',fragment)
fragment=fragment.replace('void main(){','void main(){\n    vec2 uv=UV*2.0-1.0;')
(BATTLE/'solar_ray.gdshader').write_text(adapt(fragment),'utf8')
data['sources']={f'tools/animation/vfx-web/outputs/remaining/{n}':hashlib.sha256((WEB/n).read_bytes()).hexdigest() for n in ['solar-flare.js','vfx-sprite-particles.js','anime.js','anime-refs/solar-pose.png']}
data['scope']='Existing light rays and optical veil; native Sun action remains the existing placeholder.'
(OUT/'source.json').write_text(json.dumps(data,separators=(',',':')),'utf8')
print('SOLAR_SOURCE_OK',len(data['rays']),'rays; original optical and sprite shaders')
