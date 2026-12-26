"""Keep meteor.js procedural geometry and shading; adapt only GLSL entry points."""
import json
from pathlib import Path
import re
from glsl_port import helpers, declarations, matrix_constructors, unshadow

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'assets/presentation/fx/meteor'
DEST=ROOT/'games/xubodang/classic/battle'
programs=json.loads((SOURCE/'shaders.json').read_text('utf8'))
data=json.loads((SOURCE/'source.json').read_text('utf8'))
states={}
for frame in data['frames']:
 for draw in frame['draws']:
  state=(draw['program'],draw['depthWrite'],draw['depthTest'],draw['cull'],draw['blend'][1]=='ONE')
  states.setdefault(state,len(states));draw['material']=states[state]

materials=[]
for (index,depth,depth_test,cull,additive),variant in states.items():
 vertex=programs[index]['vertex'];fragment=programs[index]['fragment']
 attrs=re.findall(r'layout\(location=(\d+)\)\s*in\s+(\w+)\s+(\w+)\s*;',vertex)
 outputs=declarations(vertex,'out')
 uniforms={name.strip():typ for typ,names in re.findall(r'uniform\s+(\w+)\s+([^;]+);',vertex+'\n'+fragment) for name in names.split(',')}
 vertex=re.sub(r'layout\(location=\d+\)\s*in\s+\w+\s+\w+\s*;','',vertex)
 def clean(text,prefix):
  text=re.sub(r'#version[^\n]+|precision\s+\w+\s+\w+\s*;','',text)
  text=re.sub(r'uniform\s+\w+\s+[^;]+;','',text)
  text=re.sub(r'(?:flat\s+)?(?:in|out)\s+\w+\s+[^;]+;','',text)
  return unshadow(helpers(matrix_constructors(text),prefix),set(uniforms))
 vertex=clean(vertex,'v_');fragment=clean(fragment,'f_')
 vertex=re.sub(r'\bvp\b','source_transform',vertex).replace('gl_VertexID','source_vertex_id').replace('gl_InstanceID','source_instance_id').replace('gl_Position','clip_result')
 vertex=vertex.replace('vec2((source_vertex_id<<1)&2,source_vertex_id&2)','vec2(float((source_vertex_id<<1)&2),float(source_vertex_id&2))')
 args=[f'{typ} {name}' for _,typ,name in attrs]+['int source_vertex_id','int source_instance_id']+[f'out {typ} {name}' for _,typ,name in outputs]
 vertex=vertex.replace('void main()', 'vec4 source_vertex('+','.join(args)+')')
 start=vertex.index('{',vertex.index('vec4 source_vertex('));vertex=vertex[:start+1]+'vec4 clip_result=vec4(0.0);'+vertex[start+1:]
 at=vertex.rfind('}');vertex=vertex[:at]+'return clip_result;'+vertex[at:]
 for _,_,name in outputs:fragment=re.sub(r'\b'+name+r'\b','interpolated_'+name,fragment)
 fragment=re.sub(r'\bO\b','pixel_result',fragment).replace('void main()', 'vec4 source_fragment()')
 start=fragment.index('{',fragment.index('vec4 source_fragment('));fragment=fragment[:start+1]+'vec4 pixel_result=vec4(0.0);'+fragment[start+1:]
 at=fragment.rfind('}');fragment=fragment[:at]+'return pixel_result;'+fragment[at:]
 modes=['unshaded','fog_disabled','cull_back' if cull=='BACK' else 'cull_disabled','depth_draw_always' if depth else 'depth_draw_never','blend_add' if additive else 'blend_premul_alpha']
 if not depth_test:modes.append('depth_test_disabled')
 header='shader_type spatial;\nrender_mode '+','.join(modes)+';\n#include "source_hdr_transport.gdshaderinc"\n'
 for name,typ in uniforms.items():header+=f'uniform {typ} {"source_transform" if name=="vp" else name};\n'
 for flat,typ,name in outputs:header+=f'varying {flat}{typ} interpolated_{name};\n'
 # Rock attributes retain float precision in four custom channels (3+3+3+3).
 actuals=['CUSTOM0.xyz','CUSTOM1.xyz','CUSTOM2.xyz','CUSTOM3.x','CUSTOM3.y','CUSTOM3.z'] if attrs else []
 actuals+=['int(UV.x)','int(UV.y)']+['local_'+name for _,_,name in outputs]
 entry='void vertex(){\n'+''.join(f'{typ} local_{name};\n' for _,typ,name in outputs)
 entry+='vec4 point=source_vertex('+','.join(actuals)+');\n'
 entry+=''.join(f'interpolated_{name}=local_{name};\n' for _,_,name in outputs)
 entry+='POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;\n}\n'
 # Source ONE/ONE sparks have alpha=0; Godot add uses source alpha, so supply 1.
 entry+='void fragment(){vec4 light=source_fragment();ALBEDO=transported(light.rgb);ALPHA='+('1.0' if additive else 'light.a')+';}\n'
 file=f'meteor_{variant}.gdshader';(DEST/file).write_text(header+vertex+'\n'+fragment+'\n'+entry,'utf8')
 materials.append({'shader':file,'program':index,'depthWrite':depth,'depthTest':depth_test,'cull':cull,'additive':additive})
data['materials']=materials
(SOURCE/'native.json').write_text(json.dumps(data,separators=(',',':')),'utf8')
(DEST/'meteor_ground.gdshader').write_text('''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 world_to_source;
uniform float impact_age;
varying vec3 point;
void vertex(){point=(world_to_source*MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
'''+data['lighting']+'''
void fragment(){
 vec2 offset=vec2(508.0277383512434-point.x,122.34128845783172-point.z);
 ALBEDO=transported(spiritGroundImpulse(offset,impact_age)*0.70);ALPHA=1.0;
}
''','utf8')
print('METEOR_PROGRAMS_OK',len(materials),'material variants, original solid/fire/dust/ground/flash/sparks')
