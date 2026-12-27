shader_type canvas_item;
render_mode unshaded;

    #define CLASSIC
    
    uniform sampler2D stageTex:hint_screen_texture,filter_linear,repeat_disable;
uniform sampler2D realmTex:filter_linear,repeat_disable;
    uniform float boundary;
uniform float clock;
uniform float flip;
uniform float origin;
uniform float foreground;
    vec2 source_uv(vec2 pos){return vec2(pos.x,1.0-pos.y);}
    float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
    float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
    float fb(vec2 p){
      mat2 m=mat2(vec2(1.57,-1.19),vec2(1.19,1.57));
      float a=.55*noise(p);p=m*p+9.17;a+=.27*noise(p);p=m*p+4.81;a+=.135*noise(p);p=m*p-7.42;return a+.055*noise(p);
    }
    float arrival(vec2 p){
      vec2 q=p-vec2(origin,314.);
      vec2 ground=vec2(q.x,q.y*mix(3.12,2.92,smoothstep(-8.,18.,q.y)));
      float bearing=atan(ground.y,ground.x);
      float arena=length(ground)+8.*sin(bearing*5.+.9)+7.*sin(bearing*9.-.45);
      float sky=469.+max(0.,175.-p.y)*1.51+.20*abs(q.x)+16.*sin(p.x*.015)+9.*cos(p.y*.027+p.x*.009);
      return mix(arena,sky,1.-smoothstep(137.,213.,p.y));
    }
    void fragment(){
      vec2 sz=vec2(960.,400.),uv=vec2(UV.x,1.0-UV.y);
      vec2 screen=vec2(uv.x,1.-uv.y)*sz;
      vec2 p=vec2(mix(screen.x,960.-screen.x,flip),screen.y);
      vec2 q=p-vec2(origin,314.);
      #ifdef CLASSIC
      float radius=-42.+boundary*990.;
      float d=arrival(p);
      float front=radius-d;
      vec2 plane=vec2(q.x,q.y*3.02);
      float nearSide=smoothstep(-.52,.69,dot(plane,vec2(-.62,.79))/max(1.,length(plane)));
      float surge=smoothstep(.018,.106,boundary)*(1.-smoothstep(.58,.79,boundary));
      float lead=13.+76.*smoothstep(.015,.32,boundary);
      float edge=smoothstep(-133.,-28.,front)*(1.-smoothstep(57.,111.,front));
      vec2 flow=p*vec2(.019,.013)+vec2(0,clock*2.18);
      float eddy=fb(flow*.61+vec2(2.8*noise(flow*.48),-.30*clock));
      float small=fb(flow*1.74+vec2(eddy*2.35,clock*.1));
      float fuel=smoothstep(.29,.83,.62*eddy+.38*small);
      float edgeDist=front+(.20+fuel)*30.*(eddy-.43);
      float revealed=smoothstep(-4.,5.,edgeDist);
      vec2 shift=vec2((small-.5)*7.,(eddy-.46)*11.)*edge/sz;
      vec2 stUV=clamp(uv+shift,0.,1.);
      vec3 old=texture(stageTex,source_uv(stUV)).rgb;
      vec3 realm=texture(realmTex,source_uv(clamp(uv+shift*.61,0.,1.))).rgb;
      vec3 base=mix(old,realm,revealed);
      // Each rising flame samples a lower piece of the racing ground front.
      // Crests are disconnected hot tongues with rolling dark gaps between them.
      float tongue=0.,filament=0.,coldVapor=0.,coldCore=0.;
      float flameHeight=17.+69.*smoothstep(.17,.79,eddy)+15.*noise(vec2(p.x*.018,clock*.64));
      float draft=(p.x<origin?-.21:.21)+.11*sin(p.x*.024+clock*2.);
      float prev=front+(small-.48)*24.+(eddy-.51)*26.;
      if(abs(front)<390.)for(int j=0;j<12;j++){
        float u=(float(j)+1.)/12.;
        float h=u*flameHeight;
        vec2 foot=p+vec2(h*(draft+(small-.5)*.46)+sin(u*4.8+eddy*7.)*5.*u,h);
        float traced=radius-arrival(foot)+(small-.48)*(24.+24.*u)+(eddy-.51)*26.;
        float separation=prev*traced<=0.?0.:min(abs(prev),abs(traced));
        float filamentWidth=(7.+12.*fuel)*(1.-.49*u);
        float ribbon=exp(-separation/filamentWidth);
        vec2 streak=vec2(foot.x*.034+eddy*1.28,p.y*.016+clock*2.14+u*.9);
        float eddies=.60*noise(streak)+.27*noise(streak*2.4+small)+.13*eddy;
        float seam=.49*small+.36*eddies+.15*eddy;
        float lace=smoothstep(.24+.33*u,.58+.22*u,seam);
        float s=ribbon*lace*(1.-.32*u);
        tongue=max(tongue,s);
        filament=max(filament,exp(-separation/(2.8+2.5*fuel))*smoothstep(.38+.24*u,.70+.08*u,seam)*(1.-.69*u));
        // Cyan pressure rises out of the near part of the sheet. Its foot
        // overtakes the moving hot boundary; the far flame still stands behind.
        float ca=prev+lead,cb=traced+lead;
        float off=ca*cb<=0.?0.:min(abs(ca),abs(cb));
        float vapor=exp(-off/(26.+25.*fuel))*(1.-smoothstep(.55,1.26,u));
        coldVapor=max(coldVapor,vapor*smoothstep(.18+.29*u,.64+.12*u,seam));
        coldCore=max(coldCore,exp(-off/(12.+12.*fuel))*(1.-smoothstep(.11,.65,u))*(.68+.32*seam));
        prev=traced;
      }
      float glow=exp(-abs(front)/(12.+48.*fuel));
      float ignite=smoothstep(.005,.08,boundary)*(1.-smoothstep(.90,1.,boundary));
      float hotSide=1.-.36*nearSide*surge;
      tongue*=ignite*hotSide;filament*=ignite*hotSide;glow*=ignite*hotSide;
      base*=1.-.14*glow;
      base=mix(base,vec3(.67,.115,.028),glow*.33);
      base=mix(base,mix(vec3(.97,.22,.031),vec3(1.,.76,.27),fuel),clamp(tongue*1.62,0.,1.));
      base+=vec3(.57,.25,.050)*glow*.55+vec3(1.,.70,.25)*filament*.75;
      float reach=surge*(.10+.90*nearSide)*(1.-smoothstep(150.,275.,abs(q.y)));
      float skyHalo=exp(-abs(front+lead)/(44.+26.*fuel))*reach;
      base=mix(base,vec3(.105,.50,.87),skyHalo*.47);
      base=mix(base,mix(vec3(.21,.72,1.),vec3(.68,.98,1.),small),clamp(1.29*coldVapor*reach,0.,1.));
      base=mix(base,vec3(.99,1.,1.),smoothstep(.17,.81,coldCore*reach));
      base+=vec3(.13,.26,.31)*skyHalo;
      #else
      // A travelling ignition on the floor feeds two plumes at different depths.
      float b=boundary;
      float travel=abs(q.x);
      float edge=1040.*b-18.-travel;
      float life=smoothstep(0.,.07,b)*(1.-smoothstep(.71,.999,b));
      float height=314.-p.y;
      vec2 wind=vec2(p.x-.18*height*sign(q.x),p.y+clock*135.);
      float roll=fb(wind*vec2(.008,.006));
      float crease=fb(wind*vec2(.023,.012)+vec2(roll*3.7,roll*2.3));
      float grain=fb(wind*.043+vec2(crease*2.8,roll*3.));
      float density=.55*roll+.32*crease+.13*grain;
      float curl=(density-.50)*206.;
      float burn=smoothstep(-83.,50.,edge+curl)*life;
      float up=max(0.,height);
      float blue=1.-smoothstep(-130.,110.,q.x+145.-b*720.+curl*1.4);
      float swell=47.+b*355.+blue*79.;
      float plume=smoothstep(-110.,70.,swell*(.58+density*.69)-up+curl*1.8);
      float behind=burn*plume*(.55+.55*smoothstep(.23,.7,density));
      vec2 wobble=vec2(crease-.5,roll-.5)*burn*plume*12./sz;
      vec3 old=texture(stageTex,source_uv(clamp(uv+wobble,0.,1.))).rgb;
      vec3 realm=texture(realmTex,source_uv(clamp(uv+wobble*.4,0.,1.))).rgb;
      float dissolve=smoothstep(.55,.835,b-.00014*up-.00009*travel+.00055*curl);
      float dusk=smoothstep(0.,.18,b);
      float sheet=exp(-abs(height-37.+curl*.47)/(18.+b*52.));
      float heat=burn*sheet*(.36+.53*smoothstep(.24,.69,density));
      #ifndef WASH
      // Advect a rolling crest along the arena arrival surface. A pixel
      // behind the crest belongs to the domain, even while the sky is intact.
      float radius=b*990.-42.;
      float lead=radius-arrival(p);
      float dist=lead+curl*.34;
      float gate=smoothstep(.035,.115,b)*(1.-smoothstep(.886,.999,b));
      float core=exp(-abs(dist)/(4.+10.*density));
      float wall=0.;
      float coolSide=1.-smoothstep(-85.,175.,q.x+55.-b*440.+curl);
      float lift=(58.+b*146.)*(.15+1.64*density)*smoothstep(.036,.2,b);
      float previous=dist;
      for(int k=0;k<8;k++){
        float h=(float(k)+1.)*.125;
        vec2 root=p+vec2((crease-.5)*h*66.,h*lift);
        float delta=radius-arrival(root)+curl*(.28+.51*h);
        float span=previous*delta<0.?0.:min(abs(previous),abs(delta));
        float wisps=smoothstep(.22+.24*h,.49+.24*h,crease*.44+grain*.27+roll*.29);
        wall=max(wall,exp(-span/(13.+density*22.))*wisps*(1.-smoothstep(.32,1.,h)));
        previous=delta;
      }
      float froth=smoothstep(.21,.72,density);
      float halo=exp(-abs(dist)/78.);
      behind=gate*wall*(.69+.64*froth);
      blue=mix(coolSide,1.,smoothstep(-12.,50.,q.y)*.78);
      heat=gate*((.16+.44*froth)*core+.054*halo+.13*wall*froth);
      sheet=core;
      burn=gate*max(wall,halo);
      vec2 drift=vec2(crease-.5,roll-.5)*burn*13./sz;
      old=texture(stageTex,source_uv(clamp(uv+drift,0.,1.))).rgb;
      realm=texture(realmTex,source_uv(clamp(uv+drift*.4,0.,1.))).rgb;
      dissolve=smoothstep(-13.,21.,dist);
      dusk*=.54;
      #endif
      vec3 base=mix(old*mix(vec3(1),vec3(.12,.14,.25),dusk),realm,dissolve);
      vec3 warm=mix(vec3(.56,.065,.012),vec3(1.18,.60,.19),smoothstep(.25,.72,density));
      vec3 cool=mix(vec3(.026,.17,.55),vec3(.34,.95,1.17),smoothstep(.23,.71,density));
      vec3 fire=mix(warm,cool,blue);
      base=mix(base,fire,clamp(behind*.82,0.,1.));
      base+=heat*(fire*.7+vec3(1.65,1.44,1.23))+behind*fire*.09;
      if(foreground>.5){
        // Near plume crosses the feet, leaving the upper silhouettes legible.
        float skirt=1.-smoothstep(-13.,74.,height-9.*b-curl*.34);
        float foam=burn*skirt*smoothstep(.06,.28,b);
        float glint=exp(-abs(height+18.+curl*.09)/3.)*foam;
        #ifndef WASH
        foam=burn*(1.-smoothstep(-12.,69.,height-curl*.24))*.55;
        glint=core*foam;
        #endif
        vec3 lit=texture(stageTex,source_uv(uv)).rgb;
        base=mix(lit,fire,foam*.43)+foam*vec3(.65,.68,.72)*(.24+sheet)+glint*.38;
      }
      #endif
      COLOR=vec4(base,1.);
    }
