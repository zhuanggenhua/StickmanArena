// Pixel coordinates are in the clean battle viewport, positive y down.
// Optical density is accumulated before the final highlight rolloff.
uniform float lens;
uniform bool study;
uniform bool valuesOnly,groundOn,recoilOn;
uniform float feed,blastEnd;
uniform vec4 floorPath;
uniform sampler2D beamMap;
uniform vec3 reframe;
uniform sampler2D silhouette;
uniform sampler2D court;
uniform sampler2D grains;
uniform vec4 socket;    // near hand, blade tip
uniform vec4 anchors;   // supporting floor position, actual contact
uniform vec4 timing;    // tick, seconds, elapsed ticks since impact, flight
uniform vec4 enabledFx;
uniform vec3 tuning;
varying vec2 st;
const vec2 size=vec2(1280.,720.);
const vec3 copper=vec3(1.16,.19,.008);
const vec3 gold=vec3(1.14,.55,.018);
const vec3 sun=vec3(1.08,.83,.197);
const vec3 white=vec3(1.,.987,.865);
const float PI=3.14159265;
float sq(float x){return x*x;}
float bell(float v){return exp(-v*v);}
float s(float a,float b,float x){return smoothstep(a,b,x);}
float windowed(float x,float a,float b,float c,float d){return s(a,b,x)*(1.-s(c,d,x));}
float tex(vec2 pt){
  vec2 f=fract(pt);
  return texture2D(grains,(floor(pt)+f*f*(3.-2.*f)+.5)/256.,-9.).r;
}
float fbm(vec2 p){
  mat2 turn=mat2(.82,1.84,-1.84,.82);
  float a=tex(p)*.54;
  p=turn*p+17.; a+=.27*tex(p);
  p=turn*p+47.; a+=.13*tex(p);
  return a+.06*tex(turn*p-11.);
}
vec2 rot(vec2 p,float a){
  float c=cos(a),u=sin(a);
  return vec2(c*p.x-u*p.y,u*p.x+c*p.y);
}
float star(vec2 q,float angle,float len){
  vec2 p=abs(rot(q,angle));
  vec2 t=clamp(1.-p/vec2(len,len*.69),0.,1.);
  t*=t;
  return t.x*exp(-p.y/(.5+5.*t.x*t.x))+t.y*exp(-p.x/(.5+4.*t.y*t.y));
}
vec3 groundLight(vec2 p,float r,float t,float power){
  float radius=length(p);
  float drift=fbm(p*.021+vec2(1.1,t*2.8));
  float rim=radius-r+(drift-.5)*r*.25;
  float grit=tex(p*.11+vec2(11.,t*4.));
  vec3 pool=gold*bell(radius/r)*(.11+drift*.48);
  pool+=sun*(.9*bell(rim/3.)+.33*bell(rim/12.))*s(.27,.74,drift+.13*grit);
  pool+=copper*bell(rim/35.)*.65*drift;
  return pool*power;
}
// The reflection is a thin pool viewed obliquely. The outer streamlines
// leave in different directions, then tip back in toward the blade.
vec3 gather(vec2 p,vec2 foot,vec2 tip,float t,float f){
  vec2 q=p-foot;
  float h=-q.y;
  float rise=windowed(f,19.,48.,74.,80.);
  vec3 luminous=vec3(0.);
  float base=windowed(f,15.,40.,77.,95.);
  vec2 uv=q*vec2(1.,4.55);
  if(abs(q.y)<134.) {
    luminous+=groundLight(uv,57.+74.*rise,t,base*.46);
    float push=s(48.,67.,f);
    float r=length(uv);
    float pulse=bell((r-45.-214.*push+(tex(uv*.045)-.5)*12.)/7.);
    luminous+=.26*sun*pulse*windowed(f,49.,57.,60.,68.)*tex(uv*.033+t*1.5);
  }
  if(rise<=0.||h< -42.||abs(q.x)>365.)return luminous;
  float u=clamp(h/390.,0.,1.);
  float nearBody=1.-windowed(q.x,-109.,-41.,46.,108.)*windowed(h,8.,65.,206.,265.);
  float air=.18*rise*windowed(h,-42.,20.,338.,515.)*mix(.075,1.,nearBody);
  float bend=sin(u*4.45-1.25)+.27*sin(t*3.);
  float x=q.x-(tip.x-foot.x)*u*.54;
  vec2 stream=vec2((abs(x)+45.*bend-39.*u)*.046,(h-270.*t)*.008);
  float fog=fbm(stream*.42+vec2(5.*sign(x),0.));
  float fibers=fbm(stream*vec2(3.2,1.4)+8.*fog);
  float torch=pow(max(0.,fog+.56*fibers-.37),3.)*bell((abs(x)-69.)/101.);
  luminous+=air*(copper*torch*1.32+gold*torch*fibers*1.39+vec3(.38,.20,.052)*bell(x/176.)*.26);
  for(int j=0;j<5;j++){
    float n=float(j);
    float az=n*2.39+1.45*t+u*(1.2+mod(n,3.)*.42);
    float r=(94.+42.*sin(n*31.))*(1.-.5*u)+42.*sin(4.2*u+n*1.7);
    float v=(h+24.*sin(az))/(250.+100.*cos(n*53.));
    float d=x-r*cos(az)-sin(v*2.1)*34.*cos(n);
    float loose=abs(fract(t*.96+sin(n*14.)-v*.49)-.5)*2.;
    float pen=windowed(v,-.1,.22,.71,1.17)*loose*loose;
    luminous+=air*pen*(sun*bell(d/(.59+1.24*pen))*.83+gold*bell(d/5.)*.25);
  }
  return luminous;
}
vec3 edgeLight(vec2 p,vec2 hand,vec2 tip,float t,float f){
  vec2 a=normalize(tip-hand),q=p-hand;
  float v=dot(q,a);
  float d=abs(dot(q,vec2(-a.y,a.x)));
  float slash=windowed(f,72.,78.,80.,84.);
  float charge=windowed(f,15.,32.,73.,87.);
  float high=charge*windowed(f,22.,57.,74.,80.);
  float tail=windowed(f,76.,80.,108.,146.);
  float len=length(tip-hand)+high*12.+slash*42.*(1.-s(77.,80.,f));
  float light=max(charge,.69*tail);
  float contour=windowed(v,11.,20.,len-12.,len+2.);
  float w=(3.4+2.4*high+slash*5.)*(1.-.94*s(len-21.,len+2.,v));
  float core=1.-s(w-.85,w+1.,d);
  float jitter=tex(vec2(d*.13,v*.035-t*8.));
  vec3 lith=white*core*5.2+gold*(1.35+.44*jitter)*bell(d/(w*2.21+1.));
  lith+=copper*bell(d/(15.+high*15.))*.56;
  lith+=gold*bell(d/63.)*high*.205;
  vec3 col=lith*contour*light;
  float glint=bell((f-65.)/2.27)+bell((f-78.)/1.46);
  vec2 joint=q-a*38.;
  col+=glint*(white*4.1*star(joint,.35+.14*sin(f*.5),185.)+
    vec3(.54,.81,.98)*bell(length(joint)/47.)*1.25);
  col+=sun*star(p-tip,.3,68.)*light*.68;
  // The tip turns through the arc first. Wrap the trail in polar coordinates
  // so it shortens at the handle and follows the rotating blade.
  if(f>=75.&&f<85.){
    vec2 pivot=anchors.xy/lens+vec2(42.,-148.);
    float radius=length(p-pivot);
    float head=atan(tip.y-pivot.y,tip.x-pivot.x);
    float phi=atan(p.y-pivot.y,p.x-pivot.x);
    float arc=mod(head-phi+6.283185,6.283185);
    float cover=windowed(f,75.,78.7,80.,85.)*(1.-s(.1,2.08,arc))*s(.0,.13,arc);
    float off=radius-(281.-arc*34.+sin(5.*arc)*4.);
    float noise=fbm(vec2(radius*.096,phi*2.8-t*7.));
    float body=bell((off+35.)/48.)*(.16+noise*noise);
    col+=cover*(gold*body*1.58+sun*bell(off/6.)*1.8+white*bell(off/1.8)*2.3+
      copper*bell((off+18.)/79.)*.5+sun*bell((off+19.)/2.3)*noise);
  }
  return col;
}
// Ground rupture precedes the last flash. Each bank has a different
// ballistic envelope, with a thin hot rim on its leading edge.
vec3 spray(vec2 p,float age,float t){
  float side=sign(p.x);
  float x=abs(p.x);
  float dt=max(0.,age-3.-side*1.2);
  float k=1.-exp(-dt*.068);
  float extent=k*(side>0.?377.:285.);
  float u=clamp(x/max(1.,extent),0.,1.);
  if(x>extent+140.||dt<.01)return vec3(0.);
  vec2 field=vec2(x*.023-dt*.19,p.y*.029+dt*.08);
  field.x+=2.1*side+sin(field.y+u*.7);
  float fold=fbm(field);
  float chop=fbm(field*2.8+fold*2.5);
  float splash=s(.0,.22,k)*(1.-s(21.,54.,dt));
  float head=u*u*(.4+.9*fold+.42*chop);
  float high=(side>0.?132.:107.)*splash*(.13+.87*head);
  float d=p.y+high+32.*(fold-.48);
  float y=d/(13.+high*.81);
  float mask=s(-.3,.08,y)*(1.-s(.37,1.5,y));
  float fringe=1.-s(-28.,79.,x-extent-95.*(chop-.5)+p.y*-.52);
  mask*=fringe*s(21.,86.,x)*(1.-s(-6.,30.,p.y));
  vec3 col=vec3(.27,.32,.38)*(.2+.68*chop)*mask;
  col+=sun*(bell(y*7.)*1.75+bell(y*3.)*.45)*mask;
  col+=copper*bell(y*1.85)*mask*(.93+.52*fold);
  return col*splash;
}
float blastRadius(float age){
  return 44.+104.*s(16.,35.,age)+56.*s(35.,55.,age);
}
vec2 blastLocal(vec2 d,float age){
  return d+vec2(0.,76.*s(20.,48.,age));
}
// Keep the travelling volume intact, including the far side in isolation.
// In the composite the near lip of the rising fire consumes its white core.
float beamVisibility(vec2 d,float age,float t){
  float lift=s(16.25,18.25,age);
  if(lift<=0.)return 1.;
  vec2 z=blastLocal(d,age);
  float radius=blastRadius(age);
  float span=radius*sqrt(max(0.,1.-sq(z.y/(radius+43.))));
  float billow=fbm(vec2(z.y*.022+t*3.7,z.x*.008-t));
  float edge=z.x+.82*span+(billow-.5)*64.;
  float wall=s(-42.,36.,edge);
  return 1.-lift*wall;
}
// The ignition is local to the impact. The outward rim and its arcs have
// their own life, so they cannot turn into a fixed ring around the travelling wave.
vec3 detonation(vec2 d,float t,float age){
  float rise=windowed(age,16.,24.,44.,59.);
  if(rise<=0.)return vec3(0.);
  vec2 rel=blastLocal(d,age);
  float rad=length(rel);
  vec2 dir=rel/max(rad,1.);
  float radius=blastRadius(age);
  float phi=atan(rel.y,rel.x);
  float streak=fbm(vec2(phi*16.,rad*.014-t*8.));
  float cloud=fbm(dir*5.+vec2(.008*rad-4.*t,t));
  float edge=rad-radius+19.*(cloud-.46)+22.*(streak-.5);
  float burn=1.-s(40.,55.,age);
  float rim=bell(edge/(6.+6.*cloud));
  float disc=(1.-s(-radius*.58,4.,edge))*burn;
  float rays=s(.52,.88,streak)*exp(-abs(edge)*.009);
  vec3 flare=white*(disc*(1.05+2.8*cloud)+rim*2.1)+gold*(rays*2.1+rim);
  flare+=copper*bell(edge/63.)*(.7+cloud*1.7)+gold*bell(rad/292.)*.48;

  // Short wedges keep a distinct white face, gold edge and dark gap.
  // They open with the flash, then thin out while the sphere is still large.
  float shards=windowed(age,16.,18.5,19.5,24.5);
  float sector=phi*2.546479+1.7+.18*sin(phi*4.);
  float lane=floor(sector+.5);
  float seed=tex(vec2(lane*11.,4.));
  shards*=s(.32,.69,seed);
  float u=(rad-radius*.68)/(39.+147.*seed);
  float width=(.055+.24*seed)*(1.-clamp(u,0.,1.));
  float outside=abs(fract(sector+.5)-.5)-width;
  float slash=windowed(u,-.16,.04,.81,1.);
  flare+=shards*slash*(sun*(1.-s(.0,.057,outside))*2.5+white*(1.-s(-.05,.0,outside))*3.4);
  for(int j=0;j<3;j++){
    float id=float(j);
    vec2 plane=rot(rel,(id-1.)*.91+.29*sin(t*5.+id));
    plane.y*=2.8+sin(t*5.+id);
    float orbit=length(plane)-radius*(1.37+.21*id)-10.*sin(6.*phi-19.*t);
    float arc=.57+.43*sin(2.*phi+id*3.+t*9.);
    flare+=arc*(sun*bell(orbit/3.5)*3.3+gold*bell(orbit/16.)*.72);
  }
  flare+=white*star(rel,.13,620.)*2.9*burn;
  return flare*rise;
}
vec3 eruption(vec2 p,float t,float age,vec2 target,vec2 foot){
  vec2 base=vec2(target.x,foot.y);
  vec2 q=p-base;
  vec2 d=p-target;
  float heat=windowed(age,0.,3.,9.,18.);
  float kick=bell((age-2.)/2.18);
  float hot=exp(-length(d)/90.)*(1.7*heat+kick*1.2);
  vec3 col=gold*hot+sun*bell(length(d)/67.)*heat*2.6;
  // First contact compresses the arc against the near edge of the target.
  float punch=windowed(age,0.,.46,1.8,5.6);
  float pocket=d.x+31.-age*10.+d.y*d.y*.0034;
  float fleck=fbm(d*.058+vec2(-age*.32,0.));
  float ridge=bell(pocket/(5.+13.*fleck))*bell(d.y/88.);
  col+=punch*(white*ridge*3.5+gold*bell(pocket/35.)*bell(d.y/93.)*2.);
  float blast=star(d,.49,336.)*3.8+star(d,-.18,200.)*1.9;
  col+=white*blast*kick+sun*bell(length(d)/230.)*kick*.55;
  if(age<.0||age>78.)return vec3(0.);
  vec2 uv=q*vec2(1.,4.55);
  float r=length(uv);
  float wave=1.-exp(-age*.092);
  float pulse=windowed(age,1.,5.,17.,42.);
  float pressure=wave*423.+25.;
  float rough=fbm(uv*.023-t*1.4);
  float ripple=r-pressure+37.*(rough-.5);
  col+=gold*(bell(ripple/7.)*.85+bell(ripple/31.)*.66)*pulse*s(.22,.67,rough);
  // Pressure combs the floor in the direction of the initial blow. A thin
  // flame rim separates from the spreading light pool.
  float shore=tex(vec2(q.x*.062+sin(q.y*.13),q.y*.018+t*2.9));
  float crest=17.+46.*s(.51,.87,shore)+36.*s(.64,.95,rough);
  float shroud=windowed(age,7.,15.,18.,32.)*bell(q.x/234.);
  float band=bell((q.y+crest*.64)/(crest*.84+11.));
  col+=shroud*(copper*1.72+sun*shore*1.43)*band;
  col+=shroud*gold*.55*bell((q.y-22.)/(29.+21.*rough));
  if(abs(q.y)<152.)col+=groundLight(uv,78.+wave*122.,t,windowed(age,1.,7.,25.,62.)*2.5);
  col+=spray(q,age,t);
  // The column breaks into two banks of smoke after the peak. The centre
  // clears first, leaving a cool shadow under the receding hot edge.
  float banks=windowed(age,36.,49.,57.,72.);
  float advance=s(35.,69.,age);
  float bankX=abs(q.x)-mix(103.,415.,advance);
  float y=q.y+28.+94.*advance;
  vec2 drift=vec2(bankX*.014,y*.018+t*1.46);
  float wash=fbm(drift+vec2(sign(q.x)*2.,0.));
  float fray=fbm(drift*2.8+wash*2.);
  float sdf=length(vec2(bankX/(192.+49.*advance),y/110.))+.44*(wash-.5)+.18*(fray-.5);
  float bank=(1.-s(.55,1.24,sdf))*s(36.,121.,abs(q.x))*banks;
  bank*=.82*windowed(q.y,-205.,-88.,-16.,12.)*(.27+.85*fray);
  col+=bank*(vec3(.22,.23,.31)*(.46+.78*wash)+copper*bell((sdf-.79)*13.)*(1.-advance));
  col+=bank*sun*bell((sdf-.7)*39.)*s(.32,.75,fray)*(1.-advance);
  col+=detonation(d,t,age);
  // The sweep collapses into an upward jet at the contact point.
  float lift=windowed(age,14.,18.,43.,blastEnd);
  if(lift<=0.)return col;
  vec2 z=p-base;
  float h=max(0.,-z.y);
  vec2 uvFire=vec2(z.x*.013,z.y*.009+t*3.9);
  float fold=fbm(uvFire);
  float curl=fbm(uvFire*2.9+fold*3.2+vec2(t,t*2.));
  float sprayNoise=fbm(uvFire*7.1+curl*3.);
  float cloud=fold*.48+curl*.37+sprayNoise*.15;
  float spread=54.+136.*exp(-h/124.)+18.*s(160.,340.,h);
  float rim=abs(z.x)/spread-.94*(cloud-.45);
  float smoke=1.-s(.47,1.38,rim);
  float stem=bell(z.x/(19.+18.*curl+.034*h));
  float baseBurst=bell(z.y/79.)*bell(z.x/244.);
  float grain=tex(vec2(z.x*.133,z.y*.008+t*5.));
  float tongues=pow(grain,4.)*bell(z.x/97.);
  vec3 fire=vec3(1.09,.61,.036)*smoke*(.49+cloud*1.75);
  fire+=vec3(1.,1.,.67)*smoke*pow(cloud,4.)*13.;
  fire+=white*stem*(3.2+2.5*cloud)+sun*tongues*1.9;
  fire+=baseBurst*cloud*(sun*2.3+white*cloud*1.32);
  float edge=exp(-abs(rim-.93)*6.)*s(.45,.77,curl);
  fire+=vec3(1.,.75,.18)*edge*1.3;
  float carve=1.-.83*windowed(age,18.,26.,45.,56.)*s(12.,59.,abs(z.x));
  return col+lift*fire*carve*(1.-s(8.,69.,z.y));
}
// A pressure face opens behind the casting stance. The angular pattern
// travels with that face so the tips grow out of it rather than sliding.
vec3 recoil(vec2 p,vec2 foot,float f,vec3 base){
  float u=clamp((f-79.65)/9.15,0.,1.);
  vec2 q=p-foot;
  vec2 d=vec2(100.,-87.)-q;
  float r=max(length(d),.01);
  float a=atan(d.y,d.x);
  float fan=s(-.24,.55,d.x/r)*(1.-s(-23.,6.,q.y));
  float front=364.*(1.-pow(1.-u,2.18));
  float sheet=windowed(u,.01,.16,.32,.78);
  float fracture=fbm(vec2(a*6.7+2.4,u*.65));
  float stria=tex(vec2(a*35.,u*1.1));
  float lobe=tex(vec2(4.3*a+1.,13.));
  float reach=front*(.67+.54*fracture+.17*stria);
  float width=14.+front*(.27-.23*u);
  float b=(r-reach)/width;
  float fleck=fbm(vec2(a*21.,(r-front)*.034));
  float crest=1.-s(.54,1.22,abs(b)+.78*(.49-fleck));
  float gap=s(.22,.55,.62*lobe+.38*fracture+.19*(stria-.5));
  float crack=s(.24,.68,fleck+.17*stria);
  float lip=bell((b+.12)/.32)*crack;
  float spray=windowed(u,.055,.22,.43,.93);
  float spike=tex(vec2(a*14.6+.2,4.+u*.35));
  float outside=(r-reach+width*.7)/max(1.,front);
  float tip=spike*.83+.26*stria;
  float shard=s(.56,.68,tip-.58*max(outside,0.))*windowed(outside,-.25,.04,.63,.85);
  vec3 face=sheet*gap*(white*(crest*crack*1.94+lip*1.39)+gold*(crest*2.74+bell(.5*b)*1.26)+copper*bell(.66*b)*1.67);
  face+=spray*(shard*(white*2.34+sun*1.68)+gold*bell((outside-.2)*2.4)*pow(stria,3.)*.73);
  float inset=r/max(1.,reach);
  float tongue=s(.63,.71,.79*spike+.21*stria-.27*abs(inset-.77));
  float tongueMask=sheet*windowed(inset,.22,.62,1.01,1.24);
  face+=tongueMask*(gold*(1.37*gap+.57)+sun*tongue*3.7);
  face+=sun*bell((u-.135)/.129)*bell(r/84.)*2.4;
  float body=bell(length((q-vec2(24.,-110.))/vec2(69.,78.)));
  float shade=s(.035,.44,dot(base,vec3(.23,.69,.08)));
  face*=fan*(1.-min(1.,body*1.75)*(1.-.26*shade));
  // The low, wider wake stays on the paving and outlives the airborne flash.
  vec2 floorUV=(q-vec2(40.,0.))*vec2(1.,4.7);
  float rr=length(floorUV);
  float sweep=385.*(1.-pow(1.-u,1.74));
  float dust=fbm(vec2((q.x+sweep)*.029,q.y*.079+u*2.9));
  float lipX=rr-sweep+43.*(dust-.5);
  float gust=bell(lipX/13.)*s(.27,.67,dust);
  float trail=bell((lipX+34.)/60.)*bell((q.y+5.)/23.);
  float roll=bell((q.x+sweep-46.)/75.)*bell((q.y+12.)/(9.+28.*dust))*s(.25,.8,dust);
  float drag=windowed(u,.05,.22,.62,1.)*(1.-s(34.,120.,q.x));
  vec3 wake=sun*gust*2.2+gold*trail*(.44+1.3*dust)+vec3(1.4,.94,.46)*roll;
  return face+drag*wake;
}
void main(){
  if(study){gl_FragColor=vec4(texture2D(beamMap,st).rgb,1.);return;}
  vec2 screen=vec2(st.x,1.-st.y)*size;
  vec2 pixel=(screen-size*.5-reframe.yz)/reframe.x+size*.5;
  vec2 sampleUV=vec2(pixel.x/size.x,1.-pixel.y/size.y);
  vec2 p=pixel/lens;
  vec3 base=texture2D(court,sampleUV).rgb;
  float f=timing.x,t=mix(f/60.,timing.y,.43),age=timing.z;
  vec2 hand=socket.xy/lens,tip=socket.zw/lens,foot=anchors.xy/lens,target=anchors.zw/lens;
  // Preserve the arena plate and identical framing with the layers off.
  if(f<14.||f>=182.||(!recoilOn&&all(equal(enabledFx,vec4(0.))))){
    gl_FragColor=vec4(base,1.);
    return;
  }
  vec3 glow=vec3(0.);
  if(enabledFx.x>.5){
    if(f<95.){
      glow+=gather(p,foot,tip,t,f);
      glow+=gold*bell((f-50.)/3.9)*bell(length(p-hand)/34.)*.57;
      float arc=windowed(f,75.,78.,80.,84.);
      glow+=arc*(white*1.6*star(p-hand,.24,502.)+gold*bell(length(p-hand)/114.)*.63);
    }
    // The grip and sweep build locally. The reference cuts from a night
    // exterior to a close-up here, with no evidence for a global fade.
    float windup=windowed(f,49.,71.,75.,81.);
    vec2 blade=tip-hand;
    vec2 nearBlade=p-hand-blade*clamp(dot(p-hand,blade)/max(1.,dot(blade,blade)),0.,1.);
    glow+=windup*gold*(.64*bell(length(nearBlade)/58.)+.17*bell(length(nearBlade)/142.));
    glow+=windup*sun*bell(length((p-foot)/vec2(142.,32.)))*.34;
    if(f<86.)glow+=edgeLight(p,hand,tip,t,f)*(1.-s(79.,82.,f));
  }
  if(recoilOn&&f>79.65&&f<88.8)glow+=recoil(p,foot,f,base);
  if(enabledFx.y>.5){
    if(f>80.&&feed>0.){
      vec3 density=texture2D(beamMap,sampleUV).rgb;
      vec3 nearLight=textureLod(beamMap,sampleUV,3.4).rgb;
      vec3 halo=textureLod(beamMap,sampleUV,5.9).rgb;
      float strength=feed*s(80.,82.,f);
      // Soft radial falloff keeps the core readable against the sheath.
      // Only the arc has a sharp pressure peak. No painted screen lines.
      float core=s(.055,.88,density.r);
      vec3 lumen=vec3(5.4,4.86,3.36)*core*core;
      lumen+=vec3(2.18,.92,.021)*density.g*density.g;
      // Derive streak direction from the projected path, modulated by
      // the moving sheath. No streak can extend past the actual volume.
      vec2 axis=normalize(floorPath.zw-floorPath.xy+vec2(.001,0.));
      vec2 uv=vec2(dot(p,axis),dot(p,vec2(-axis.y,axis.x)));
      float flow=tex(vec2(uv.x*.007-t*10.,uv.y*.31));
      float stream=pow(s(.51,.99,flow),3.)*density.g;
      lumen+=vec3(3.8,2.24,.59)*stream*(1.-core);
      lumen+=vec3(1.32,.68,.058)*nearLight.g*.46;
      float rim=s(.12,.88,density.b);
      lumen+=vec3(3.92,2.79,1.23)*rim*rim+gold*(density.b*.66+nearLight.b*.25);
      lumen+=vec3(.85,.55,.067)*dot(halo,vec3(.39,.46,.31));
      float visibility=enabledFx.z>.5?beamVisibility(p-target,age,t):1.;
      glow+=strength*visibility*lumen;
    }
    if(groundOn&&f>=77.&&feed>0.){
      float flare=windowed(f,77.,80.,81.,84.);
      vec2 strike=p-foot-vec2(101.,-22.);
      glow+=flare*(sun*star(strike,.44,294.)*2.1+gold*bell(length(strike)/114.)*1.69);
      // Dust meets the floor under the leading lip. Only reflected light
      // runs out across the arena before the wave hits.
      vec2 origin=floorPath.xy/lens, edge=floorPath.zw/lens;
      float lead=edge.x;
      float floorY=mix(origin.y,edge.y,clamp((p.x-origin.x)/max(1.,lead-origin.x),0.,1.));
      float r=s(80.,82.,f)*feed*(1.-.65*s(12.,22.,age));
      if(f<=80.||f==89.)r=0.;
      float grit=fbm(vec2((p.x-t*310.)*.021,p.y*.079));
      float lit=(1.-s(lead-36.,lead+91.,p.x))*s(origin.x-14.,origin.x+66.,p.x);
      glow+=lit*r*bell((p.y-floorY)/(22.+38.*grit))*(sun*grit+gold*.56);
      glow+=gold*bell(length((p-vec2(lead,floorY))/vec2(77.,53.)))*r*grit*1.93;
      if(f<89.){
        float dust=fbm(vec2((p.x+66.*t)*.033,p.y*.072-t*4.));
        float ground=bell((p.y-floorY+11.)/(9.+23.*dust))*r;
        float rush=tex(vec2(p.x*.008-t*8.,p.y*.49));
        glow+=ground*bell((p.x-lead+99.)/212.)*(sun*rush*rush*2.7+gold*.34);
      }
      glow+=r*bell((p.y-floorY)/12.)*lit*gold*grit*.54;
    }
  }
  if(enabledFx.z>.5&&age>=0.){
    glow+=eruption(p,t,age,target,foot);
    glow+=vec3(1.,.91,.69)*bell((age-2.65)/1.34)*2.7;
    glow+=vec3(1.,.94,.47)*bell((f-109.)/.74)*2.1;
  }
  float point=length((p-target)/vec2(125.,161.));
  float ember=enabledFx.z*windowed(age,4.,13.,33.,67.);
  glow+=copper*ember*bell(point/1.34)*.34;
  // Warm luminous material obscures the underlying surface only where
  // its density is nonzero. The unchanged pixels keep their daylight.
  vec3 energy=max(vec3(0.),glow)*tuning.x;
  float amber=max(0.,energy.r-energy.b*1.55);
  vec3 field=base*exp(-amber*vec3(0.,.15,.97));
  vec3 exposed=1.-(1.-field)*exp(-energy);
  if(enabledFx.z>.5&&age>=0.&&age<15.){
    float imprint=texture2D(silhouette,sampleUV).r;
    vec2 delta=vec2(3.2*lens/size.x,0.);
    float rim=max(0.,imprint-texture2D(silhouette,sampleUV-delta).r);
    vec2 d=p-target;
    float breakup=fbm(d*.046+vec2(-t*2.,t));
    float reach=age*15.-103.+46.*(breakup-.5);
    float front=d.x-reach+.004*d.y*d.y;
    float solid=s(-24.,24.,front)*(1.-s(10.,15.,age));
    float flash=bell((age-3.3)/2.3);
    vec3 gilded=mix(vec3(.94,.49,.025),vec3(1.,.91,.26),flash+.12*base.r);
    float contour=imprint*solid*s(0.,1.2,age)*(.64-.39*flash)*(1.-.7*s(4.,10.,age));
    exposed=mix(exposed,gilded,contour*min(1.,tuning.x));
    float border=rim*(1.-s(1.,6.,age))+imprint*bell(front/14.)*solid;
    exposed=mix(exposed,white,min(1.,border*1.6*tuning.x));
  }
  if(valuesOnly)exposed=vec3(dot(exposed,vec3(.2126,.7152,.0722)));
  gl_FragColor=vec4(exposed,1.);
}
