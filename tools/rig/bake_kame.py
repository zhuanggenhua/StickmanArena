"""Import the uploaded Unity side-view mesh samples, textures and WebGL material math."""
import gzip
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct

ROOT=Path(__file__).resolve().parents[2]
WEB=ROOT/'tools/animation/vfx-web/outputs/dragon-vfx'
SOURCE=WEB/'local/kame/side-meshes'
OUT=ROOT/'assets/presentation/fx/kame'
BATTLE=ROOT/'games/xubodang/classic/battle'
OUT.mkdir(parents=True,exist_ok=True)
manifest=json.loads((SOURCE/'material.json').read_text('utf8'))
raw=gzip.decompress((SOURCE/'frames.bin.gz').read_bytes())
count,layers=struct.unpack_from('<II',raw)
assert (count,layers)==(manifest['frames'],len(manifest['layers']))
at=8;frames=[]
core=next(i for i,layer in enumerate(manifest['layers']) if layer['name']=='KameCore')
for n in range(count):
 time,=struct.unpack_from('<f',raw,at);at+=4;meshes=[];reach=0
 for layer in range(layers):
  vertices,indices=struct.unpack_from('<II',raw,at);at+=8
  start=at;at+=vertices*44;index_start=at;at+=indices*4
  index=struct.unpack_from('<'+str(indices)+'I',raw,index_start)
  assert not index or max(index)<vertices
  if layer==core:reach=max((struct.unpack_from('<f',raw,start+i*44)[0] for i in range(vertices)),default=0)
  meshes.append({'vertices':vertices,'indices':indices,'vertex_offset':start,'index_offset':index_start})
 frames.append({'time':time,'layers':meshes,'reach':reach})
assert at==len(raw)
(OUT/'frames.bin').write_bytes(raw)
files={'material.json','frames.bin.gz'}|{m['file'] for layer in manifest['layers'] for m in [layer['main'],layer['mask'],layer['noise']] if m['file']}
for file in files-{'frames.bin.gz'}:
 if not (OUT/file).exists() or (SOURCE/file).read_bytes()!=(OUT/file).read_bytes():shutil.copyfile(SOURCE/file,OUT/file)
sources={p.relative_to(ROOT).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in [*(SOURCE/name for name in sorted(files)),WEB/'kame-source-meshes.js',WEB/'kame-arena.js',WEB/'kame.js',WEB/'kame-volume.js']}
data={'source':'tools/animation/vfx-web/outputs/dragon-vfx.html?fx=kame&arena=1','sources':sources,'take':manifest,'frames':frames,'release':2.4,'native_duration':4.45,'web_duration':128/30,'clear_time':2.4+(240-manifest['firstBeam'])/manifest['sampleRate'],'scale':[.34,.43,.46]}
(OUT/'source.json').write_text(json.dumps(data,separators=(',',':')),'utf8')

source=(WEB/'kame-source-meshes.js').read_text('utf8')
fragment=re.search(r'const fragment = `(.*?)`;',source,re.S).group(1)
fn=fragment[fragment.index('    vec2 scaled'):fragment.index('    float eyeDepth')]
header='''shader_type spatial;
RENDER_MODE
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D mainMap : repeat_enable,filter_linear_mipmap;
uniform sampler2D cutoutMap : repeat_enable,filter_linear_mipmap;
uniform sampler2D noiseMap : repeat_enable,filter_linear_mipmap;
uniform sampler2D stageDepth : hint_depth_texture,repeat_disable,filter_nearest;
uniform vec4 mainUV;
uniform vec4 maskUV;
uniform vec4 noiseUV;
uniform vec4 scroll;
uniform vec4 baseTint;
uniform vec4 frontTint;
uniform vec4 backTint;
uniform vec4 rimTint;
uniform float clock;
uniform float emission;
uniform float threshold;
uniform float opacity;
uniform float depthPower;
uniform float rimCurve;
uniform float rimStrength;
uniform bool useCustom;
uniform bool useRim;
uniform bool softDepth;
uniform bool centerMask;
uniform vec3 meshScale;
uniform vec3 source_anchor;
uniform vec3 source_eye;
uniform float pixel_size;
uniform int mainWrap;
uniform int maskWrap;
uniform int noiseWrap;
varying vec3 source_point;
varying vec3 source_normal;
varying vec4 texCoord;
varying vec4 tint;
vec2 mapUV(vec2 uv,int mode,ivec2 dimensions){
 uv.y=1.0-uv.y;
 if(mode==0)return uv;
 if(mode==2)uv=vec2(1.0)-abs(mod(uv,vec2(2.0))-vec2(1.0));
 vec2 halfTexel=vec2(.5)/vec2(dimensions);
 return clamp(uv,halfTexel,vec2(1.0)-halfTexel);
}
void vertex(){
 texCoord=vec4(UV,UV2);tint=COLOR;
 source_normal=NORMAL/meshScale;
 vec3 p=VERTEX*meshScale;source_point=p+source_anchor;
 VERTEX=vec3(p.x,-p.y,p.z)*pixel_size;
}
'''+fn
main=fragment[fragment.index('    void main(){'):]
main=main.replace('void main(){','void fragment(){')
main=main.replace('vec2 texUV=blendMode==2?scaled(uv,mainUV)+mainShift:scaled(uv+mainShift,mainUV);','TEXUV')
main=main.replace('vec2 warpUV=blendMode==2?scaled(uv,noiseUV)+noiseShift:scaled(uv+noiseShift,noiseUV);','WARPUV')
main=main.replace('texture(mainMap,texUV)','texture(mainMap,mapUV(texUV,mainWrap,textureSize(mainMap,0)))').replace('texture(noiseMap,warpUV)','texture(noiseMap,mapUV(warpUV,noiseWrap,textureSize(noiseMap,0)))').replace('texture(cutoutMap,scaled(uv,maskUV))','texture(cutoutMap,mapUV(scaled(uv,maskUV),maskWrap,textureSize(cutoutMap,0)))')
a=main.index('      if(blendMode==2){');b=main.index('\n      vec4 alphaFactors',a)
surface=main[:a]+main[a+len('      if(blendMode==2){'):b]
surface=surface[:surface.rfind('      }')]+'\n    }\n'
surface=surface.replace('normalize(normal)','normalize(source_normal)').replace('normalize(eye-point)','normalize(source_eye-source_point)')
surface=surface.replace('result=vec4(surface*image.rgb*tint.rgb*(emission*tint.a),1.);','ALBEDO=transported(surface*image.rgb*tint.rgb*(emission*tint.a));')
surface=surface.replace('        return;','')
surface=surface.replace('TEXUV','vec2 texUV=scaled(uv,mainUV)+mainShift;').replace('WARPUV','vec2 warpUV=scaled(uv,noiseUV)+noiseShift;')
(BATTLE/'kame_surface.gdshader').write_text(header.replace('RENDER_MODE','render_mode unshaded,fog_disabled,cull_disabled,depth_draw_opaque;')+surface,'utf8')
blend=main[:a]+main[b:]
start=blend.index('        vec2 screen=gl_FragCoord');end=blend.index('        alpha*=clamp',start)
blend=blend[:start]+'''        float depth=texture(stageDepth,SCREEN_UV).r;
        float difference=1000000.0;
        if(depth>0.000001){
          float ndc=depth;if(CLIP_SPACE_FAR<0.0)ndc=depth*2.0-1.0;
          vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,ndc,1.0);
          difference=(-view.z/view.w+VERTEX.z)/pixel_size;
        }
'''+blend[end:]
blend=blend.replace('TEXUV','vec2 texUV=scaled(uv+mainShift,mainUV);').replace('WARPUV','vec2 warpUV=scaled(uv+noiseShift,noiseUV);')
for kind,render,opacity,result in [('add','blend_add','', 'ALBEDO=transported(color);ALPHA=alpha;'),('blend','blend_premul_alpha','alpha*=opacity;', 'ALBEDO=transported(color*alpha);ALPHA=alpha;')]:
 text=blend.replace('if(blendMode==1)alpha*=opacity;',opacity).replace('result=vec4(color*alpha,alpha);',result)
 (BATTLE/f'kame_{kind}.gdshader').write_text(header.replace('RENDER_MODE',f'render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,{render};')+text,'utf8')
print('KAME_SOURCE_OK',count,'frames',layers,'layers, original binary/texture data, three material modes')
