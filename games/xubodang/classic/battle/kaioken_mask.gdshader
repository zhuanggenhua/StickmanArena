// Explicit 2x2 mip reduction of the live costume alpha, matching generateMipmap.
shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D source : filter_nearest, repeat_disable;
void fragment(){
 vec2 texel=1.0/vec2(textureSize(source,0));
 float alpha=0.0;
 for(int y=-1;y<=1;y+=2)for(int x=-1;x<=1;x+=2){
  alpha+=texture(source,UV+vec2(float(x),float(y))*texel*0.5).a;
 }
 COLOR=vec4(1.0,1.0,1.0,alpha*0.25);
}
