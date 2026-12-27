shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D steel:filter_linear_mipmap,repeat_disable;
uniform float side;
varying vec4 v;
void vertex(){v=CUSTOM0;}
void fragment(){vec2 uv=UV;
      if(side>0.&&v.x<0.||side<0.&&v.x>=0.)discard;
      float a=v.y;float y=abs(uv.y);
      vec3 c=vec3(.94,.98,1.);
      if(v.z<.5){
        // A fine core over a soft falloff, tapered by the age of each sample.
        float w=.09+.11*uv.x;
        a*=smoothstep(0.,.66,uv.x)*(.78*exp(-y*y/(w*w))+.23*exp(-6.*y*y));
      }else if(v.z<1.5){
        vec4 tex=texture(steel,vec2(uv.x,uv.y*.5+.5));
        float l=dot(tex.rgb,vec3(.3,.59,.11));
        float glint=smoothstep(.31,.36,uv.x);
        c=mix(vec3(.10,.13,.18)+l*.58,vec3(.72,.8,.88)+l*.36,glint);
        c+=v.w*.17;
        a*=tex.a;
      }else if(v.z<2.5){
        float r=length(vec2(uv.x*2.-1.,uv.y));
        a*=max(0.,exp(-3.8*r*r)-.023);c=vec3(.09,.13,.18);
      }else{
        float u=uv.x*2.-1.;
        float d=u*u+y*y;
        a*=max(0.,exp(-5.*d)+.43*exp(-23.*d)-.007);
      }
      a=clamp(a,0.,1.);ALBEDO=min(c,vec3(1.)); ALPHA=a;
    }
