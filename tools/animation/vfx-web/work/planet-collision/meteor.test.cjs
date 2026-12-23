const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm'),path=require('node:path');
const source=fs.readFileSync(path.join(__dirname,'meteor.js'),'utf8');
function load(search='?spell=meteor'){
  const sentinel={history:true},scope={URLSearchParams,location:{search},window:{PlanetCollision:sentinel}};
  vm.createContext(scope);vm.runInContext(source,scope);return {fx:scope.window.MeteorSpell,active:scope.window.PlanetCollision,sentinel};
}
const {fx}=load();
// Volume conservation proves the closed pieces still occupy the original solid.
assert.ok(fx.fracture.pieces>20);
assert.ok(fx.fracture.volume>0);
assert.ok(Math.abs(fx.fracture.volume/fx.fracture.solidVolume-1)<1e-6);
// Check first crossing, rather than merely the numeric value of the quadratic root.
for(const input of [
  {origin:[17,-400,-30],velocity:[21,-80,9],gravity:600,support:65},
  {origin:[-20,200,0],velocity:[8,90,-4],gravity:300,support:30},
  {origin:[0,-50,0],velocity:[0,250,0],gravity:0,support:40},
]){
  const flight=fx.solveGroundImpact({...input,ground:318}),at=flight.contact;
  const bottom=t=>flight.position(t)[1]+input.support;
  assert.ok(Number.isFinite(at)&&at>0);
  assert.ok(Math.abs(bottom(at)-318)<1e-6);
  assert.ok(bottom(at-.0001)<318&&bottom(at+.0001)>318);
  assert.ok(Math.abs(flight.position(at)[0]-input.origin[0]-input.velocity[0]*at)<1e-7);
}
assert.equal(fx.solveGroundImpact({origin:[0,0,0],velocity:[0,-10,0],gravity:0,support:30}).contact,Infinity);
assert.equal(fx.solveGroundImpact({origin:[0,319,0],velocity:[0,10,0],support:30}).contact,0);
const bottom=t=>fx.bodyAt(t).center[1]+fx.fracture.support[1];
assert.ok(bottom(fx.contact-.001)<fx.ground);
assert.ok(Math.abs(bottom(fx.contact)-fx.ground)<1e-6);
assert.ok(Math.abs(bottom(fx.contact+.00001)-bottom(fx.contact-.00001))<.02);
const prior=JSON.stringify(fx.bodyAt(1.4));fx.bodyAt(4.8);assert.equal(JSON.stringify(fx.bodyAt(1.4)),prior);
for(const search of ['?spell=planet','?approach=right','?scale=legacy']){
  const result=load(search);assert.equal(result.active,result.sentinel);assert.equal(result.fx,undefined);
}
console.log('Meteor: closed-cell volume, ballistic contact, reverse seek and history guards passed.');
