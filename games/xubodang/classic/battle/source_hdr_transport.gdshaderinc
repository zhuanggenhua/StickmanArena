// Invert Compatibility's cubic sRGB decode + power encode before SDR blending.
// Only used by bracketed offscreen outputs; original material math stays intact.
uniform float output_gain=1.0;
uniform bool encode_output=false;
vec3 transported(vec3 color){
 if(!encode_output)return color;
 color=max(color,0.0)*output_gain;
 vec3 target=pow((color+0.055)/1.055,vec3(2.4));
 vec3 value=max(color,vec3(0.04));
 for(int i=0;i<6;i++){
  vec3 f=value*(0.012522878+value*(0.682171111+0.305306011*value))-target;
  value=max(value-f/(0.012522878+value*(1.364342222+0.915918033*value)),0.0);
 }
 return mix(value,vec3(0.0),lessThanEqual(color,vec3(0.0)));
}
