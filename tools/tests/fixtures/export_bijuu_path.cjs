// Ground/depth variations execute the uploaded source, rather than a second solver.
const fs=require('node:fs'),vm=require('node:vm');
const context={};context.window=context;vm.createContext(context);
vm.runInContext(fs.readFileSync('tools/animation/vfx-web/outputs/anime-trio/bijuu/effect.js','utf8'),context);
const effect=context.AnimeTrioEffects.bijuu,cases=[];
for(const x of [570,749,930])for(const height of [0,35,95])for(const z of [0,18]){
 const settings={casterX:245,targetX:x,ground:318,outcome:'hit',targetAt:()=>({x,ground:318-height,z})};
 const snapshots=[];for(let tick=0;tick<=895;tick++){
  const time=2.12+tick/240;if(time>5.85)break;
  const state=effect.sample(time,settings).bijuu;
  snapshots.push({time,ball:state.ball,hit:state.hit,alive:state.ballAlive});
 }
 cases.push({target:[x,260-height,z],origin:[386.2,247.32,11],snapshots});
}
fs.writeFileSync('tools/tests/fixtures/bijuu_path.json',JSON.stringify(cases));
console.log('BIJUU_PATH_FIXTURES',cases.length,'original JS cases');
