// Three independent radiance channels, integrated in battle world space:
// hot column, moving gold sheath and the advancing compression wave.
uniform sampler2D grains;
uniform bool study;
uniform vec3 eye;
uniform float clock;
uniform float power,height;
uniform vec2 span;
uniform vec2 channels;
varying vec3 pos;

float grain(vec2 p){
  return texture2D(grains,(floor(p)+smoothstep(0.,1.,fract(p))+.5)/256.,-6.).r;
}
float g(float d){return exp(-d*d);}
void main(){
  // In the orthographic studies eye holds the common viewing axis.
  vec3 rd=normalize(study?-eye:pos-eye);
  float size=max(.001,power);
  vec2 center=vec2(height,0.);
  float seed=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.00584))));
  float radialSpeed=max(.001,length(rd.yz));
  // Skip empty space before the circular cross section. Limit by the
  // rear and front planes, also for an axial diagnostic view.
  float along=dot(center-pos.yz,rd.yz)/(radialSpeed*radialSpeed);
  float enter=max(.0,along-1.46*size/radialSpeed);
  float leave=along+1.46*size/radialSpeed;
  if(abs(rd.x)>.0001){
    vec2 limits=(span-pos.x)/rd.x;
    enter=max(enter,min(limits.x,limits.y));
    leave=min(leave,max(limits.x,limits.y));
  }
  float stepSize=max(.0,leave-enter)/28.;
  vec3 light=vec3(0.);
  for(int i=0;i<28;i++){
    vec3 p=pos+rd*(enter+(float(i)+seed)*stepSize);
    if(p.y<.01)continue;
    vec2 yz=(p.yz-center)/size;
    float r=length(yz);
    if(r>1.45)continue;
    float d=(span.y-p.x)/size;
    float tail=(p.x-span.x)/size;
    float phi=atan(yz.y,yz.x+.00001);
    float scroll=p.x*1.68-clock*8.;
    float wind=grain(vec2(scroll,phi*9.));
    float filaments=grain(vec2(scroll*1.47,phi*31.+.81*wind));
    float flicker=grain(vec2(phi*5.3-clock*.84,d*2.7-clock*2.2));
    // A rounded nose of finite depth. Front and sides have one radius,
    // independent of the camera position or the sword's tip.
    float reach=length(vec2(r,max(0.,.56-d)));
    float intake=smoothstep(.05,.46,tail);
    float core=1.-smoothstep(.255,.566,reach+.052*(wind-.5));
    float sleeve=g((reach-.585-.065*(wind-.5))/.104);
    float line=g((reach-.715-.076*(wind-.5))/.046)*pow(filaments,3.);
    light.r+=intake*(core*(.9+.15*wind)+.29*sleeve*pow(filaments,4.));
    light.g+=intake*(sleeve*(.24+wind*.78)+line*3.6);
    // The head compresses into a shallow bow. Its outer edge flares
    // sideways in separate arcs. A thin wake follows the pressure ridge.
    float arc=d-.42*r*r-.071*(flicker-.5);
    float gate=smoothstep(.48,.8,r)*(1.-smoothstep(.99,1.23,r));
    float shock=gate*(g(arc/.065)+.17*g(arc/.19));
    float lip=g((r-.96-.14*(d-.48)-.052*(flicker-.5))/.04)*g((d-.5)/.19);
    float wake=g((arc-.39)/.055)*g((r-.85)/.37);
    light.b+=(shock*1.45+lip*1.99+wake*.26)*(.25+1.42*flicker)*smoothstep(.0,.1,tail);
  }
  light*=stepSize/size;
  light*=vec3(channels.x,channels.x,channels.y);
  // Soft compression avoids prematurely clipping long axial sightlines.
  light=1.-exp(-light*vec3(1.58,1.45,1.99));
  if(study)light=vec3(max(max(light.r,light.g*.65),light.b));
  gl_FragColor=vec4(light,1.);
}

