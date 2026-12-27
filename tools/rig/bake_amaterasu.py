"""Extract the active ninja V7 shaders. Run with --check before publishing."""
from pathlib import Path
import subprocess, sys
root=Path(__file__).resolve().parents[2]
src=(root/'tools/animation/outputs/ninja-amaterasu.html').read_text('utf8')
dest=root/'games/xubodang/classic/battle'

def part(start,end,text=src):
    i=text.index(start)
    return text[i:text.index(end,i)]

def emit(path,data):
    if isinstance(data,str):
        data="\n".join(line.rstrip() for line in data.splitlines())+"\n"
        data=("// Generated from ninja-amaterasu.html V7 by tools/rig/bake_amaterasu.py\n"+data).encode()
    if '--check' in sys.argv:
        if path.read_bytes()!=data:
            raise SystemExit(f'Outdated V7 shader or flow map: {path}')
    else:
        path.write_bytes(data)

for token in ("const useColumn=()=>el('take').value==='v7'",'releaseAt:2.39','igniteAt:.815',
              'uv.x*187.,uv.y*435.', 'gl.TRIANGLES,0,6,8','gl.TRIANGLE_STRIP,0,162,3','gl.TRIANGLE_STRIP,0,4,43'):
    if token not in src: raise SystemExit('Review new Amaterasu source: '+token)
flow=part('const pixels=new Uint8Array(256*256),fade','const flow=gl.createTexture()')
emit(root/'assets/presentation/fx/amaterasu/v7-flow.bin',
     subprocess.check_output(['node','-e',flow+'process.stdout.write(pixels)']))
column=part('float n(vec2 u)','O=vec4(pigment*alpha,alpha);',src[src.index('const column=program'):])
emit(dest/'amaterasu_volume.gdshader',"""shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;
uniform sampler2D flow : filter_linear, repeat_enable;
uniform float age;
uniform float power;
uniform float residue;
uniform float exit;
uniform float slice_z;
""" + column.replace('void main(){','void fragment(){\n   vec3 local=vec3((UV.x-.5)*374.,(1.-UV.y)*435.,slice_z);') + """
   ALBEDO=pigment;
   ALPHA=alpha;
}
""")
field=src[src.index('function eyeField(source)'):]
# Caster glint is attached to the animated face in DuelBody. Keep the
# separate spatial iris pass for mirrored casts and apply V7 optics around it.
post=part('float hash(vec2 p)','void main()',field)+"""
void fragment(){
   if(paired && (FRAGCOORD.x-midpoint)*facing<0.)discard;
   vec2 delta=(FRAGCOORD.xy-floorAt)/pixel,rel=delta+vec2(0,100.);
   delta.x*=facing;
"""+part('float start=pulse','vec2 uv=(p+warp)',field)+"""
   vec2 uv=SCREEN_UV+warp*pixel*SCREEN_PIXEL_SIZE,split=vec2(4.*blast*pixel,0)*SCREEN_PIXEL_SIZE;
"""+part('vec3 col=vec3(texture(scene','float flare=pulse',field)+part('col+=start*','if(!plume &&',field)+part('if(deep &&','result=vec4(col,1.);',field)+"""
   COLOR=vec4(col,1.);
}
"""
# Ground lies behind the separate spatial iris.
post=post.replace("if(ink>0. && abs(delta.y)<80.){", """
   float irisRadius=62.+15.*ramp(.54,.684)-7.*ramp(.81,.94);
   float unmasked=1.-reveal*(1.-smoothstep(irisRadius-1.,irisRadius+3.,length(delta+vec2(0.,91.))));
   if(ink>0. && abs(delta.y)<80.){
     ink*=unmasked;""")
emit(dest/'amaterasu_ground.gdshader',"""shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 floorAt;
uniform bool paired;
uniform float midpoint;
uniform float t;
uniform float pixel;
uniform float facing;
const bool localLight=true;
const bool plume=true;
const bool revised=true;
const bool deep=true;
"""+post)
tails=field[field.index('const tails='):]
vertex=part('float rand(float x)','gl_Position=',tails).replace('void main()', 'void vertex()').replace('float(gl_InstanceID)','UV.x').replace('float(gl_VertexID/2)','UV.y').replace('float(gl_VertexID%2)*2.-1.', 'VERTEX.x')
emit(dest/'amaterasu_tails.gdshader',"""shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float pixel;
uniform float facing;
const bool tendrils=true;
varying vec2 uv;
varying float weight;
varying flat float id;
"""+vertex+"""
   VERTEX=xy*pixel*vec2(facing,1.);
}
void fragment(){
"""+part('float rag='," }"+chr(96)+",tails);",tails).replace('color=vec4','COLOR=vec4')+"}\n")
