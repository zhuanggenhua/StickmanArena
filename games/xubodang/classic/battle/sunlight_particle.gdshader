shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform vec4 tintOverride=vec4(1,.83,.22,.58);
uniform vec4 material;
uniform vec2 variation;
  float hash(vec2 p){
    vec3 q=fract(vec3(p.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
  }
  float noise(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
               mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
  }
  vec3 palette(float heat){
    vec3 deep=vec3(.39,.085,.052), orange=vec3(1.0,.39,.064);
    vec3 yellow=vec3(1.0,.81,.27), white=vec3(1.0,.984,.86);
    vec3 rgb=mix(deep,orange,smoothstep(.04,.33,heat));
    rgb=mix(rgb,yellow,smoothstep(.35,.69,heat));
    return mix(rgb,white,smoothstep(.73,.95,heat));
  }
  float edge(float distance){
    float aa=max(.008,fwidth(distance)*.7);
    return 1.0-smoothstep(-aa,aa,distance);
  }
  void fragment(){
    float opacity=material.x, life=material.y, type=material.z, heat=material.w;
    vec2 p=UV*2.0-1.0;
    float alpha;
    if(type<.5){
      // A stretched hot grain, tapering at both ends and thinning with age.
      float width=(1.0-abs(p.x))*(.62+p.x*.33);
      alpha=edge(max(abs(p.y)-width,abs(p.x)-.98));
      heat+=max(0.0,p.x)*.15;
    }else if(type<1.5){
      // Compressed plasma in each carrier sprite; the front cap is the brightest.
      float distance=length(p*vec2(1.08,1.22))-.87;
      float detail=noise(p*5.5+vec2(variation.x*19.0,life*.55));
      alpha=edge(distance+(detail-.55)*.19);
      heat+=.51*(1.0-length(p-vec2(.21,.02)))-.16*detail;
    }else if(type<2.5){
      // A strip particle with a lit edge and a cooler underside. Erosion follows its UV.
      float bend=p.x*p.x*.36+p.x*.08;
      float tear=noise(vec2(p.x*10.0,variation.x*25.0));
      float width=pow(max(0.0,1.0-abs(p.x)),.62)*(.71+.23*tear);
      float cross=(p.y-bend)/max(width,.01);
      float dissolve=smoothstep(.40,1.0,life);
      float distance=max(abs(p.x)-.985,abs(p.y-bend)-width+(tear-.45)*.26+dissolve*.51);
      alpha=edge(distance);
      heat*=1.0-smoothstep(-.32,.46,cross);
      heat+=.16*tear;
    }else if(type<3.5){
      float radius=length(p);
      alpha=(1.0-smoothstep(.03,1.0,radius))*(1.0-radius*.54);
    }else{
      // Velocity-aligned splash particle. The wide root stays inside the
      // incandescent nucleus while the tip grows outward and then tears away.
      float along=(p.x+1.0)*.5;
      float width=pow(max(0.0,1.0-along),1.12);
      alpha=edge(max(abs(p.y)-width,abs(p.x)-.995));
    }
    alpha*=opacity;
    if(alpha<.003)discard;
    vec3 rgb=palette(heat);
    if(type>3.5){
      float along=(p.x+1.0)*.5;
      float inside=1.0-abs(p.y)/max(.001,pow(1.0-along,1.12));
      rgb=mix(vec3(1.,.84,.075),vec3(1.,1.,.94),smoothstep(.08,.60,inside));
    }
    rgb=mix(rgb,tintOverride.rgb,tintOverride.a);
    ALBEDO=transported(rgb*alpha*variation.y);ALPHA=alpha;
  }