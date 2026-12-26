"""Port the actual default webpage 3D density shader to Godot scene depth."""
import json
from pathlib import Path
import re

ROOT=Path(__file__).resolve().parents[2]
ASSETS=ROOT/'assets/presentation/fx/amaterasu'
DEST=ROOT/'games/xubodang/classic/battle'
shaders=json.loads((ASSETS/'shaders.json').read_text('utf8'))
fragment=shaders[0]['fragment']
fragment=fragment[fragment.index('vec2 hitBox'):]
fragment=fragment.replace('void main(){','vec4 shade(vec2 screen, vec3 eye, mat4 inverseVP){')
start=fragment.index('        vec2 screen=gl_FragCoord.xy/resolution;')
end=fragment.index('        if(start>=finish)discard;',fragment.index('float opaque=',start))+len('        if(start>=finish)discard;')
# Camera rays and opaque scene depth come from the actual Godot stage.
fragment=fragment[:start]+'''        vec4 farPoint=inverseVP*vec4(screen*2.0-1.0,CLIP_SPACE_FAR,1.0);
        vec3 farWorld=farPoint.xyz/farPoint.w;
        vec3 ro=(eye-base)*vec3(1.0,-1.0,1.0)/pixel_size;
        vec3 rd=normalize((farWorld-eye)*vec3(1.0,-1.0,1.0));
        vec2 bounds=hitBox(ro,rd,vec3(-135,-230,-90),vec3(135,1,90));
        float start=max(0.0,bounds.x),finish=bounds.y;
        if(start>=finish)discard;
        float opaque=texture(scene_depth,screen).r;
        if(opaque>0.000001){
            float ndc_z=opaque;
            if(CLIP_SPACE_FAR<0.0)ndc_z=opaque*2.0-1.0;
            vec4 world=inverseVP*vec4(screen*2.0-1.0,ndc_z,1.0);
            finish=min(finish,dot((world.xyz/world.w-eye)*vec3(1.0,-1.0,1.0)/pixel_size,rd));
        }
        if(start>=finish)discard;'''+fragment[end:]
fragment=fragment.replace('O=accumulated;','return accumulated;')
shader='''// Generated from uploaded amaterasu/effect-volume.js; retain density/shading.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
uniform sampler3D noiseField : filter_linear, repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 base;
uniform float pixel_size=0.01208625;
uniform vec4 roots[24];
uniform vec4 forms[24];
uniform float age=0.0;
uniform float strength=0.0;
uniform float erosion=0.0;
uniform float lowProfile=0.0;
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
'''+fragment+'''
void fragment(){
    mat4 inverse_vp=INV_VIEW_MATRIX*INV_PROJECTION_MATRIX;
    vec3 eye=INV_VIEW_MATRIX[3].xyz;
    vec4 color=shade(SCREEN_UV,eye,inverse_vp);
    ALBEDO=color.rgb;ALPHA=color.a;
}
'''
(DEST/'amaterasu_volume.gdshader').write_text(shader,'utf8')
ground=shaders[1]['fragment']
ground=ground[ground.index('void main()'):].replace('void main(){','void fragment(){vec2 uv=UV*2.0-1.0;')
ground=ground.replace('O=vec4(vec3(.006,.007,.009)*alpha,alpha);','ALBEDO=vec3(.006,.007,.009)*alpha;ALPHA=alpha;')
(DEST/'amaterasu_ground.gdshader').write_text('''// Original ground residue, on the real stage plane.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
uniform sampler3D noiseField : filter_linear, repeat_enable;
uniform float age=0.0;
uniform float strength=0.0;
'''+ground,'utf8')
print('AMATERASU_SHADER_PORT_OK')
