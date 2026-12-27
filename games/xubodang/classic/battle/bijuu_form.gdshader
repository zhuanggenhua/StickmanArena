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
    float heat = smoothstep(.5,.94,time)*(1.-smoothstep(1.63,1.99,time));
    float light = .89+.036*sin(time*14.+mane*3.)+.045*mane+.056*heat;
    vec3 color = texel.rgb*vec3(1.06,.94,.81)*light;
    color += vec3(.13,.065,.017)*mane*smoothstep(.16,.85,texel.r);
    if(near_side){
        // A continuous translucent cheek passes over the still-animated figure.
        // Two flame fronts meet at the jaw hinge, then peel away on release.
        float flow=sin(jaw.y*.065-time*9.+jaw.x*.036);
        float curl=sin(jaw.x*.11+time*6.+jaw.y*.034);
        float reach=1.-smoothstep(18.,58.,abs(jaw.y-19.));
        float tip=56.+flow*5.+curl*3.+.15*max(jaw.y,0.)+reach*28.;
        float field=1.-smoothstep(tip-27.,tip+8.,jaw.x);
        field*=smoothstep(-93.,-41.,jaw.x)*(1.-smoothstep(110.,138.,jaw.y));
        field*=smoothstep(-91.,-43.,jaw.y);
        float wrap=smoothstep(0.,.65,reveal)*(1.-smoothstep(.0,.8,exitForm));
        float sweep=smoothstep(-26.,12.,abs(jaw.y-14.)-82.*(1.-wrap)+flow*4.+17.);
        float veil=field*wrap*sweep;
        float streak=pow(max(0.,sin(jaw.y*.12+flow*1.45-jaw.x*.094+time*4.)),5.);
        vec3 gold=mix(vec3(1.,.54,.09),vec3(1.17,1.,.53),.55+.14*flow+.28*streak);
        float coat=veil*(.68+.08*streak+.19*reach*smoothstep(15.,45.,jaw.x));
        alpha*=1.-smoothstep(-35.,20.,jaw.x);
        alpha*=1.-.27*veil;
        float composite=alpha+coat*(1.-alpha);
        color=(color*alpha+gold*coat*(1.-alpha))/max(.001,composite);
        alpha=composite;
    }
    if(alpha<.005)discard;
    ALBEDO = transported(color*alpha);
    ALPHA = alpha;
}
