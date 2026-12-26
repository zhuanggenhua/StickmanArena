shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float phase;
uniform float brightness = 1.0;
uniform vec3 actor_normal = vec3(0.,0.,1.);
uniform bool rear = false;
varying vec3 entry;
varying vec3 eye;
varying float floor_mesh;
varying float trail;

float hash(vec3 p) {
 p = fract(p * vec3(.1031,.1030,.0973));
 p += dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
float field(vec3 p) {
 vec3 i=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 vec3 x=vec3(1.,0.,0.), y=x.zxy, z=x.yzx;
 return mix(mix(mix(hash(i),hash(i+x),f.x),mix(hash(i+y),hash(i+x+y),f.x),f.y),
            mix(mix(hash(i+z),hash(i+x+z),f.x),mix(hash(i+y+z),hash(i+x+y+z),f.x),f.y),f.z);
}
void vertex(){
 trail=0.;
 if(COLOR.r<.9){
  float life=fract(phase*(3.0+COLOR.b*2.0)+COLOR.g);
  trail=sin(life*3.141593);
  VERTEX=VERTEX*(.24+life*.83)+vec3(0.,.85+.26*life,0.);
 }
 entry=VERTEX;
 eye=inverse(MODELVIEW_MATRIX)[3].xyz;
 floor_mesh=float(length(VERTEX.y)<0.001 && abs(NORMAL.y)>0.99);
}
void fragment(){
 float t=phase*123.;
 float power=smoothstep(40.,51.,t)*(1.-smoothstep(92.,110.,t));
 if(power<=0.)discard;
 float pulse=exp(-pow(abs(t-52.)*.12,2.));
 if(COLOR.r<.9){
  ALBEDO=vec3(.28,.91,1.);
  ALPHA=power*trail*trail*(1.-UV.y)*.95;
 }else if(floor_mesh>.5){
  vec2 uv=(UV-.5)*2.;
  ALBEDO=vec3(.03,.47,1.);
  ALPHA=exp(-5.*dot(uv,uv))*.28*power;
 }else{
  // Trace the same world-space density on both sides of the actor.
  vec3 ray=normalize(entry-eye);
  vec3 origin=entry+vec3(0.,1.1,0.);
  float split=-dot(origin,actor_normal)/min(-.001,dot(ray,actor_normal));
  float step_len=.093;
  vec3 p=origin+ray*(split+(rear?1.:-1.)*step_len*.5);
  float density=0.;
  float heat=0.;
  float seconds=t/60.;
  for(int j=0;j<12;j++){
   vec3 q=p-vec3(0.,.81+.055*sin(19.*seconds),0.);
   q.xz*=1./(.77+.14*pulse+.06*sin(27.*seconds));
   q.y*=1.27;
   float r=length(q);
   if(r<1.25 && p.y>.04){
    vec3 flow=p*vec3(4.3,3.2,4.3)-vec3(0.,seconds*6.2,0.);
    flow.xz+=.42*sin(flow.y+vec2(1.,3.)+p.zx*4.+seconds*3.);
    float n=field(flow);
    n+=.48*field(flow*2.33+vec3(0.,-seconds*3.,0.)+n*1.6);
    n+=.27*(field(flow*5.1+vec3(n,n*2.,0.))-.5);
    float body=(1.-smoothstep(.36,1.13,r+(.76-n)*.88))*(1.-smoothstep(1.61,2.06,p.y));
    float w=body*smoothstep(.06,.51,p.y)*smoothstep(.23,.94,n);
    w*=rear?1.0:(.90-.59*smoothstep(1.,1.44,p.y));
    density+=w*step_len;
    heat+=w*w*step_len;
   }
   p+=ray*(rear?step_len:-step_len);
  }
  float k=(rear?5.2:2.65)*power;
  ALBEDO=mix(vec3(.01,.30,1.),vec3(.07,.88,1.),smoothstep(.035,.36,heat+.18*density));
  ALPHA=1.-exp(-density*k);
 }
 ALBEDO *= brightness;
}
