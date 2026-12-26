shader_type spatial;
render_mode unshaded,fog_disabled,cull_disabled,depth_draw_never,blend_premul_alpha;
#include "source_hdr_transport.gdshaderinc"
uniform sampler2D mainMap : repeat_enable,filter_linear_mipmap;
uniform sampler2D cutoutMap : repeat_enable,filter_linear_mipmap;
uniform sampler2D noiseMap : repeat_enable,filter_linear_mipmap;
uniform sampler2D stageDepth : hint_depth_texture,repeat_disable,filter_nearest;
uniform vec4 mainUV;
uniform vec4 maskUV;
uniform vec4 noiseUV;
uniform vec4 scroll;
uniform vec4 baseTint;
uniform vec4 frontTint;
uniform vec4 backTint;
uniform vec4 rimTint;
uniform float clock;
uniform float emission;
uniform float threshold;
uniform float opacity;
uniform float depthPower;
uniform float rimCurve;
uniform float rimStrength;
uniform bool useCustom;
uniform bool useRim;
uniform bool softDepth;
uniform bool centerMask;
uniform vec3 meshScale;
uniform vec3 source_anchor;
uniform vec3 source_eye;
uniform float pixel_size;
uniform int mainWrap;
uniform int maskWrap;
uniform int noiseWrap;
varying vec3 source_point;
varying vec3 source_normal;
varying vec4 texCoord;
varying vec4 tint;
vec2 mapUV(vec2 uv,int mode,ivec2 dimensions){
 uv.y=1.0-uv.y;
 if(mode==0)return uv;
 if(mode==2)uv=vec2(1.0)-abs(mod(uv,vec2(2.0))-vec2(1.0));
 vec2 halfTexel=vec2(.5)/vec2(dimensions);
 return clamp(uv,halfTexel,vec2(1.0)-halfTexel);
}
void vertex(){
 texCoord=vec4(UV,UV2);tint=COLOR;
 source_normal=NORMAL/meshScale;
 vec3 p=VERTEX*meshScale;source_point=p+source_anchor;
 VERTEX=vec3(p.x,-p.y,p.z)*pixel_size;
}
    vec2 scaled(vec2 uv,vec4 st){return uv*st.xy+st.zw;}

    void fragment(){
      vec2 uv=texCoord.xy;
      vec2 mainShift=scroll.xy*clock, noiseShift=scroll.zw*clock;
      vec2 texUV=scaled(uv+mainShift,mainUV);
      vec2 warpUV=scaled(uv+noiseShift,noiseUV);
      vec4 image=texture(mainMap,mapUV(texUV,mainWrap,textureSize(mainMap,0)));
      vec4 flow=texture(noiseMap,mapUV(warpUV,noiseWrap,textureSize(noiseMap,0)));
      vec3 mask=texture(cutoutMap,mapUV(scaled(uv,maskUV),maskWrap,textureSize(cutoutMap,0))).rgb;


      vec4 alphaFactors=image*flow*tint*baseTint;
      vec3 color=alphaFactors.rgb*emission;
      if(centerMask)color*=mask*clamp(mask+texCoord.z-1.,0.,1.);
      float alpha=alphaFactors.a;
      if(softDepth){
        float depth=texture(stageDepth,SCREEN_UV).r;
        float difference=1000000.0;
        if(depth>0.000001){
          float ndc=depth;if(CLIP_SPACE_FAR<0.0)ndc=depth*2.0-1.0;
          vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.0-1.0,ndc,1.0);
          difference=(-view.z/view.w+VERTEX.z)/pixel_size;
        }
        alpha*=clamp(difference/max(depthPower,.0001),0.,1.);
      }
      alpha*=opacity;
      if(alpha<.0001)discard;
      ALBEDO=transported(color*alpha);ALPHA=alpha;
    }
  