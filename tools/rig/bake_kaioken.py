"""Port the archived webpage GLSL and pack its sampled bone pose.
Usage: python tools/rig/bake_kaioken.py <export_kaioken.cjs output>
"""
import base64
import json
import re
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = (ROOT/'tools/animation/outputs/kaioken-05.html').read_text('utf8')
DEST = ROOT/'games/xubodang/classic/battle'
ASSETS = ROOT/'assets/presentation/fx/kaioken'
ASSETS.mkdir(exist_ok=True)

def block(name):
    return re.search(r'const '+name+r'=`(.*?)`;', SOURCE, re.S)[1]

common = """uniform float age=0.0;
uniform float release=0.0;
uniform float power=0.0;
uniform float burst=0.0;
uniform float flash=0.0;
uniform float prep=0.0;
const float tau=6.2831853;
float hash(float k){uint v=uint(k)*1664525u+1013904223u;v=(v^(v>>16u))*2246822519u;return float(v^(v>>13u))/4294967296.;}
vec3 project(vec2 p,float depth){return vec3(p.x,p.y,depth)*0.0125697;}
"""
for name, vs, frag in [('material','materialVS','materialFS'),('gather','gatherVS','gatherFS'),('band','bandVS','bandFS'),('particle','particleVS','particleFS')]:
    vertex, fragment = block(vs), block(frag)
    varyings = []
    for kind, names in re.findall(r'out (\w+) ([\w,]+);',vertex):
        varyings.extend('varying '+kind+' '+n+';' for n in names.split(','))
    vertex = re.sub(r'out \w+ [\w,]+;','',vertex).replace('uniform bool arena;','')
    fragment = re.sub(r'in \w+ [\w,]+;','',fragment).replace('out vec4 color;','')
    fragment = fragment.replace('uniform sampler2D pose,field;', 'uniform sampler2D pose : filter_linear_mipmap, repeat_disable;\nuniform sampler2D field : filter_linear, repeat_enable;\nuniform vec2 mask_cell;')
    fragment = fragment.replace('textureLod(pose,uv,max(0.,lod)).a','pose_alpha(uv,max(0.,lod))')
    samplers='\n'.join('uniform sampler2D pose'+str(i)+' : filter_linear, repeat_disable;' for i in range(7))
    levels='\n'.join(('if' if i==0 else 'else if')+'(level<'+str(i+1)+'.0)return texture(pose'+str(i)+',mask_uv).a;' for i in range(6))
    levels+='\nreturn texture(pose6,mask_uv).a;'
    functions='\nfloat pose_level(vec2 mask_uv,float level){'+levels+'}\nfloat pose_alpha(vec2 mask_uv,float lod){float level=clamp(lod,0.0,6.0);return mix(pose_level(mask_uv,floor(level)),pose_level(mask_uv,ceil(level)),fract(level));}\n'
    fragment = samplers+functions+fragment
    fragment = fragment.replace('float(textureSize(pose,0).x)','512.0')
    vertex = vertex.replace('void main(){','void vertex(){\n int vertex_id=int(VERTEX.x); int instance_id=int(VERTEX.y);')
    vertex = vertex.replace('gl_VertexID','vertex_id').replace('gl_InstanceID','instance_id').replace('gl_Position=project','VERTEX=project')
    if name == 'particle':
        vertex = vertex.replace('brightness=prep*sin(u*3.14159);','brightness=(instance_id<86?prep:0.0)*sin(u*3.14159);')
    vertex = vertex.replace('vec2(vertex_id%2,vertex_id/2)','vec2(float(vertex_id%2),float(vertex_id/2))')
    if name == 'band':
        start, end = vertex.index('vec3 world=base+'), vertex.index('weight=step')
        vertex = vertex[:start]+ 'VERTEX=vec3(radius*cos(angle),lift,-radius*sin(angle))*0.0125697;\n'+vertex[end:]
    vertex = vertex.replace('mat2(cos(rot),sin(rot),-sin(rot),cos(rot))','mat2(vec2(cos(rot),sin(rot)),vec2(-sin(rot),cos(rot)))')
    fragment = fragment.replace('void main(){','vec4 shade(){vec4 color;').replace('return;','return color;')
    index = fragment.rfind('}')
    fragment = fragment[:index]+'return color;'+fragment[index:]
    blend = 'blend_add' if name == 'particle' else 'blend_premul_alpha'
    # Compatibility output is sRGB, matching the archived RGBA8 WebGL targets.
    finish = 'ALBEDO=c.rgb; ALPHA=1.0;' if name == 'particle' else 'ALBEDO=c.rgb; ALPHA=clamp(c.a,0.0,1.0);'
    shader = '// Generated from kaioken-05.html '+vs+'/'+frag+'. Rebuild with bake_kaioken.py.\n'
    shader += 'shader_type spatial;\nrender_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,'+blend+';\n'
    shader += common+'\n'.join(varyings)+'\n'+vertex+'\n'+fragment+'\nvoid fragment(){vec4 c=shade();'+finish+'}\n'
    (DEST/f'kaioken_{name}.gdshader').write_text(shader,'utf8')

# Preserve the original source-material bloom passes.
bloom = block('sourceBloom')
bloom = bloom[bloom.index('uniform int pass;'):]
bloom = bloom.replace('uniform int pass;', 'uniform int pass_index;')
bloom = re.sub(r'\bpass\b','pass_index',bloom)
bloom = bloom.replace('uniform sampler2D source, detail;','uniform sampler2D source : filter_linear, repeat_disable;\nuniform sampler2D detail : filter_linear, repeat_disable;')
bloom = bloom.replace('out vec4 result;','').replace('void main(){','void fragment(){').replace('gl_FragCoord.xy/destinationSize','UV').replace('result=','COLOR=')
(DEST/'kaioken_bloom.gdshader').write_text('// Generated from the original sourceBloom.\nshader_type canvas_item;\nrender_mode unshaded,blend_disabled;\n'+bloom,'utf8')

# Exact deterministic field from effect.create, without colour-space conversion.
seed, values = 130, []
for _ in range(65536):
    seed = (1664525*seed+1013904223)&0xffffffff
    values.append(seed>>24)
Image.frombytes('L',(256,256),bytes(values)).save(ASSETS/'noise.png')

export = Path(sys.argv[1])
poses = json.loads((export/'poses.json').read_text('utf8'))
rig = json.loads((ROOT/'assets/rigs/martial/rig.json').read_text('utf8'))
assert poses['paths'] == rig['paths']
ids = {p['node']:i for i,p in enumerate(rig['parts'])}
orders = [[ids[n] for n in row if n in ids] for row in poses['orders']]
frames = np.asarray(poses['frames'],dtype='<f4')
assert frames.shape == (288,136,6) and np.isfinite(frames).all()
clip = dict(source='kaioken-05.html original kaiStudy/spiritPose, 60 Hz, stop 3.8s',loop=False,seconds=4.8,orders=orders,frames=base64.b64encode(frames.tobytes()).decode())
(ROOT/'assets/rigs/martial_kaioken.json').write_text(json.dumps(clip,separators=(',',':')),'utf8')
print('Ported four spatial layers, source bloom and 288 bone samples')
