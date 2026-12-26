"""Port original 003 volume equations and IDs; retain existing class charges."""
import json,re
from pathlib import Path
from PIL import Image
import numpy as np
from glsl_port import helpers,declarations,matrix_constructors,unshadow
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/charge-web';DEST=ROOT/'games/xubodang/classic/battle'
programs=json.loads((OUT/'shaders.json').read_text('utf8'));data=json.loads((OUT/'source.json').read_text('utf8'))
for index in [0,1]:
 v=re.sub(r'//[^\n]*|/\*.*?\*/','',programs[index]['vertex'],flags=re.S)
 f=re.sub(r'//[^\n]*|/\*.*?\*/','',programs[index]['fragment'],flags=re.S)
 outputs=declarations(v,'out')
 uniforms={name.strip():kind for kind,names in re.findall(r'uniform\s+(\w+)\s+([^;]+);',v+'\n'+f) for name in names.split(',')}
 v=re.sub(r'vec4 project\(vec3 p\)\{.*?\n\s*\}','vec4 project(vec3 p){return vec4(p,1.);}',v,flags=re.S)
 def clean(text,prefix):
  text=re.sub(r'#version[^\n]+|precision\s+\w+\s+\w+\s*;','',text)
  text=re.sub(r'uniform\s+\w+\s+[^;]+;','',text)
  text=re.sub(r'(?:flat\s+)?(?:in|out)\s+\w+\s+[^;]+;','',text)
  text=re.sub(r'\bpi\b',prefix+'pi',text)
  return unshadow(helpers(matrix_constructors(text),prefix),set(uniforms))
 v=clean(v,'v_');f=clean(f,'f_')
 v=v.replace('gl_VertexID','source_vertex_id').replace('gl_InstanceID','source_instance_id').replace('gl_Position','clip_result')
 args=['int source_vertex_id','int source_instance_id']+[f'out {kind} {name}' for _,kind,name in outputs]
 v=v.replace('void main()','vec4 source_vertex('+','.join(args)+')')
 p=v.index('{',v.index('vec4 source_vertex('));v=v[:p+1]+'vec4 clip_result;'+v[p+1:];p=v.rfind('}');v=v[:p]+'return clip_result;'+v[p:]
 for _,_,name in outputs:f=re.sub(r'\b'+name+r'\b','interpolated_'+name,f)
 f=f.replace('outColor','pixel_result').replace('void main()','vec4 source_fragment()')
 p=f.index('{',f.index('vec4 source_fragment('));f=f[:p+1]+'vec4 pixel_result;'+f[p+1:];p=f.rfind('}');f=f[:p]+'return pixel_result;'+f[p:]
 header='shader_type spatial;\nrender_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;\n#include "source_hdr_transport.gdshaderinc"\n'
 header+='uniform bool native_body_projection;\n'
 for name,kind in uniforms.items():header+=f'uniform {kind} {name}'+(' : filter_linear,repeat_enable' if kind=='sampler2D' else '')+';\n'
 for flat,kind,name in outputs:header+=f'varying {flat}{kind} interpolated_{name};\n'
 entry='void vertex(){'+''.join(f'{kind} local_{name};' for _,kind,name in outputs)
 entry+='vec4 p=source_vertex(int(UV.x),int(UV.y),'+','.join('local_'+name for _,_,name in outputs)+');'
 entry+=''.join(f'interpolated_{name}=local_{name};' for _,_,name in outputs)
 entry+='POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*p;if(native_body_projection){vec4 pivot_clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(0.,0.,0.,1.);vec4 offset_clip=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(p.xyz,0.);POSITION.xy=(pivot_clip.xy+offset_clip.xy)/pivot_clip.w*POSITION.w;}}\nvoid fragment(){vec4 ink=source_fragment();ALBEDO=transported(ink.rgb);ALPHA=ink.a;}\n'
 (DEST/f'charge_web_{index}.gdshader').write_text(header+v+'\n'+f+'\n'+entry,'utf8')
raw=(OUT/'buffers.bin').read_bytes();block=data['blocks'][0]
Image.fromarray(np.frombuffer(raw[block['offset']:block['offset']+block['length']],dtype=np.uint8).reshape(256,256)).save(OUT/'field.png')
data['headAttach']={}
for outfit in ['spartan','ninja']:
 adapter=Adapter(outfit)
 data['headAttach'][outfit]={'bone':adapter.head,'center':adapter.face_contact(0,0)[:2].tolist()}
data['posePoints']={k:POINTS[k] for k in ['idle','seal']}
(OUT/'source.json').write_text(json.dumps(data,separators=(',',':')),'utf8')
print('CHARGE_VOLUME_PROGRAMS_OK two original mesh shaders, exact 256 field, independent 003 costume banks preserved')
