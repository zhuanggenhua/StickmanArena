// Original exposureFS in court UV space. Pivot is projected from the caster's feet.
shader_type canvas_item;
render_mode unshaded,blend_premul_alpha;
uniform float flash=0.0;
uniform vec2 pivot;
void fragment(){
 vec2 screen=UV*2.0-1.0;
 vec2 d=screen-pivot;
 float energy=flash*(0.27+0.35*exp(-dot(d,d)*0.94));
 COLOR=vec4(1.0,0.26,0.215,0.61)*energy;
}
