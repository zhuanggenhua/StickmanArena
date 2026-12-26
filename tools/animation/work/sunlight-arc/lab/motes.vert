uniform float lens;
uniform vec3 reframe;
uniform vec4 anchors,socket,timing,enabledFx;
uniform vec3 tuning;
varying vec2 corner;
varying vec3 energy;
varying vec2 kind;

float rnd(float x){
  vec3 q=fract((x+.524)*vec3(.1031,.11369,.13787));
  q+=dot(q,q.yzx+31.3);
  return fract((q.x+q.y)*q.z);
}
float life(float t){return smoothstep(0.,.14,t)*(1.-smoothstep(.53,1.,t));}
void main(){
  float id=position.z;
  float a=rnd(id+3.),b=rnd(id+429.),c=rnd(id+2483.),d=rnd(id+908.);
  float f=timing.x,t=timing.y,age=timing.z;
  vec2 foot=anchors.xy/lens,hit=anchors.zw/lens;
  vec2 blade=socket.zw/lens;
  vec3 center=vec3(foot,0.);
  float v=0.,len=1.,w=1.,shape=0.,blur=0.;
  vec2 axis=vec2(.0,-1.);
  vec3 hue=mix(vec3(1.,.48,.07),vec3(1.,.91,.52),b);
  if(id<540.){
    // Gold flecks ride rising currents. Heads travel with their own
    // followers before bending toward the blade, at different depths.
    float group=floor(id/24.);
    float index=mod(id,24.);
    float seed=rnd(group+851.);
    float depthBand=rnd(group+127.);
    float lane=mod(group*7.,19.);
    float drift=fract(seed*13.71+t*(.235+.097*depthBand));
    float tail=index*.0055+index*.003*a;
    float u=drift-tail;
    float span=(lane-9.)*70.+(seed-.5)*41.;
    float lock=smoothstep(25.,72.,f);
    float pull=smoothstep(.36,1.,u)*(.55+.45*lock);
    vec2 start=foot+vec2(span,-6.-123.*seed);
    vec2 goal=mix(socket.xy/lens,blade,.28+.69*depthBand);
    float turn=seed*6.283+u*8.;
    center.xy=mix(start,goal,pull);
    center.y-=u*(284.+133.*seed)*(1.-pull);
    center.x+=sin(turn)*(31.+34.*depthBand)*(1.-pull);
    center.xy+=(vec2(c,b)-.5)*(4.+index*1.28);
    center.z=(depthBand-.48)*341.*(1.-pull);
    float envelope=smoothstep(16.+seed*12.,42.,f)*(1.-smoothstep(74.,80.,f));
    float fade=smoothstep(.0,.14,u)*(1.-smoothstep(.85,1.,drift));
    v=enabledFx.x*envelope*fade;
    float guard=max(smoothstep(39.,97.,abs(center.x-foot.x)),smoothstep(52.,124.,abs(center.y-foot.y+148.)));
    v*=mix(.28,1.,guard);
    if(index<.5){
      shape=3.;
      w=len=15.+28.*depthBand*depthBand;
      v*=.96+.42*sin(t*4.+turn);
      hue=vec3(1.,.77,.24);
    }else{
      w=1.24+1.72*a;
      len=w*1.34;
      v*=(.58+.46*b)*(1.-.019*index);
    }
  }else if(id<744.){
    float u=fract(a+t*(1.12+.64*d));
    float theta=c*6.28318+u*3.25+t*2.4;
    float r=(34.+107.*b)*(1.24-u);
    center=vec3(mix(foot,blade,u)+vec2(r*cos(theta),-u*u*51.),sin(theta)*r);
    float h=smoothstep(26.,59.,f)*(1.-smoothstep(70.,79.,f));
    v=enabledFx.x*h*life(u)*(.18+.34*b);
    axis=normalize(vec2(-sin(theta)*r*.012,-1.));
    w=.76+1.1*d;len=w+6.*u*b;
  }else if(id<856.){
    float u=fract(a+t*(1.5+1.6*b));
    float turn=6.28318*c;
    vec2 line=hit+vec2((timing.w-1.)*496.-u*530.,-13.);
    float r=(68.+49.*b)*smoothstep(.0,.57,u*timing.w);
    center=vec3(line+vec2(0.,r*cos(turn)),sin(turn)*r);
    axis=vec2(1.,0.);
    w=.7+1.6*d;len=10.+38.*a*a;
    v=.56*enabledFx.y*life(u)*smoothstep(89.,92.,f)*(1.-smoothstep(14.,18.,age));
    if(f<89.){
      float rise=clamp((f-80.)/8.,0.,1.);
      axis=vec2(cos(turn),sin(turn));
      center=vec3(foot+vec2(104.+59.*rise,-106.)+axis*(46.+u*(161.+150.*d)),0.);
      v=enabledFx.y*life(u)*smoothstep(79.,83.,f)*(.27+.41*d);
      w=.6+1.64*b;
      len=3.+u*u*(9.+49.*a);
    }
  }else if(id<1140.){
    // Debris is launched in world space. Aerial sparks rise above a much
    // shorter, gravity-driven shower kicked up from the paving stones.
    float dt=max(0.,age-1.-d*8.)/60.;
    float theta=c*6.28318;
    bool loft=id>=1024.;
    float speed=loft?178.+339.*b:255.+661.*b;
    float up=loft?387.+824.*a:139.+459.*a;
    vec3 velocity=vec3(speed*cos(theta),-up,speed*sin(theta));
    float g=loft?214.:717.;
    center=vec3(hit.x,foot.y-8.-(loft?81.:0.),0.)+velocity*dt;
    center.y+=g*dt*dt;
    velocity.y+=2.*g*dt;
    float u=dt/(loft?1.28:.71);
    w=1.82+4.13*a*a;
    axis=normalize(vec2(velocity.x,velocity.y+.21*velocity.z));
    len=w+(.58+.42*d)*(loft?22.:33.)*(1.-min(1.,u));
    v=enabledFx.z*life(u)*(1.-smoothstep(foot.y-7.,foot.y+2.,center.y))*(.56+.58*b);
    if(d>.8){shape=1.;w*=2.35;len=w*1.46;}
    if(!loft&&d<.22){shape=2.;w*=1.7;len=w*1.67;axis=vec2(cos(7.*t+a),sin(7.*t+a));}
  }else if(id<2180.){
    // Three depth bands arrive from the edges at staggered times. The
    // final bend meets the blade while the feet remain a world anchor.
    float u=fract(a+t*(.30+.17*d));
    float theta=6.28318*b;
    float span=530.+d*490.;
    vec3 start=vec3(foot+vec2(cos(theta)*span,-160.+sin(theta)*span*.62),490.*(c-.45));
    vec3 end=vec3(mix(socket.xy/lens,blade,.24+.73*c),0.);
    float pull=u*u*(1.45-.45*u);
    vec2 bend=vec2(-sin(theta),cos(theta))*(50.+d*140.);
    center=mix(start,end,pull);
    center.xy+=bend*sin(3.14159*u);
    vec2 tangent=(end.xy-start.xy)*(2.9*u-1.35*u*u)+bend*3.14159*cos(3.14159*u);
    axis=normalize(tangent);
    float env=smoothstep(18.,39.,f)*(1.-smoothstep(74.,80.,f));
    v=enabledFx.x*env*smoothstep(.0,.16,u)*(1.-smoothstep(.8,1.,u));
    // Short, directional flecks. Defocused disks belong only to the burst.
    v*=(.54+.76*d)*(.78+.22*sin(5.*t+theta));
    w=1.45+2.1*c*c;
    len=w+(3.+8.*d)*u*u;
    if(d>.87){
      shape=3.;
      w=len=10.+27.*c*c;
      axis=vec2(0.,-1.);
      hue=vec3(1.,.81,.19);
      v*=mix(.25,1.,smoothstep(37.,90.,abs(center.x-foot.x)));
    }
  }else{
    // A second shower continuously peels off the expanding sphere.
    float u=fract(a+t*(.52+.42*d));
    float theta=6.28318*b+t*.28;
    float r=(82.+420.*u)*(1.2-.48*c);
    vec3 ray=vec3(cos(theta),sin(theta),c-.5);
    center=vec3(hit-vec2(0.,76.*smoothstep(20.,48.,age)),0.)+ray*r;
    center.y+=u*u*128.;
    v=enabledFx.z*smoothstep(15.,23.,age)*(1.-smoothstep(45.,67.,age))*life(u)*1.65;
    axis=normalize(ray.xy+vec2(0.,u*.42));
    w=1.5+4.*d;len=w+12.*(1.-u);
    if(c>.89){blur=1.;len=w=5.+14.*d;v*=.36;}
    else if(d>.82){shape=1.;len=w*2.25;w*=1.9;}
  }
  float perspective=1300./(1300.-center.z);
  vec2 screen=(center.xy-foot)*perspective+foot;
  corner=uv;
  screen+=(axis*len*uv.y+vec2(-axis.y,axis.x)*w*uv.x)*perspective;
  screen=(screen*lens-vec2(640.,360.))*reframe.x+vec2(640.,360.)+reframe.yz;
  kind=vec2(shape,blur);
  energy=hue*v*tuning.x*tuning.z*(1.-smoothstep(150.,181.,f));
  gl_Position=vec4(screen*vec2(2./1280.,-2./720.)+vec2(-1.,1.),0.,1.);
}
