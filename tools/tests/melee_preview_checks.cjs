// The removed exchange compiler has no in-repository consumer or duplicate timing owner.
// These negative checks protect the direct migration, not the choreography's aesthetics.
// Preview contracts run the shipped player with media and DOM fixtures; no desktop capture.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const root = path.resolve(__dirname, '../..');
assert(!fs.existsSync(path.join(root, 'games/xubodang/classic/battle/melee_exchange_plan.gd')));
const engagementSource = fs.readFileSync(path.join(root, 'games/xubodang/classic/battle/melee_engagement.gd'), 'utf8');
assert(!engagementSource.includes('melee_exchange_plan'));
assert(engagementSource.includes('plan.build_exchange('));
const compilerSource = fs.readFileSync(path.join(root, 'games/xubodang/classic/battle/melee_formation.gd'), 'utf8');
assert(!/(?:tracks|starts)\.size\(\)\s*(?:>|<=)\s*8/.test(compilerSource), 'Participant count must not select another choreography');
assert(!compilerSource.includes('func _deploy('), 'Do not restore the army-wide opening shift');
assert.equal((compilerSource.match(/const WINDUP:/g) || []).length, 1);
assert.equal((compilerSource.match(/const SWING:/g) || []).length, 1);
assert.equal((compilerSource.match(/func build_exchange\(/g) || []).length, 1);
for (const obsolete of ['TrajectorySolver', 'exit_via', '_surround_step', '_paths_clear', '_pair_available']) assert(!compilerSource.includes(obsolete), 'Artificial collision detour restored: '+obsolete);


const output = path.join(root, 'tools/animation/outputs/clone-godot');
const manifest = JSON.parse(fs.readFileSync(path.join(output, 'combat.json'), 'utf8'));
const source = fs.readFileSync(path.join(output, 'combat.html'), 'utf8').split('<script>')[1].split('</script>')[0];
const expectedCases = ['3','6','8','32','3x3','8x8','8x3','3x8'];
assert.deepEqual(manifest.scenarios.map(item => item.id), expectedCases);
assert.equal(manifest.default_case, '32');
assert.deepEqual(manifest.references.map(item => item.file), ['reference-clone-combat.gif','reference-kimimaro-clones.gif','reference-kimimaro-attack.gif']);
assert.equal(manifest.references[0].frames.length, 137);
assert.equal(manifest.references[0].duration, 6.06);
assert(!source.includes('exchangeMode'));
assert(!source.includes('baseline'));
assert(manifest.scenarios.every(item=>item.source_capture_sha256 && item.complete && item.zero_verified));
assert(!fs.existsSync(path.join(output, 'exchange.json')));
assert(!fs.existsSync(path.join(root, 'tools/animation/work/spartan-28/pack_exchange.py')));
const gallery = fs.readFileSync(path.join(root, 'tools/animation/outputs/character-action-preview.html'), 'utf8');
assert.equal((gallery.match(/clone-godot\/combat\.html/g) || []).length, 1);
const rebuild = fs.readFileSync(path.join(root, 'tools/animation/rebuild.py'), 'utf8');
assert(!rebuild.includes('clone-exchange'));
assert(rebuild.includes('pack_clone_combat.scenarios()'));
for (const item of [...manifest.scenarios, ...manifest.references]) assert(fs.statSync(path.join(output, item.video)).size > 0);

async function fixture(search, failedPath) {
  const nodes = new Map(), calls = [], errors = [];
  function element(id) {
    return {id, children:[], dataset:{}, readyState:1, duration:7, currentTime:0, paused:true,
      value:0, checked:false, classList:{toggle(){}}, disabled:false,
      append(child){this.children.push(child)}, add(child){this.children.push(child)},
      addEventListener(){}, replaceChildren(){this.children=[]}, load(){this.currentTime=0},
      pause(){this.paused=true}, play(){this.paused=false;return Promise.resolve()},
      querySelector(){return element('frame')}, getAttribute(){return null}};
  }
  const sandbox = {
    document:{getElementById(id){if(!nodes.has(id))nodes.set(id,element(id));return nodes.get(id)},createElement:element},
    location:{search}, Option:function(label,value){this.label=label;this.value=value},
    URL:{createObjectURL(){return 'blob:fixture'},revokeObjectURL(){}}, URLSearchParams,
    requestAnimationFrame(){}, console:{error(error){errors.push(error)}},
    async fetch(url){calls.push(url);return {ok:!failedPath || !url.startsWith(failedPath),
      async json(){return manifest},async blob(){return {}}}}
  };
  vm.createContext(sandbox);
  vm.runInContext(source, sandbox);
  await new Promise(resolve=>setImmediate(resolve));
  return {nodes,calls,errors,run(code){return vm.runInContext(code,sandbox)}};
}
(async()=>{
  const f = await fixture('?v=melee-unified4');
  assert.equal(f.run('selected.id'), '32');
  assert.equal(f.nodes.get('scenario').children.length, 8);
  assert.equal(f.nodes.get('reference-select').children.length, 3);
  assert.equal(f.nodes.get('status').textContent, '实景已载入');
  for (let index=0;index<manifest.scenarios.length;index++) {
    await f.run(`chooseCase(${index})`);
    const item = manifest.scenarios[index];
    assert.equal(f.run('selected.id'),item.id);
    assert.equal(f.nodes.get('contacts').children.length,item.tracks.length);
    assert(f.nodes.get('case-note').textContent.startsWith(item.note));
    assert(!f.nodes.get('stats').textContent.includes('undefined'));
    const track = [...item.tracks].sort((a,b)=>a.contact-b.contact)[0];
    f.nodes.get('contacts').children[0].onclick();
    assert(Math.abs(f.run('stage.currentTime')-Math.ceil((track.contact-item.offset)*20-1e-6)/20)<.00001);
    f.nodes.get('rate').value='.5';f.nodes.get('rate').onchange();
    assert.equal(f.run('stage.playbackRate'),.5);
    f.nodes.get('next').onclick();f.nodes.get('previous').onclick();
  }
  const item=manifest.scenarios[7];
  for (let index=0;index<manifest.references.length;index++) {
    await f.run(`chooseReference(${index})`);
    const ref=manifest.references[index];
    assert.equal(f.nodes.get('source').href,ref.url);
    assert(f.nodes.get('reference-note').textContent.includes(ref.duration.toFixed(2)));
    f.nodes.get('independent').checked=true;await f.nodes.get('independent').onchange();
    assert.equal(f.run('reference.paused'),false);
    f.nodes.get('independent').checked=false;await f.nodes.get('independent').onchange();
    assert.equal(f.run('reference.paused'),true);
  }
  assert.equal(f.calls.filter(url=>url.startsWith('combat.json')).length,1);
  assert(!f.calls.some(url=>url.startsWith('exchange.json')));
  assert.equal(f.errors.length,0);
  const deep=await fixture('?case=6');assert.equal(deep.run('selected.id'),'6');
  const old=await fixture('?mode=exchange');assert.equal(old.run('selected.id'),'32');
  assert.equal(old.nodes.get('scenario').children.length,8);
  const missing=await fixture('', 'combat.json');assert.equal(missing.nodes.get('status').textContent,'实景清单不存在');
  const media=await fixture('', manifest.scenarios.find(item=>item.id===manifest.default_case).video);
  assert(media.nodes.get('status').textContent.includes('视频载入失败'));
  const retry=await fixture('');assert.equal(retry.nodes.get('status').textContent,'实景已载入');
  console.log('MELEE_PREVIEW_OK scenarios=8 references=3 default=32 switching/seek/rate/independent/failure/retry');
})().catch(error=>{console.error(error);process.exitCode=1});
