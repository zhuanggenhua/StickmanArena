// Original ground residue, on the real stage plane.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
uniform sampler3D noiseField : filter_linear, repeat_enable;
uniform float age=0.0;
uniform float strength=0.0;
void fragment(){vec2 uv=UV*2.0-1.0;float n=texture(noiseField,vec3(uv*.6,age*.04)).r;
        float alpha=(1.-smoothstep(.20,.95,length(uv)+(n-.5)*.5))*strength*.20;
        if(alpha<.004)discard;ALBEDO=vec3(.006,.007,.009)*alpha;ALPHA=alpha;}