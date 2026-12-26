'use strict';
// Execute the actual authored joint functions; do not redraw the source body.
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root=path.resolve(__dirname,'../..'),relative='tools/animation/vfx-web/outputs/sword-domain-v2/fate.js';
const text=fs.readFileSync(path.join(root,relative),'utf8');
function fn(name){
 const start=text.indexOf('  function '+name+'(');assert(start>=0,name);
 let p=text.indexOf('(',start),parens=1;
 while(parens){p++;if(text[p]==='(')parens++;else if(text[p]===')')parens--;assert(p<text.length)}
 p=text.indexOf('{',p);let depth=1,end=p+1;
 for(;depth;end++){if(text[end]==='{')depth++;else if(text[end]==='}')depth--;assert(end<text.length)}
 return text.slice(start,end);
}
const head='const PI=Math.PI;const sat=x=>Math.max(0,Math.min(1,x));const lerp=(a,b,t)=>a+(b-a)*t;const ease=x=>{const k=sat(x);return k*k*(3-2*k)};const ramp=(a,b,t)=>ease((t-a)/(b-a));const point=(x,y)=>({x,y});const CASTER=320;';
const poses=text.slice(text.indexOf('  const guard='),text.indexOf('  function poseHands('));
const code=head+fn('limbJoint')+fn('footPosition')+fn('meleeEndX')+fn('actorOffset')+poses+fn('poseHands');
const context=vm.createContext({});vm.runInContext(code+`
globalThis.sample=t=>{
 const s={action:'melee',age:t,casterX:320,targetX:660,hit:true},p=poseAt(t),hip=point(p[0],p[1]),sh=point(p[2],p[3]);
 const hands=poseHands(s),dist=actorOffset(s),travel=meleeEndX(s)-320;
 const nearSide=1-2*ramp(.152,.278,t)*(1-ramp(.424,.569,t));
 const fe=limbJoint(point(sh.x-2.2,sh.y+.4),hands[0].p,16.8,17.8,1);
 const ne=limbJoint(point(sh.x+2,sh.y+1.2),hands[1].p,16.8,17.8,nearSide);
 const feet=[footPosition(dist,travel,true),footPosition(dist,travel,false)];
 const knees=[limbJoint(point(hip.x-1.8,hip.y+2),feet[0],26.5,26,-1),limbJoint(point(hip.x+1.3,hip.y+2),feet[1],26.5,26,-1)];
 return {points:[[p[4],p[5]],[sh.x,sh.y],[hip.x,hip.y],... [fe,hands[0].p,ne,hands[1].p,knees[0],feet[0],knees[1],feet[1]].map(q=>[q.x,q.y])],hands,offset:dist,chestGuard:t>=.248&&t<=.463};
};`,context);
const samples=Array.from({length:1641},(_,i)=>context.sample(i/1000));
const out=path.join(root,'tools/animation/work/spartan-28/sword_domain_candidate_assets/fate-pose-source.json');
fs.writeFileSync(out,JSON.stringify({source:relative,sha256:crypto.createHash('sha256').update(text).digest('hex'),fps:1000,samples,scope:'Exact original articulated poseAt, two glove IK elbows, footPosition and leg IK. Dense samples retain the original continuous curve.'}));
console.log('FATE_POSE_SOURCE_OK',samples.length,'actual source poses and both hand identities');
