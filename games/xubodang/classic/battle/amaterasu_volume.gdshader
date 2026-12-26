// Generated from uploaded amaterasu/effect-volume.js; retain density/shading.
shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,depth_test_disabled,blend_premul_alpha;
uniform sampler3D noiseField : filter_linear, repeat_enable;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 base;
uniform float pixel_size=0.01208625;
uniform vec4 roots[24];
uniform vec4 forms[24];
uniform float age=0.0;
uniform float strength=0.0;
uniform float erosion=0.0;
uniform float lowProfile=0.0;
void vertex(){POSITION=vec4(VERTEX.xy,1.0,1.0);}
vec2 hitBox(vec3 ro,vec3 rd,vec3 lo,vec3 hi){
        vec3 inv=1./rd,a=(lo-ro)*inv,b=(hi-ro)*inv;
        vec3 near=min(a,b),far=max(a,b);return vec2(max(max(near.x,near.y),near.z),min(min(far.x,far.y),far.z));
      }
      float density(vec3 p){
        p.y=-p.y;
        if(p.y<0.||p.y>205.)return 0.;
        vec3 q=vec3(p.x*.019,p.y*.010-age*.34,p.z*.024);
        float n=texture(noiseField,q).r,detail=texture(noiseField,q*vec3(2.2,.9,2.2)+vec3(.37,.13,.71)).r;
        vec2 xz=p.xz+vec2(detail-.5,n-.5)*vec2(6.,5.);
        // Separate attachment sites; no common floor-level mass or annular wall.
        float field=0.;
        for(int i=0;i<24;i++){
          vec4 root=roots[i],form=forms[i];
          float h=(p.y-form.z)/root.z;if(h<=-.45||h>=1.)continue;
          vec2 curl=vec2(sin(h*7.-age*6.+float(i)*2.3),cos(h*6.-age*4.+float(i)*1.7))*h*(1.-h*.4)*12.;
          vec2 center=root.xy+form.xy*h*h+curl;
          float foot=sqrt(max(0.,1.-pow(min(h,0.)/.45,2.)));
          float radius=root.w*pow(1.-max(0.,h),.67)*foot;
          float radial=length((xz-center)/vec2(1.,.75));
          float jet=1.-radial/max(radius,.1);
          float candidate=jet*form.w;
          if(candidate>0.){
            if(field<=0.)field=candidate;
            else {float h=clamp(.5+.5*(field-candidate)/.20,0.,1.);field=mix(candidate,field,h)+.20*h*(1.-h);}
          }
        }
        if(field<=.001)return 0.;
        float tear=field+(n-.5)*.32+(detail-.5)*.15-.12-erosion*.35;
        float cut=smoothstep(-.08,.12,tear);
        float top=1.-smoothstep(mix(185.,16.,lowProfile),mix(205.,30.,lowProfile),p.y);
        return cut*top*strength;
      }
      vec4 shade(vec2 screen, vec3 eye, mat4 inverseVP){
        vec4 farPoint=inverseVP*vec4(screen*2.0-1.0,CLIP_SPACE_FAR,1.0);
        vec3 farWorld=farPoint.xyz/farPoint.w;
        vec3 ro=(eye-base)*vec3(1.0,-1.0,1.0)/pixel_size;
        vec3 rd=normalize((farWorld-eye)*vec3(1.0,-1.0,1.0));
        vec2 bounds=hitBox(ro,rd,vec3(-135,-230,-90),vec3(135,1,90));
        float start=max(0.0,bounds.x),finish=bounds.y;
        if(start>=finish)discard;
        float opaque=texture(scene_depth,screen).r;
        if(opaque>0.000001){
            float ndc_z=opaque;
            if(CLIP_SPACE_FAR<0.0)ndc_z=opaque*2.0-1.0;
            vec4 world=inverseVP*vec4(screen*2.0-1.0,ndc_z,1.0);
            finish=min(finish,dot((world.xyz/world.w-eye)*vec3(1.0,-1.0,1.0)/pixel_size,rd));
        }
        if(start>=finish)discard;
        float stepSize=(finish-start)/72.;vec4 accumulated=vec4(0);vec3 normal=vec3(0,1,0);bool lit=false;
        for(int i=0;i<72;i++){
          vec3 p=ro+rd*(start+(float(i)+.5)*stepSize);float d=density(p);if(d<.005)continue;
          if(!lit&&d>.25){
            // Locate the actual density surface. Shading at the first discrete
            // march sample creates concentric normal bands across smooth plumes.
            float lo=start+max(0.,float(i)-.5)*stepSize,hi=start+(float(i)+.5)*stepSize;
            for(int j=0;j<7;j++){float mid=(lo+hi)*.5;if(density(ro+rd*mid)>.25)hi=mid;else lo=mid;}
            vec3 surface=ro+rd*(lo+hi)*.5;
            const float e=1.5;
            vec3 gradient=vec3(density(surface+vec3(e,0,0))-density(surface-vec3(e,0,0)),density(surface+vec3(0,e,0))-density(surface-vec3(0,e,0)),density(surface+vec3(0,0,e))-density(surface-vec3(0,0,e)));
            normal=-gradient/max(.0001,length(gradient));lit=true;
          }
          float light=max(0.,dot(normal,normalize(vec3(-.45,-.7,-.55))));
          float layer=texture(noiseField,vec3(p.x*.026,-p.y*.006-age*.24,p.z*.026)).r;
          float fold=(1.-smoothstep(.15,.65,d))*(.30+.70*light)*(.65+.35*layer)*smoothstep(14.,48.,-p.y);
          // Long charcoal faces inside the flame, instead of a gray smoke cap.
          vec3 charcoal=vec3(.009,.008,.014)+vec3(.070,.064,.078)*(.25+.75*light)*(.60+.40*layer);
          vec3 color=mix(charcoal,vec3(.19,.175,.21),fold);
          float alpha=1.-exp(-d*stepSize*.23);
          accumulated.rgb+=(1.-accumulated.a)*color*alpha;accumulated.a+=(1.-accumulated.a)*alpha;
          if(accumulated.a>.995)break;
        }
        if(accumulated.a<.004)discard;return accumulated;
      }
void fragment(){
    mat4 inverse_vp=INV_VIEW_MATRIX*INV_PROJECTION_MATRIX;
    vec3 eye=INV_VIEW_MATRIX[3].xyz;
    vec4 color=shade(SCREEN_UV,eye,inverse_vp);
    ALBEDO=color.rgb;ALPHA=color.a;
}
