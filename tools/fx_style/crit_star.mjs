// Extract just the star layer of PixelFX impacts/crit-hit (88eeaaf).
// Run node crit_star.mjs <pixelfx-godot> <external staging folder>.
// MIT, Sprite Fusion © 2026 Hugo Duprez. Notices in assets/presentation/fx.
import {writeFileSync} from 'node:fs'
import {join} from 'node:path'
import {pathToFileURL} from 'node:url'
const [, ,root,out]=process.argv
const src=file=>import(pathToFileURL(join(root,'src',file)))
const {Rng}=await src('core/index.js')
const {spikes}=await src('fx/impacts/_lib.js')
const {meta}=await src('fx/impacts/crit-hit.js')
const rays=spikes(new Rng(meta.options.seed),14,meta.options.aim,{len:[11,15],w:[1.8,2.5],fwd:1.4,back:.6,jag:.5})
;[...rays].sort((a,b)=>b.len-a.len).slice(0,2).forEach(r=>r.len*=1.3)
// Reorient the longest ray toward upper right. Compress the length spread to fit the face scale.
const calls=rays.map(({a,len,w})=>{
 const dir=a-1.08
 return ' d=max(d,tooth(p,vec2('+Math.cos(dir).toFixed(5)+','+Math.sin(dir).toFixed(5)+'),'+(.94*(len/34.6)**.64).toFixed(5)+'*size,'+(w*.029).toFixed(5)+'*weight,gap));'
}).join('\n')
const shader=`shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float age=0.;
float tooth(vec2 p,vec2 axis,float reach,float width,float gap){
 float u=dot(p,axis);
 float hw=width*(1.-u/reach)*min(1.,.5+u/.09);
 return min(min(u-gap,reach-u),hw-abs(dot(p,vec2(-axis.y,axis.x))));
}
void fragment(){
 vec2 p=UV*2.-1.;
 float f=floor(age*5.5+.01);
 float size=f<2.? .78:(f<3.?1.12:(f<4.?1.:1.1));
 float weight=f<3.?1.:(f<4.?.72:.30);
 float gap=f<2.?-.05:(f<3.?.052:(f<4.?.16:.36));
 float d=.095*weight-length(p)-max(0.,gap);
${calls}
 float aa=fwidth(p.y)*.55;
 ALBEDO=mix(vec3(.35,.085,.032),vec3(1.,.95,.81),smoothstep(-.012,.003,d));
 ALPHA=smoothstep(-.012-aa,-.012+aa,d)*(1.-smoothstep(3.5,5.,f));
}`
writeFileSync(join(out,'impact_spatial.gdshader'),shader)
