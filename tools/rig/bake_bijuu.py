"""142 original volume/noise, native solar guardian, paint ribbons and debris."""
import json
from pathlib import Path
import re
from glsl_port import helpers, matrix_constructors

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'assets/presentation/fx/bijuu'
DEST=ROOT/'games/xubodang/classic/battle'
programs=json.loads((SOURCE/'shaders.json').read_text('utf8'))

header='''shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
'''
volume=programs[0]['fragment'];volume=volume[volume.index('      float noise'):]
volume=helpers(matrix_constructors(volume),'source_')
volume=volume.replace('float radius=55.+spread*155.+14.*flank;','float smoke_radius=55.+spread*155.+14.*flank;').replace('(r-radius)*(.74+.34*spread)','(r-smoke_radius)*(.74+.34*spread)')
# Mobile single 15-19: collapse a short train of asymmetric lobes into
# one shell. Preserve the imported field for the impact and flight.
begin=volume.index('        float gap=1.-merged;')
end=volume.index('        return shell;',begin)
volume=volume[:begin]+'''
        float gap=1.-merged;
        float turn=.68+(clock-1.15)*1.28;
        vec2 sweep=vec2(cos(turn),-sin(turn));
        vec2 ortho=vec2(-sweep.y,sweep.x);
        float shell=length(p)-radius*(.57+.43*merged);
        float arm=gap*(radius*.50+3.);
        vec3 a=vec3(sweep*arm,9.*gap);
        vec3 b=vec3(ortho*arm*.77,-11.*gap);
        shell=source_joinFields(shell,length(p-a)-radius*.48,3.+5.*merged);
        shell=source_joinFields(shell,length(p+a)-radius*.55,3.+5.*merged);
        shell=source_joinFields(shell,length(p-b)-radius*.46,3.+6.*merged);
        shell=source_joinFields(shell,length(p+b*.82)-radius*.42,3.+6.*merged);
'''+volume[end:]
volume=volume.replace('smoothstep(1.34,1.67,clock)','smoothstep(1.39,1.86,clock)')
volume=volume.replace('color=mix(violetShell,color,smoothstep(.49,1.,merged));','''
          float veins=source_fbm(p*.137+vec3(2.*clock,clock,-clock));
          float pulse=smoothstep(.24,.75,veins+.08*fissure);
          violetShell*=.70+.47*pulse;
          float skin=smoothstep(.12,.66,brightCenter);
          violetShell=mix(vec3(.045,.021,.104)+vec3(.16,.067,.225)*pulse, violetShell, .35+.65*skin);
          violetShell+=vec3(1.45,.94,.57)*brightCenter*brightCenter*(.17+.83*pulse);
          violetShell+=vec3(.18,.095,.36)*pow(1.-face,3.)*pulse;
          color=mix(violetShell,color,flight);''')
volume=volume.replace('float alpha=age*reach*.61;', '''
          float r=sqrt(r2);
          float inflow=angle+1.06*r+.19*sin(7.*angle+clock*3.)+.12*clouds;
          float arms=pow(.5+.5*sin(9.*inflow+clock*2.),5.);
          float plume=source_fbm(offset*10.+vec3(clock*2.,clock*3.,-clock*4.));
          float tide=(.5+.5*sin(r*23.+clock*23.+plume*4.));
          float whirl=arms*smoothstep(.22,.42,r)*(1.-smoothstep(.38,1.19,r))*(.3+.7*tide);
          float alpha=age*reach*.61;''').replace('O=vec4(color,alpha);return;', '''
          float w=clamp(whirl*age*2.2,0.,.85);
          color=mix(color,vec3(.037,.018,.115),w)+vec3(.12,.102,.31)*reach*age;
          O=vec4(color,alpha+w*(1.-alpha));return;''')
assert 'whirl*age' in volume and 'violetShell*=' in volume and 'vec3 b=vec3(ortho' in volume
volume=volume.replace('void main(){','vec4 shade(vec2 uv,mat4 invVP,vec3 eye){vec4 result=vec4(0.0);')
volume=volume.replace('vec2 uv=gl_FragCoord.xy/resolution;vec4 far=invVP*vec4(uv*2.-1.,1,1);vec3 rd=normalize(far.xyz/far.w-eye),ro=eye-center;','vec4 far=invVP*vec4(uv*2.0-1.0,CLIP_SPACE_FAR,1.0);vec3 rd=normalize(to_source(far.xyz/far.w)-eye),ro=eye-center;')
volume=volume.replace('if(d<.999999)','if(d>0.000001)').replace('dot(p.xyz/p.w-eye,rd)','dot(to_source(p.xyz/p.w)-eye,world_ray)')
volume=volume.replace('float flight=smoothstep(0.,.060,age);','vec3 world_ray=rd;\nif(mode==0&&age>=0.0){ro=beam_space*ro;rd=beam_space*rd;}\nfloat flight=smoothstep(0.,.060,age);')
volume=re.sub(r'\bO\b','result',volume).replace('return;','return result;')
at=volume.rfind('}');volume=volume[:at]+'return result;'+volume[at:]
(DEST/'bijuu_volume.gdshader').write_text(header.replace('depth_draw_never,','depth_draw_never,depth_test_disabled,')+'''
uniform sampler2D sceneDepth : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler3D noiseTex : filter_linear,repeat_enable;
uniform vec3 world_origin;
uniform vec3 axis_x;
uniform vec3 axis_z;
uniform float pixel_size;
uniform vec3 center;
uniform float clock;
uniform float age;
uniform float radius;
uniform float ground;
uniform int mode;
uniform int hasDepth=1;
uniform mat3 beam_space;
vec3 to_source(vec3 world){vec3 p=(world-world_origin)/pixel_size;return vec3(dot(p,axis_x)+245.0,318.0-p.y,dot(p,axis_z));}
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
'''+volume+'''
void fragment(){vec4 light=shade(SCREEN_UV,INV_VIEW_MATRIX*INV_PROJECTION_MATRIX,to_source(INV_VIEW_MATRIX[3].xyz));ALBEDO=transported(light.rgb);ALPHA=light.a;}
''','utf8')

(DEST/'bijuu_rock.gdshader').write_text(header+'''
uniform vec3 position;
uniform vec3 scale;
uniform float rotation;
uniform vec4 color;
uniform int material;
varying vec3 source_normal;
void vertex(){
 float c=cos(rotation),s=sin(rotation);
 mat3 R=mat3(vec3(c,s,0.0),vec3(-s,c,0.0),vec3(0.0,0.0,1.0));
 vec3 q=R*VERTEX;source_normal=normalize(q);VERTEX=position+q*scale;
}
void fragment(){
 float light=0.35+0.65*max(0.0,dot(source_normal,normalize(vec3(-0.6,-1.0,-0.7))));
 vec3 c=material==0?color.rgb:color.rgb*light;
 ALBEDO=transported(c*color.a);ALPHA=color.a;
}
''','utf8')
(DEST/'bijuu_paint.gdshader').write_text(header+'''
uniform vec3 anchor;
uniform mat3 cast_rotation;
varying vec4 ink;
void vertex(){ink=CUSTOM0;VERTEX=anchor+cast_rotation*VERTEX;}
void fragment(){ALBEDO=transported(ink.rgb*ink.a);ALPHA=ink.a;}
''','utf8')

# The native jaw and cheek use a separate original profile.
# Re-exporting the WebGL volumes must not replace it with a single rear card.
assert 'near_side' in (DEST/'bijuu_form.gdshader').read_text('utf8')
print('BIJUU_SHADERS_OK three imported programs and articulated native form')
