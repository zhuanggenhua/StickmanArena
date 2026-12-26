// Original WebGL sourceBloom. RGBE keeps its HDR pyramid in Compatibility RGBA8.
shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform int pass_index;
uniform bool direct_scene=false;
uniform sampler2D source : filter_nearest,repeat_disable;
uniform sampler2D detail : filter_nearest,repeat_disable;
uniform sampler2D high_scene : filter_linear,repeat_disable;
uniform sampler2D low_scene : filter_linear,repeat_disable;
uniform float radius;
vec3 decode(vec4 c){return c.a==0.0?vec3(0.0):c.rgb*exp2(round(c.a*255.0)-128.0);}
vec4 encode(vec3 c){
 float peak=max(c.r,max(c.g,c.b));
 if(peak<=0.0)return vec4(0.0);
 float exponent=ceil(log2(peak));
 return vec4(c/exp2(exponent),(exponent+128.0)/255.0);
}
vec3 read_hdr(sampler2D image,vec2 uv){
 ivec2 size=textureSize(image,0);vec2 p=uv*vec2(size)-0.5;
 ivec2 at=ivec2(floor(p)),last=size-ivec2(1);vec2 f=fract(p);
 vec3 a=decode(texelFetch(image,clamp(at,ivec2(0),last),0));
 vec3 b=decode(texelFetch(image,clamp(at+ivec2(1,0),ivec2(0),last),0));
 vec3 c=decode(texelFetch(image,clamp(at+ivec2(0,1),ivec2(0),last),0));
 vec3 d=decode(texelFetch(image,clamp(at+ivec2(1),ivec2(0),last),0));
 return mix(mix(a,b,f.x),mix(c,d,f.x),f.y);
}
vec3 scene(vec2 uv){
 vec3 high=texture(high_scene,uv).rgb,low=texture(low_scene,uv).rgb;
 return mix(high*2.0,low*32.0,step(vec3(0.98),high));
}
vec3 median(vec3 a,vec3 b,vec3 c){return clamp(a,min(b,c),max(b,c));}
float brightest(vec3 c){return max(c.r,max(c.g,c.b));}
vec3 linearize(vec3 c){return max(c,0.0)*(0.012522878+c*(0.682171111+0.305306011*c));}
void fragment(){
 vec2 uv=UV,texel=1.0/vec2(textureSize(source,0));vec3 color=vec3(0.0);
 if(pass_index==0){
  texel=1.0/vec2(textureSize(high_scene,0));
  vec2 p=uv-0.5*texel,dx=vec2(texel.x,0.0),dy=vec2(0.0,texel.y);
  vec3 lateral=median(scene(p),scene(p+dx),scene(p-dx));
  vec3 light=linearize(median(lateral,scene(p+dy),scene(p-dy)));
  const float threshold=1.24,knee=0.62;
  float level=brightest(light),bend=clamp(level-threshold+knee,0.0,2.0*knee);
  color=light*max(bend*bend/(4.0*knee),level-threshold)/max(level,0.0001);
 }else if(pass_index<3){
  float total=0.0;
  for(int y=-1;y<=1;y+=2)for(int x=-1;x<=1;x+=2){
   vec3 light=read_hdr(source,uv+texel*vec2(float(x),float(y)));
   float weight=pass_index==1?1.0/(1.0+brightest(light)):1.0;
   color+=light*weight;total+=weight;
  }
  color/=total;
 }else{
  vec3 glow=vec3(0.0);
  for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
   glow+=read_hdr(source,uv+vec2(float(x),float(y))*texel*radius)*float((2-abs(x))*(2-abs(y)));
  }
  glow/=16.0;
  color=pass_index==3?read_hdr(detail,uv)+glow:pow(clamp(linearize(scene(uv))+0.5*glow,0.0,1.0),vec3(1.0/2.4))*1.055-0.055;
 }
 COLOR=pass_index==4&&direct_scene?vec4(clamp(scene(uv),vec3(0),vec3(1)),1):pass_index==4?vec4(max(color,0.0),1.0):encode(max(color,0.0));
}
