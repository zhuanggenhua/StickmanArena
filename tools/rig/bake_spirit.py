"""Adapt the existing WebGL programs without replacing their geometry or shading."""
import json
from pathlib import Path
import re
from glsl_port import helpers, declarations, matrix_constructors, unshadow

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'assets/presentation/fx/spirit'
DEST=ROOT/'games/xubodang/classic/battle'
programs=json.loads((SOURCE/'shaders.json').read_text('utf8'))
data=json.loads((SOURCE/'source.json').read_text('utf8'))
variants={}
for frame in data['frames']:
 for draw in frame['draws']:
  key=(draw['program'],draw['depthWrite'],draw['depthTest'],draw['cull'],draw['blend'][1]=='ONE')
  if key not in variants:variants[key]=len(variants)
  draw['material']=variants[key]










materials=[]
for (index,depth,depth_test,cull,additive),variant in variants.items():
 vertex=programs[index]['vertex'];fragment=programs[index]['fragment']
 defines='\n'.join(dict.fromkeys(re.findall(r'^#define[^\n]+',vertex+'\n'+fragment,re.M)))
 attrs=re.findall(r'layout\(location=(\d+)\)\s*in\s+(\w+)\s+(\w+)\s*;',vertex)
 outputs=declarations(vertex,'out')
 uniforms={}
 for typ,names in re.findall(r'uniform\s+(?:highp\s+)?(\w+)\s+([^;]+);',vertex+'\n'+fragment):
  for name in names.split(','):uniforms[name.strip()]=typ
 vertex=re.sub(r'layout\(location=\d+\)\s*in\s+\w+\s+\w+\s*;','',vertex)
 for text in ['vertex','fragment']:
  value=locals()[text]
  value=re.sub(r'#version[^\n]+|^#define[^\n]+|precision\s+\w+\s+\w+\s*;','',value,flags=re.M)
  value=re.sub(r'uniform\s+(?:highp\s+)?\w+\s+[^;]+;','',value)
  value=re.sub(r'(?:flat\s+)?(?:in|out)\s+(?:highp\s+)?\w+\s+[^;]+;','',value)
  if text=='vertex':vertex=value
  else:fragment=value
 vertex=helpers(matrix_constructors(vertex),'v_');fragment=helpers(matrix_constructors(fragment),'f_')
 fragment=re.sub(r'\bPI\b','source_PI',fragment)
 fragment=re.sub(r'\bTAU\b','source_TAU',fragment)
 vertex=unshadow(vertex,{re.sub(r'\[.*','',name) for name in uniforms})
 fragment=unshadow(fragment,{re.sub(r'\[.*','',name) for name in uniforms})
 vertex=re.sub(r'\bvp\b','source_transform',vertex)
 vertex=vertex.replace('gl_VertexID','source_vertex_id').replace('gl_InstanceID','source_instance_id')
 vertex=vertex.replace('gl_Position','clip_result')
 vertex=vertex.replace('vec2((source_vertex_id<<1)&2,source_vertex_id&2)','vec2(float((source_vertex_id<<1)&2),float(source_vertex_id&2))')
 arguments=[f'{typ} {name}' for _,typ,name in attrs]+['int source_vertex_id','int source_instance_id']+[f'out {typ} {name}' for _,typ,name in outputs]
 vertex=vertex.replace('void main()', 'vec4 source_vertex('+','.join(arguments)+')')
 start=vertex.index('{',vertex.index('vec4 source_vertex('));vertex=vertex[:start+1]+'vec4 clip_result=vec4(0.0);'+vertex[start+1:]
 vertex=vertex.replace('return;','return clip_result;')
 at=vertex.rfind('}');vertex=vertex[:at]+'return clip_result;'+vertex[at:]
 result=declarations(programs[index]['fragment'],'out')[0][2]
 # put() explicitly returns its output through the fragment function's local.
 if 'void f_put' in fragment:
  fragment=re.sub(r'void f_put\(vec3 rgb,float a\)\{[^}]+\}','void f_put(vec3 rgb,float a,out vec4 pixel_result){pixel_result=vec4(rgb*a,a);}',fragment)
  fragment=re.sub(r'f_put\(([^;{}]+?)\);',r'f_put(\1,pixel_result);',fragment)
 fragment=re.sub(r'\b'+result+r'\b','pixel_result',fragment)
 fragment=re.sub(r'\bvp\b','actual_projection',fragment)
 for _,_,name in outputs:fragment=re.sub(r'\b'+name+r'\b','interpolated_'+name,fragment)
 fragment=fragment.replace('gl_FragCoord','FRAGCOORD')
 fragment=fragment.replace('texelFetch(opaqueDepth,ivec2(FRAGCOORD.xy),0).r','texture(opaqueDepth,SCREEN_UV).r').replace('if(scene<.999999)','if(scene>0.000001)')
 fragment=fragment.replace('SCREEN_UV','sample_uv').replace('FRAGCOORD','sample_coord')
 fragment=fragment.replace('void main()', 'vec4 source_fragment(vec2 sample_uv,vec4 sample_coord)')
 start=fragment.index('{',fragment.index('vec4 source_fragment('));fragment=fragment[:start+1]+'vec4 pixel_result=vec4(0.0);'+fragment[start+1:]
 fragment=fragment.replace('return;','return pixel_result;');at=fragment.rfind('}');fragment=fragment[:at]+'return pixel_result;'+fragment[at:]
 # The original screen flash uses source-canvas pixels, centred on live impact.
 fragment=re.sub(r'\bsource\b','flash_origin',fragment)
 if index==12:fragment=fragment.replace('vec2 p=sample_coord.xy-flash_origin;','vec2 p=(sample_uv*viewport_pixels-flash_origin)*vec2(1.0,-1.0)*source_pixel_scale;')
 culling='cull_disabled' if cull is None else 'cull_back' if cull=='BACK' else 'cull_front'
 modes=['unshaded','fog_disabled',culling,'depth_draw_always' if depth else 'depth_draw_never','blend_add' if additive else 'blend_premul_alpha']
 if not depth_test:modes+=['depth_test_disabled']
 header='shader_type spatial;\nrender_mode '+','.join(modes)+';\n#include "source_hdr_transport.gdshaderinc"\n'+defines+'\n'
 for name,typ in uniforms.items():
  if name=='vp':header+='uniform mat4 source_transform;\n'
  elif typ=='sampler2D':header+=f'uniform sampler2D {name} : hint_depth_texture,filter_nearest,repeat_disable;\n'
  else:header+=f'uniform {typ} {"flash_origin" if name=="source" else name};\n'
 for flat,typ,name in outputs:header+=f'varying {flat}{typ} interpolated_{name};\n'
 if 'actual_projection' in fragment:header+='varying flat mat4 actual_projection;\n'
 if index==12:header+='uniform vec2 viewport_pixels;uniform float source_pixel_scale;\n'
 actuals=[]
 for slot,typ,_ in attrs:
  width=int(typ[-1]) if typ.startswith('vec') else 1
  actuals.append('CUSTOM'+slot+'.'+'xyzw'[:width])
 actuals+=['int(UV.x)','int(UV.y)']+['local_'+name for _,_,name in outputs]
 entry='void vertex(){\n'+''.join(f'{typ} local_{name};\n' for _,typ,name in outputs)
 entry+='vec4 point=source_vertex('+','.join(actuals)+');\n'
 entry+=''.join(f'interpolated_{name}=local_{name};\n' for _,_,name in outputs)
 if index==12:entry+='POSITION=vec4(point.xy,1.0,point.w);\n'
 else:entry+='POSITION=PROJECTION_MATRIX*MODELVIEW_MATRIX*point;\n'
 if 'actual_projection' in fragment:entry+='actual_projection=PROJECTION_MATRIX*MODELVIEW_MATRIX*source_transform;\n'
 output='light.rgb/max(light.a,0.000001)' if additive else 'light.rgb'
 entry+='}\nvoid fragment(){vec4 light=source_fragment(SCREEN_UV,FRAGCOORD);ALBEDO=transported('+output+');ALPHA=light.a;}\n'
 file=f'spirit_{variant}.gdshader';(DEST/file).write_text(header+vertex+'\n'+fragment+'\n'+entry,'utf8')
 materials.append({'shader':file,'program':index,'depthWrite':depth,'depthTest':depth_test,'cull':cull,'additive':additive})
data['materials']=materials
(SOURCE/'native.json').write_text(json.dumps(data,separators=(',',':')),'utf8')
source=(ROOT/'tools/animation/vfx-web/outputs/dragon-vfx/spirit.js').read_text('utf8')
lighting=re.search(r'const impactLighting = `(.*?)`;',source,re.S)
if lighting is None:lighting=re.search(r'const impactLighting=`(.*?)`;',source,re.S)
assert lighting,'Original ground-light program missing'
(DEST/'spirit_ground.gdshader').write_text('''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add;
#include "source_hdr_transport.gdshaderinc"
uniform mat4 world_to_source;
uniform float impact_age;
uniform float impact_x;
varying vec3 point;
void vertex(){point=(world_to_source*MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
'''+lighting.group(1)+'''
void fragment(){
 vec2 offset=vec2(impact_x-point.x,-point.z);
 vec3 light=spiritGroundImpulse(offset,impact_age)+spiritImpactFlash(vec3(offset.x,-72.0,offset.y),impact_age,0.72);
 ALBEDO=transported(light*0.70);ALPHA=1.0;
}
''','utf8')
print('SPIRIT_PROGRAMS_OK',len(materials),'material variants, original procedural programs')
