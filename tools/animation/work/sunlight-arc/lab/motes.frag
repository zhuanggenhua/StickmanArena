varying vec2 corner;
varying vec3 energy;
varying vec2 kind;

void main(){
  vec2 p=abs(corner);
  float d=length(p);
  if(kind.x>2.5){
    float core=exp(-182.*d*d);
    float halo=.49*exp(-22.*d*d)+.18*exp(-6.4*d*d);
    float gleam=.19*exp(-2220.*p.y*p.y-3.6*p.x*p.x);
    gl_FragColor=vec4(energy*(core*1.55+halo+gleam)+energy.r*core*vec3(.13,.32,.62),1.);
    return;
  }
  float weight=exp(-8.1*d*d)+.16*exp(-3.*d*d);
  weight=mix(weight,(1.-smoothstep(.44,.94,d))*.74,kind.y);
  if(kind.x>.5){
    weight=exp(-21.*d*d)*1.47+.25*exp(-3.9*d*d);
    weight+=(1.-smoothstep(.016,.106,min(p.x,p.y)))*(1.-smoothstep(.0,.93,d))*.81;
  }
  if(kind.x>1.5)weight=(1.-smoothstep(.48,.61,p.x*.82+p.y))*(corner.x>.0?.91:.27);
  gl_FragColor=vec4(energy*weight,1.);
}
