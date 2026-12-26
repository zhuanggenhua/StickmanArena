shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D scene_depth : hint_depth_texture,repeat_disable,filter_nearest;
uniform vec3 world_origin;
uniform vec3 axis_x=vec3(1,0,0);
uniform vec3 axis_y=vec3(0,1,0);
uniform vec3 axis_z=vec3(0,0,1);
uniform float pixel_size=0.012;
uniform vec3 origin;
uniform vec3 livePalm;
uniform vec3 aim[3];
uniform vec3 boxLo;
uniform vec3 boxHi;
uniform float clock;
uniform float charge;
uniform float castPower;
uniform float fade;
uniform float pulseAge[3];
uniform float launchAge[3];
uniform vec4 dust[24];
uniform vec4 dustForm[24];
vec3 to_source(vec3 world){
 vec3 p=world-world_origin;
 return vec3(dot(p,axis_x),-dot(p,axis_y),dot(p,axis_z))/pixel_size+vec3(245,318,0);
}
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
      float h(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
      float noise(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1)),f.x),f.y),f.z);}
      vec2 hitbox(vec3 ro,vec3 rd){vec3 a=(boxLo-ro)/rd,b=(boxHi-ro)/rd,lo=min(a,b),hi=max(a,b);return vec2(max(max(lo.x,lo.y),lo.z),min(min(hi.x,hi.y),hi.z));}
      float env(float a){return smoothstep(0.,.018,a)*(1.-smoothstep(.035,.23,a))*step(0.,a);}
      vec4 field(vec3 p,float stepSize){
        float d=0.;vec3 material=vec3(0);float emission=0.;
        // Lit matter: rolling disconnected clumps, broad lower faces and torn edges.
        for(int i=0;i<24;i++){
          if(dust[i].w<.001)continue;
          vec3 q=(p-dust[i].xyz)/dustForm[i].xyz;float r=dot(q,q);
          if(r>1.5)continue;
          float n=noise(p*.052+vec3(float(i)*3.1,-clock*.24,clock*.11));
          float rho=(1.-smoothstep(.56,1.13,r+(n-.5)*.77))*dust[i].w;
          float lit=clamp(.63-q.y*.19-q.z*.11+noise(p*.025)*.15,.25,.9);
          vec3 col=mix(vec3(.17,.135,.115),vec3(.36,.30,.238),smoothstep(.39,.46,lit));
          col=mix(col,vec3(.62,.52,.39),smoothstep(.69,.76,lit));
          // Brief warm reflected light. Soil stays below the HDR bloom threshold.
          float flash=0.;for(int j=0;j<3;j++)flash=max(flash,env(pulseAge[j]));
          col+=vec3(.19,.10,.018)*flash*max(0.,1.-r);
          material+=col*rho;d+=rho;
        }
        if(d>0.)material/=d;
        for(int i=0;i<3;i++){
          float a=pulseAge[i],l=launchAge[i];
          if(l<0.||a>.44)continue;
          vec3 axis=normalize(aim[i]-origin),up=vec3(0,1,0),side=normalize(cross(axis,up));
          up=normalize(cross(side,axis));
          float transit=clamp(l/max(.025,l-a),0.,1.);
          vec3 center=mix(origin,aim[i],transit)+axis*max(0.,a)*63.;
          vec3 v=p-center;float along=dot(v,axis),y=dot(v,up),z=dot(v,side);
          float size=mix(19.,137.,sqrt(transit))*(1.+max(0.,a)*1.0);
          vec2 q=vec2(y,z)/vec2(size,size*.82);
          // A warped pressure membrane, open in broad sectors. No filled box or beam.
          float square=pow(pow(abs(q.x),4.)+pow(abs(q.y),4.),.25);
          float angle=atan(q.y,q.x);
          float ripple=sin(y*.045+z*.026-clock*16.)*22.+sin(z*.08-y*.02)*12.;
          float folded=along-ripple-square*square*18.+y*.18;
          float sheet=exp(-folded*folded/(46.+stepSize*stepSize*.12));
          sheet+=exp(-pow((folded+29.+y*.10)/10.,2.))*.65;
          sheet+=exp(-pow((folded-23.-y*.13)/7.,2.))*.40;
          float edge=exp(-pow((square-.88)/.12,2.));
          float split=.5+.5*sin(angle*5.4+float(i)*2.+square*3.);
          float holes=smoothstep(.26,.60,noise(vec3(y*.029,z*.036,float(i)*4.7+max(0.,a)*.7)));
          float ribs=pow(max(0.,sin(y*.058-z*.031+square*5.)),8.);
          float interior=ribs*(1.-smoothstep(.52,.96,square))*holes;
          float e=sheet*(edge*holes*smoothstep(.32,.69,split)*.075+interior);
          float life=a<0.?smoothstep(0.,.018,l):env(a);
          e*=life*(1.-smoothstep(.0,.23,max(0.,a))*.45);
          emission+=e*3.1;
          if(a>=0.){
            // The flash fans out at the floor. Broad torn pressure channels
            // descend along the attack axis while the ground ring outruns them.
            vec3 impact=p-aim[i];
            float height=max(0.,-impact.y);
            float peak=env(a);
            float spread=smoothstep(0.,.085,a);
            float horizontal=length(impact.xz/vec2(1.,.76));
            float axisHeight=-dot(impact,axis);
            vec3 axisDelta=impact+axis*axisHeight;
            float crossAxis=length(axisDelta);
            float flareScale=(55.+spread*46.)*(.72+.29*sin(height*.026+1.));
            float flare=exp(-pow(crossAxis/flareScale,2.)*2.14-height/(76.+spread*34.));
            float slashes=pow(.5+.5*sin(dot(impact,side)*.19+dot(impact,up)*.11-float(i)*2.1),8.);
            float breakup=smoothstep(.28,.73,noise(impact*.022+vec3(float(i)*4.7,-a*2.,.0)));
            float body=exp(-pow(axisHeight/72.,2.));
            float upper=exp(-pow((axisHeight-34.)/(88.+spread*38.),2.));
            float firstFlash=1.-smoothstep(.037,.092,a);
            emission+=peak*flare*(body*(.29+firstFlash*.83)+slashes*breakup*upper*3.4);
            float rimRadius=27.+a*712.;
            float rim=exp(-pow((horizontal-rimRadius)/(6.+a*28.),2.))*exp(-height/(7.+a*20.));
            emission+=rim*breakup*peak*2.7;
          }
          // Detached torn air streaks establish the direction of the impulse.
          // Their short tails move across the span; there is no occupied beam body.
          vec3 travel=p-origin;float x=dot(travel,axis),yy=dot(travel,up),zz=dot(travel,side);
          float distanceToAim=length(aim[i]-origin),fraction=clamp(x/distanceToAim,0.,1.);
          for(int j=0;j<6;j++){
            float id=float(j),head=min(distanceToAim+52.,max(0.,l-id*.004)*6200.);
            float tail=head-(56.+id*15.);
            float window=smoothstep(tail,tail+22.,x)*(1.-smoothstep(head-15.,head,x));
            float angle=id*2.399+float(i)*.71;
            float spread=mix(8.,78.,pow(fraction,.8));
            float curve=sin(fraction*5.+id)*fraction*(1.-fraction)*35.;
            vec2 delta=vec2(yy,zz)-vec2(cos(angle),sin(angle))*spread-vec2(curve,curve*.44);
            float streak=exp(-dot(delta,delta)/11.)*window;
            emission+=streak*1.65*(1.-smoothstep(.03,.17,max(0.,a)))*smoothstep(0.,.015,l);
          }
        }
        vec3 palm=p-livePalm;float rp=length(palm/vec3(13,15,12));
        float core=exp(-rp*rp*2.4)*(charge*.99+castPower*3.4);
        emission+=core;
        // The pressure is an emitting transparent material; dust has real extinction.
        vec3 glow=mix(vec3(1.,.39,.067),vec3(1.,.88,.46),clamp(emission*.40+.14,0.,1.))*emission;
        float extinction=d*.036+emission*.024;
        return vec4(material*d*.036+glow*.065,extinction);
      }
      vec4 shade(vec2 uv,mat4 inverseVP,vec3 worldEye){
        vec4 farP=inverseVP*vec4(uv*2.0-1.0,CLIP_SPACE_FAR,1.0);
        vec3 eye=to_source(worldEye),ray=normalize(to_source(farP.xyz/farP.w)-eye);
        vec2 bounds=hitbox(eye,ray);
        float start=max(0.0,bounds.x),finish=bounds.y;
        float depth=texture(scene_depth,uv).r;
        if(depth>0.000001){
          float ndc=depth;if(CLIP_SPACE_FAR<0.0)ndc=depth*2.0-1.0;
          vec4 world=inverseVP*vec4(uv*2.0-1.0,ndc,1.0);
          finish=min(finish,dot(to_source(world.xyz/world.w)-eye,ray));
        }
        if(finish<=start)discard;
        float stepSize=(finish-start)/72.;vec4 sum=vec4(0);
        for(int i=0;i<72;i++){
          vec3 p=eye+ray*(start+(float(i)+.5)*stepSize);
          vec4 f=field(p,stepSize);float alpha=1.-exp(-f.a*stepSize);
          vec3 col=f.rgb/max(f.a,.00001);
          sum.rgb+=(1.-sum.a)*col*alpha;sum.a+=(1.-sum.a)*alpha;
          if(sum.a>.99)break;
        }
        if(sum.a<.001)discard;return sum*fade;
      }
void fragment(){vec4 color=shade(SCREEN_UV,INV_VIEW_MATRIX*INV_PROJECTION_MATRIX,INV_VIEW_MATRIX[3].xyz);ALBEDO=transported(color.rgb);ALPHA=color.a;}
