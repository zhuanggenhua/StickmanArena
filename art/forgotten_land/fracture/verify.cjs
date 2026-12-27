// Offline checks for route geometry, executable branch state and the portable build.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {acts,encounters,start,plan,target,advance,resolveStop,nextAct}=require('./flow.js');
const local=file=>fs.readFileSync(path.join(__dirname,file));
let count=0;
const visited=new Set();
for(const [index,a] of acts.entries()){
  const m=JSON.parse(local(a.key.toLowerCase()+'_path.json'));
  assert.deepEqual(m.upper[0],m.lower[0]);
  assert.deepEqual(m.upper.at(-1),m.lower.at(-1));
  if(a.before)assert.deepEqual(m.upper.slice(0,m.commonIndex+1),m.lower.slice(0,m.commonIndex+1));
  if(a.after)assert.deepEqual(m.upper.slice(m.commonIndex[0]),m.lower.slice(m.commonIndex[1]));
  for(const side of [0,1]){
    const points=side?m.lower:m.upper;
    const ns=plan(start(index),side);
    let prev=0;
    for(const p of points){assert.ok(p[0]>0&&p[0]<1920&&p[1]>0&&p[1]<1080);}
    for(const n of ns){
      assert.ok(n.index>prev&&n.index<points.length);
      assert.ok(n.label[0]>135&&n.label[0]<1790&&n.label[1]>135&&n.label[1]<970);
      prev=n.index;
    }
    assert.equal(ns.at(-1).key,'goal');
  }
  for(const suffix of ['','-route']){
    const buf=local(a.key+suffix+'.png');
    assert.deepEqual([buf.readUInt32BE(16),buf.readUInt32BE(20)],[1920,1080]);
  }
}
function run(s,mask){
  const side=(mask>>s.act)&1;
  if(s.mode==='stage'){
    assert.equal(advance(s,side),s);
    const next=nextAct(s);
    assert.equal(next.side,null);
    if(s.act===2){assert.deepEqual(next,start());count++;return;}
    assert.equal(next.act,s.act+1);assert.deepEqual(s.bag,next.bag);
    return run(next,mask);
  }
  if(s.mode==='event'){
    assert.equal(nextAct(s),s);
    assert.equal(advance(s,side),s);
    visited.add(s.event);
    let legal=0;
    for(const i of [0,1]){
      const next=resolveStop(s,i);
      if(s.bag.coins+encounters[s.event][4][i][2]<0){assert.equal(next,s);continue;}
      assert.ok(next.bag.coins>=0);legal++;
      assert.deepEqual(start(next.act,next.base).bag,s.base);
      run(next,mask);
    }
    assert.ok(legal);return;
  }
  const item=target(s,side);
  assert.ok(item);
  if(s.side!==null){assert.equal(target(s,1-side),null);assert.equal(advance(s,1-side),s);}
  const step=advance(s,side);
  assert.equal(step.event,item.key);assert.equal(step.mode,item.key==='goal'?'stage':'event');
  run(step,mask);
}
for(let mask=0;mask<8;mask++)run(start(),mask);
assert.equal(visited.size,Object.keys(encounters).length);
const page=local('Journey-Offline.html').toString('utf8');
assert.equal((page.match(/data:image\/png;base64,/g)||[]).length,12);
assert.ok(!/<script src=|<link rel="stylesheet"/.test(page));
const scripts=Array.from(page.matchAll(/<script>([\s\S]*?)<\/script>/g));
assert.equal(scripts.length,3);
new Function(scripts.map(m=>m[1]).join('\n'));
console.log('PASS 3 sets of routes, 8 branch combinations, '+count+' valid outcomes, '+visited.size+' encounters, 6 stage views, 12 embedded assets');
