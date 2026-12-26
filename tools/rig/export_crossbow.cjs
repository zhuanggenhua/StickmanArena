// Execute only the existing source function and save its exact timing fixtures.
const fs=require('node:fs'),vm=require('node:vm'),path=require('node:path');
const root=path.resolve(__dirname,'../..'),file=path.join(root,'tools/animation/vfx-web/outputs/remaining/warrior.js');
const text=fs.readFileSync(file,'utf8').replace('  window.drawWarrior =','  window.crossbowState=crossbowState;\n  window.drawWarrior =');
class Image {set src(v){this.onload?.();}}
const sandbox={window:{},document:{currentScript:{src:'http://127.0.0.1:8766/vfx-web/outputs/remaining/warrior.js'}},URL,Image};
vm.runInNewContext(text,sandbox);
const fixtures=[];
for(const id of ['012','041'])for(const mode of ['hit','block','miss'])for(const target of [500,680,810]){
 const state={x:270,y:330,target,mode};
 const samples=[0,1.0,1.2,1.35,1.5,1.88,2,2.2,2.6,3.6].map(time=>({time,...sandbox.window.crossbowState(state,id,time)}));
 fixtures.push({id,state,samples});
}
fs.writeFileSync(path.join(root,'tools/tests/fixtures/crossbow.json'),JSON.stringify(fixtures));
const manifestFile=path.join(root,'assets/presentation/fx/crossbow-web/source.json');
const manifest=JSON.parse(fs.readFileSync(manifestFile,'utf8'));
manifest.sourceEvents={};
for(const id of ['012','041']){
 manifest.sourceEvents[id]={};
 for(const mode of ['hit','block','miss']){
  const value=sandbox.window.crossbowState({x:270,y:330,target:680,mode},id,0);
  manifest.sourceEvents[id][mode]={release:value.start,contact:value.contact};
 }
}
fs.writeFileSync(manifestFile,JSON.stringify(manifest));
console.log('CROSSBOW_SOURCE_OK',fixtures.length,'original near/normal/far hit/block/miss state and recoil fixtures');
