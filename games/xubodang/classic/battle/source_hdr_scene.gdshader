shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D stage : filter_linear,repeat_disable;
uniform vec3 scene_tint=vec3(1.0);
void fragment(){COLOR=vec4(texture(stage,UV).rgb*scene_tint,1.0);}
