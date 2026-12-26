shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_add,depth_test_disabled;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 lineEnds;
uniform vec4 events;
uniform vec4 layers=vec4(1,1,1,0);
varying mat4 clip_to_source;
void vertex(){
 clip_to_source=inverse(PROJECTION_MATRIX*MODELVIEW_MATRIX);
 POSITION=vec4(UV*vec2(2.,-2.)+vec2(-1.,1.),0.,1.);
}
vec2 source_pixel(vec2 screen){
 vec2 ndc=screen*2.-1.;
 vec4 a=clip_to_source*vec4(ndc,-1.,1.),b=clip_to_source*vec4(ndc,1.,1.);
 vec3 near=a.xyz/a.w,far=b.xyz/b.w;
 return mix(near,far,(1.-near.z)/(far.z-near.z)).xy;
}
    float hash(vec2 p){vec3 v=fract(p.xyx*.1031);v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);}
    float n(vec2 p){
      vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
      return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
    }
    float fb(vec2 p){return .56*n(p)+.28*n(2.11*p+9.)+.16*n(4.23*p-12.);}
    float gauss(float x){return exp(-x*x);}
    vec3 gold(float x){return vec3(1.,.41,.025)*x+vec3(.46,.76,.08)*x*x+vec3(.2,.26,.88)*smoothstep(.84,1.54,x);}
    void fragment(){
      vec2 p=source_pixel(SCREEN_UV);
      float t=events.x,a=t-1.32,age=t-events.y,hit=events.z;
      vec2 root=lineEnds.xy,end=lineEnds.zw,q=p-root,d=p-end;
      float power=smoothstep(.30,1.31,t)*(1.-smoothstep(.06,.42,a));
      float open=smoothstep(-.015,.068,a)*(1.-smoothstep(.08,.42,age));
      float surge=smoothstep(0.,.046,age)*(1.-smoothstep(.18,mix(1.36,.61,events.w),age))*hit;
      float dim=smoothstep(.26,1.06,t)*(1.-smoothstep(.31,1.47,age));
      
      vec3 fx=vec3(0);
      float fire=fb(vec2((q.x+q.y*.24)*.042,q.y*.014+t*3.5));
      float floorLight=length(vec2(q.x+40.,(q.y-64.)*4.5));
      float pool=gauss(floorLight/115.)*(.2+fire)*power;
      float haze=fb(vec2(q.x*.023,q.y*.011+t*2.3)+fire*1.9);
      float lift=1.-smoothstep(6.,72.+62.*haze,67.-q.y);
      float foot=gauss((q.x+37.)/85.)*lift*(1.-smoothstep(63.,78.,q.y))*smoothstep(.3,.81,haze);
      pool+=power*foot*.96;
      vec2 sword=vec2(35.,a<0.?-21.:-14.);
      float u=clamp(dot(q,sword)/dot(sword,sword),0.,1.);
      float blade=length(q-u*sword);
      float focus=power*(1.-smoothstep(0.,.14,a));
      fx+=layers.x*gold(focus*(.48*gauss(blade/38.)+1.56*gauss(blade/(2.+5.*power))));
      vec2 tip=q-sword;
      fx+=layers.x*gold(focus*focus*(gauss(tip.y/1.45)*gauss(tip.x/83.)+.44*gauss(length(tip)/23.)));
      if(open>0.&&layers.y>0.){
        float x=q.x,dist=end.x-root.x,ratio=clamp(x/dist,0.,1.);
        float front=min(dist,35.+a*1320.);
        float tail=dist*smoothstep(.13,.45,age);
        float along=x-920.*a;
        float axis=q.y-mix(-14.*smoothstep(0.,35.,x),end.y-root.y,ratio);
        float flow=fb(vec2(along*.009,axis*.064+a*1.8));
        float folds=fb(vec2(along*.021,axis*.13+flow*2.8));
        float width=(7.+clamp(x*.202,0.,mix(86.,25.,1.-hit)))*(.73+.36*flow)*(.75+.25*open);
        float boundary=abs(axis+4.*(flow-.5))-width*(.71+folds*.46);
        float nose=front-x-abs(axis)*(.5+.75*flow)-axis*axis/(width+24.)+32.*(folds-.52);
        float reach=smoothstep(tail-8.,tail+14.,x)*smoothstep(-4.,22.,nose);
        float tipGlow=gauss(nose/21.)*gauss(axis/(width+11.))*smoothstep(0.,30.,x);
        float seam=(.32+.68*smoothstep(.19,.72,folds))*gauss(boundary/19.);
        float waves=.44*gauss(boundary/15.)+.25*gauss(boundary/41.);
        float body=1.-smoothstep(-4.,4.,boundary);
        float striae=smoothstep(.5,.84,folds)*gauss((boundary-12.)/19.);
        fx+=gold(open*(reach*(waves*.69+body*(.74+.76*flow)+striae*.92+seam*.34)+tipGlow*.78));
        float rays=fb(vec2(atan(q.y-2.,q.x-24.)*10.,length(q)*.002-a*4.));
        fx+=gold(open*gauss(length(q)/143.)*smoothstep(.54,.88,rays)*.78);
        fx+=gold(open*gauss(length(q-vec2(27.,-11.))/46.)*1.5);
        
      }
      if(surge>0.&&layers.z>0.){
        float block=events.w;
        vec2 r=d/vec2(mix(1.,.27,block),mix(1.,.44,block));
        float up=-r.y;
        float rise=smoothstep(-.01,.32,age);
        float f=fb(vec2(r.x*.023,r.y*.011+age*4.));
        float g=fb(vec2(r.x*.068+f*2.,r.y*.024+age*8.));
        float wake=(.52*f+.48*g);
        float plume=abs(r.x+12.*(f-.5))-(15.+62.*gauss((up-16.)/118.)+max(0.,up)*.05)*rise*(.23+1.24*wake);
        float column=(1.-smoothstep(-6.,9.,plume))+.55*gauss(plume/40.);
        float height=smoothstep(-70.,-48.,up)*(1.-smoothstep(45.+rise*280.,90.+rise*350.,up));
        float radial=length(r);
        float streak=fb(vec2(atan(r.y,r.x)*10.,radial*.004-age*3.));
        float shock=smoothstep(0.,.074,age)*(1.-smoothstep(.10,.32,age));
        float blast=gauss(radial/(.1+(120.+150.*streak)*smoothstep(-.035,.14,age)))*(1.-smoothstep(.07,.38,age));
        float flash=shock*(.44+gauss(d.y/114.)*.62+.23*smoothstep(.46,.72,streak));
        fx+=gold(flash*(1.-block)*(.54+.53*gauss(d.x/326.)));
        float ground=gauss(length(vec2(r.x,(r.y-50.)*4.))/152.)*rise;
        float skirt=gauss((abs(r.x)-(.45+wake)*145.*rise)/42.)*gauss((r.y-25.)/56.);
        float ember=smoothstep(.33,.72,wake)*gauss(length(r*vec2(.66,1.))/155.);
        float flame=height*column*(.32+.76*wake)+ember*.65+skirt*.44;
        flame*=1.-smoothstep(54.,81.,r.y);
        float guard=gauss(r.x/79.)*gauss(r.y/93.)*(.45+streak);
        fx+=gold(surge*mix(blast*1.6+flame,guard*1.38+blast*.4,block));
        // Turn up the plume in depth. Its ribbons open and separate as the core cools.
        for(int i=0;i<3;i++){
          float v=fract(age*.99+float(i)/3.);
          float radius=(62.+125.*v)*rise;
          float spin=age*3.+float(i)*2.1;
          vec2 h=r-vec2(0.,18.-v*221.);
          float tilt=.22*sin(spin);
          h.y=(h.y+h.x*tilt)*2.62;
          float angle=atan(h.y,h.x);
          float edge=length(h)-radius+24.*(wake-.5)+6.*sin(4.*angle+spin);
          float wisps=smoothstep(.21,.67,f+.22*sin(3.*angle-spin));
          float cloud=fb(h*.048+vec2(3.*angle,age*7.));
          float glow=gauss(edge/(1.4+16.*cloud*cloud))+.35*gauss(edge/19.);
          glow*=smoothstep(.2,.55,cloud+.18*sin(angle*5.+age*7.));
          fx+=vec3(1.,.90,.67)*surge*rise*glow*wisps*1.75*sin(3.14159*v)*(1.-block);
        }
      }
      ALBEDO=transported(clamp(fx,vec3(0),vec3(1)));ALPHA=1.0;
    }