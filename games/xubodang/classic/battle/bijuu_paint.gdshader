shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"

uniform vec3 anchor;
uniform mat3 cast_rotation;
varying vec4 ink;
void vertex(){ink=CUSTOM0;VERTEX=anchor+cast_rotation*VERTEX;}
void fragment(){ALBEDO=transported(ink.rgb*ink.a);ALPHA=ink.a;}
