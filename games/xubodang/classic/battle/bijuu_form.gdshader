shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"

uniform sampler2D art : filter_linear_mipmap,repeat_disable;
uniform vec3 start;
uniform float time;
uniform float reveal;
uniform float exitForm;
uniform bool near_side = false;

// Profile coordinates relative to the joint behind the last molar.
// Both depth passes sample the same moving silhouette.
const vec2 sheet = vec2(304.,259.);
const vec2 pivot = vec2(.586,.551);
varying vec2 jaw;
void vertex(){
    jaw = (UV-pivot)*sheet*1.25;
    VERTEX = start+vec3(jaw,0.);
}
void fragment(){
    float recoil = smoothstep(2.08,2.15,time)*(1.-smoothstep(2.15,2.34,time));
    float close = (1.-reveal)+exitForm;
    float mandible = smoothstep(-13.,16.,jaw.y);
    float angle = mix(.29,-.42,mandible)*close - mix(.11,-.035,mandible)*recoil;
    angle += mix(.018,.137,mandible);
    angle *= smoothstep(-26.,27.,jaw.x);
    vec2 v = mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*jaw;
    float mane = smoothstep(16.,150.,-v.x);
    v.y += mane*(4.1*sin(v.x*.049+time*9.+v.y*.03)+2.3*sin(v.y*.088+time*13.));
    vec2 at = pivot+v/sheet;
    vec4 texel = texture(art,at);
    float alpha = texel.a*reveal*(1.-exitForm);
    float edge = at.x+.046*sin(at.y*30.+time*8.)+.024*sin(at.y*55.-time*13.);
    alpha *= smoothstep(.05,.30,edge);
    if(near_side){
        // Carry the chin and lower mane across the rear leg, leaving the
        // reaching hands in the open mouth. Soften only the contact band.
        float lip = 6.+smoothstep(27.,89.,v.y)*39.;
        alpha *= 1.-smoothstep(lip-18.,lip+20.,v.x);
    }
    if(alpha<.005)discard;
    float heat = smoothstep(.5,.94,time)*(1.-smoothstep(1.63,1.99,time));
    float light = .89+.036*sin(time*14.+mane*3.)+.045*mane+.056*heat;
    vec3 color = texel.rgb*vec3(1.06,.94,.81)*light;
    color += vec3(.13,.065,.017)*mane*smoothstep(.16,.85,texel.r);
    ALBEDO = transported(color*alpha);
    ALPHA = alpha;
}
