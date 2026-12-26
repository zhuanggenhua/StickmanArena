'use strict';
// Logic + event handlers with a stub DOM. No window, screenshots or browser automation.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const read=file=>fs.readFileSync(path.join(__dirname,file),'utf8');
const game=new Function(read('rules.js')+';return journey;')();
const initial=game.start();
assert.equal(initial.costume,null);assert.equal(initial.coins,0);assert.equal(game.roles.length,3);
assert.throws(()=>game.dress(initial,'Spartan'));assert.throws(()=>game.visit(initial,'gate'));
const meet=game.visit(initial,'concept');
assert.deepEqual(game.next(meet),[]);assert.throws(()=>game.visit(meet,'fight'));
assert.throws(()=>game.dress(meet,'bad'));
const go=(s,...ks)=>ks.reduce((p,k)=>game.visit(p,k),s);
assert.throws(()=>game.dress(meet,'Conductor'));
const itineraries=new Set,seen=new Set;
let shops=0,ends=0,duels=0;
function probePit(s){
  if(!s.duel)return s;
  duels++;
  const coins=s.coins,fights=s.fights;
  for(let i=0;i<=3;i++){
    assert.deepEqual(game.next(s),[]);
    assert.throws(()=>game.visit(s,'pass'));
    const cashed=game.collect(s);
    assert.equal(cashed.coins,coins+[0,2,5,10][i]);assert.equal(cashed.fights,fights+i);
    assert.equal(game.collect(cashed),cashed);
    const p=game.challenge(s,i);
    assert.equal(game.challenge(p,i),p);
    s=p;
  }
  return game.collect(s);
}
function shop(s){
  shops++;
  assert(s.coins>=0);assert.equal(new Set(s.bag).size,s.bag.length);
  for(const g of game.stock(s)){
    const next=game.buy(s,g.id),cost=game.price(s,g);
    assert.equal(game.item(s,g.id).name,g.name);
    if(s.bag.includes(g.id)||s.coins<cost)assert.equal(next,s);
    else {assert.equal(s.coins-next.coins,cost);shop(next)}
  }
  const along=game.next(s);
  assert.deepEqual(along,['arrows','trace']);
  for(const k of along){
    const next=game.second[k],other=along.find(q=>q!==k);
    assert.throws(()=>game.visit(s,next));
    for(const alt1 of game.encounter(s,k).alt?[false,true]:[false]){
      const entry=game.visit(s,k,alt1);
      assert.deepEqual(game.next(entry),[next]);
      assert.equal(entry.fights,s.fights);
      assert(game.missed(entry,other)&&game.missed(entry,game.second[other]));
      assert(!game.missed(entry,next));assert.throws(()=>game.visit(entry,'last'));
      assert.throws(()=>game.visit(entry,other));assert.throws(()=>game.visit(entry,'shop'));
      for(const alt2 of game.encounter(entry,next).alt?[false,true]:[false]){
        const p=game.visit(entry,next,alt2);
        assert.equal(Boolean(p.ending),k==='trace'&&game.aided(s)&&!alt2);
        assert.equal(p.fights,s.fights);assert.deepEqual(game.next(p),['last']);
        if(k==='arrows')assert.equal(p.assisted,!alt1);
        const gear=game.stock(p)[2];
        const pay=4+(p.assisted&&p.bag.includes(gear.id)?2:0);
        assert.equal(game.battle(p,'last'),pay);assert(game.opponent(p));
        const last=game.visit(p,'last'),end=game.visit(last,'summit');
        assert.equal(last.fights,s.fights+1);assert.equal(last.coins,p.coins+pay);
        assert.equal(end.journal.at(-1).opponent,game.opponent(p));
        assert.deepEqual(game.next(end),['threshold']);
        assert.throws(()=>game.enter(end,'sea'));assert.deepEqual(game.offers(end),[]);
        if(game.setting(s).id==='pass'){
          assert.equal(end.follower,'斯巴达旗手');
          assert.equal(game.visit(last,'summit',true).follower,null);
        }
        assert.equal(game.buy(end,'blade'),end);
        ends++;
      }
    }
  }
}
function act(s,roll){
  const z=game.setting(s),start=s;
  assert.equal(s.node,'outpost');assert.equal(game.battle(s,'outpost'),0);
  assert.equal(s.assisted,null);
  assert.equal(s.party.length,s.region);assert.equal(s.plans.length,s.region);
  assert.equal(s.party.at(-1),z.owner);assert.equal(game.role(s).id,s.party[0]);
  const key=z.id+s.story.id+roll;
  if(!seen.has(key)){
    seen.add(key);
    for(const k of game.next(start)){
      const p=probePit(game.visit(start,k)),second=game.second[k];
      assert.equal(p.fights,s.fights+p.won);
      const other=game.local.find(q=>q!==k);
      assert(game.missed(p,other)&&game.missed(p,game.second[other]));
      assert(!game.missed(p,second));assert.throws(()=>game.visit(p,'pass'));
      assert.throws(()=>game.visit(start,second));assert.deepEqual(game.next(p),[second]);
      for(const q of game.local)assert.throws(()=>game.visit(p,q));
      const side=game.visit(p,second);
      assert.equal(side.coins,p.coins);assert.equal(side.fights,p.fights);
      assert.deepEqual(game.next(side),['pass']);assert.throws(()=>game.visit(side,k));
      const road=game.visit(side,'pass');
      assert.equal(road.fights,p.fights+1);
      assert.deepEqual(game.next(start),['veteran','supplies']);
      assert.deepEqual(game.next(road),['shop','arrows','trace']);
      assert.deepEqual(game.next(game.visit(road,'shop')),['arrows','trace']);
      assert.equal(game.aided(p),k==='veteran');
      for(const ghost of ['bridge','crossing']){
        assert.throws(()=>game.visit(start,ghost));assert.throws(()=>game.visit(road,ghost));
      }
      shop(game.visit(road,'shop'));
      for(const q of game.next(road).slice(1))assert(!game.visit(road,q).history.includes('shop'));
    }
  }
  const atDoor=go(start,'veteran','outlook','pass','arrows','escort','last','summit','threshold');
  assert.equal(atDoor.fights,s.fights+2);
  const options=game.offers(atDoor);
  assert.deepEqual(game.next(atDoor),[]);assert.throws(()=>game.enter(atDoor));
  assert.throws(()=>game.enter(atDoor,z.id));assert.throws(()=>game.visit(atDoor,'threshold'));
  if(s.region===3){
    itineraries.add(s.party.join('/'));assert.deepEqual(options,[]);assert.equal(atDoor.journal.length,3);
  }else{
    assert.equal(options.length,3);assert.equal(new Set(options).size,3);
    for(const dest of options){
      assert(!s.party.includes(dest.owner));
      const v=game.enter(atDoor,dest.id);
      assert.deepEqual(v.party,s.party.concat(dest.owner));
      assert.equal(v.follower,atDoor.follower);assert.equal(v.costume,s.costume);
      assert.equal(v.coins,atDoor.coins);assert.deepEqual(v.bag,atDoor.bag);
      act(v,roll);
    }
  }
}
for(const role of game.roles){
  let fixed;
  for(const roll of [0,.25,.41,.65,.99])for(const story of ['ridge','storm']){
    const s=game.dress(game.visit(game.start(()=>roll,story),'concept'),role.id);
    assert.equal(s.plans.length,1);assert.deepEqual(s.party,[role.id]);
    assert.throws(()=>game.dress(s,role.id));
    const first=go(s,'fight','gate');
    assert.equal(game.setting(first).owner,role.id);
    const choices=game.offers(go(first,'veteran','outlook','pass','arrows','escort','last','summit','threshold')).map(o=>o.id);
    if(fixed)assert.deepEqual(fixed,choices);else fixed=choices;
    act(first,roll);
  }
}
assert.equal(itineraries.size,27);assert(duels>0);
for(const role of game.roles){
  for(const [roll,id] of [[.1,'arena'],[.3,'purse'],[.5,'porterPay'],[.7,null],[.9,null]]){
    const opened=game.dress(game.visit(game.start(()=>roll),'concept'),role.id);
    const fork=go(opened,'fight','gate');
    assert.equal(fork.mystery,id);
    assert.equal(game.unknown(fork,'veteran'),false);
    assert.equal(game.unknown(fork,'supplies'),!!id);
    assert.equal(!!game.visit(fork,'supplies').duel,id==='arena');
    assert.equal(game.aided(game.visit(fork,'veteran')),true);
    const lower=game.collect(game.visit(fork,'supplies'));
    assert(!game.aided(lower));
    const market=go(lower,'roadside','pass','shop');
    const bought=game.buy(market,game.stock(market)[1].id);
    assert(game.aided(bought));assert(go(bought,'trace','cave').ending);
    assert.equal(go(market,'trace','cave').ending,null);
  }
}
console.log('PASS 27 player-selected itineraries,',shops,'store states,',ends,'branch completions,',duels,'arena payout sets');
const html=read('index.html'),bundled=read('Prologue-Offline.html');
assert(!bundled.includes('/*__MEDIA__*/')&&!bundled.includes('<script src='));
const hasBook=fs.existsSync(path.join(__dirname,'references.html'));
if(hasBook){
const gallery=read('references.html');
assert.equal((gallery.match(/<figure data-work=/g)||[]).length,76);
assert.equal((gallery.match(/data-work="300勇士"/g)||[]).length,11);
const previews=[...gallery.matchAll(/src="data:image\/(png|jpeg);base64,([^"]+)"/g)];
assert.equal(previews.length,76);
assert.equal(new Set(previews.map(m=>m[2])).size,76);
assert.equal((gallery.match(/<figure data-work="[^"]+" id="study-/g)||[]).length,47);
assert.equal((gallery.match(/<figure data-work="[^"]+" id="archive-/g)||[]).length,27);
const anchors=Array.from(gallery.matchAll(/ id="([^"]+)"/g),m=>m[1]);
assert.equal(anchors.length,new Set(anchors).size);
for(const [,id] of gallery.matchAll(/href="#([^"]+)"/g))assert(anchors.includes(id),id);
for(const id of ['catalog','portals','companions','fork','initial','arena','duels','routes','notes'])assert(anchors.includes(id),id);
for(const name of ['../fracture/Arena','Amphitheatre']){
 const image=fs.readFileSync(require('node:path').join(__dirname,name+'.png')).toString('base64');
 assert(previews.some(m=>m[2]===image),name+' missing from the gallery');
}
for(const [,type,data] of previews){
 const bytes=Buffer.from(data,'base64');assert(bytes.length>1000);
 assert(type==='png'?bytes.toString('ascii',1,4)==='PNG':bytes[0]===255&&bytes[1]===216);
}
for(const [,code] of gallery.matchAll(/<script>([\s\S]*?)<\/script>/g))new Function(code);
assert(bundled.includes('URL.createObjectURL'));
}else{
  assert(!bundled.includes('id="refs"'));
}
assert.equal(bundled.split('const page=')[0].match(/data:image\/(?:png|webp);base64,/g).length,45);
for(const key of ['HotGatesSky','StormGatesSky','LensHotGates','LensStormGates']){
  const raw=fs.readFileSync(path.join(__dirname,key+'.webp'));
  assert.equal(raw.toString('ascii',8,12),'WEBP');
  assert(bundled.includes(raw.toString('base64')));
}
const source=read('layout.js')+read('rules.js')+read('prologue.js');
assert(!/无名挑战者|红药|潮汐坠|初始遗迹|形象台|试炼台|进入交锋|GuardStrike|EmptyStage/.test(html+source));
new Function(source);
for(const [,js] of bundled.matchAll(/<script>([\s\S]*?)<\/script>/g))new Function(js);
const {ground:g,coastStand:m,localStand:l,sources}=new Function(read('layout.js')+'return {ground,coastStand,localStand,sources};')();
assert.equal(sources.Pit,'../fracture/Arena');assert.equal(sources.Overture,'Overture');
assert(!sources.RopeWalk&&!sources.SteelWalk&&!html.includes('crossingArt'));
for(const [key,v] of Object.entries(sources)){
  if(!fs.existsSync(path.join(__dirname,v+'.png'))){
    const fallback=fs.readFileSync(path.join(__dirname,'Lens'+v+'.webp'));
    assert.equal(fallback.toString('ascii',8,12),'WEBP');
    assert(bundled.includes(fallback.toString('base64')));
    continue;
  }
  const png=fs.readFileSync(path.join(__dirname,v+'.png'));
  const expected=({PassStall:m.mapSize,PassShop:m.shopSize,MistStall:l.mapSize,MistShop:l.shopSize,CourtStall:l.mapSize,CourtShop:l.shopSize,Courtyard:[6720,1080],MistPass:[6720,1080],Pit:[1920,1080],Overture:[1920,1080],PaperSea:[6720,1080],Terminus:[6720,1080],SeaShop:l.shopSize,RailShop:l.shopSize,SeaStall:l.mapSize,RailStall:l.mapSize,StormGates:[6720,1080],Verge:[3680,1080],HotGates:[6720,1080]})[key];
  assert.deepEqual([png.readUInt32BE(16),png.readUInt32BE(20)],expected||[1920,1440],key);
}
assert.equal(m.goods.length,game.stock(game.dress(meet,"Spartan")).length);
console.log('PASS assets, standalone scripts and shared route anchors');
const ids=Array.from(html.matchAll(/ id="([^"]+)"/g),m=>m[1]);
assert.equal(new Set(ids).size,ids.length);
function exercise(reducedFlag,link=''){
  const prelude=`  class E{
    constructor(){this.hidden=false;this.style={setProperty(){}};this.children=[];this.attr={};this.dataset=new Proxy({},{set(o,k,v){o[k]=String(v);return true}});this.className='';this.cl=new Set;this.classList={contains:k=>this.cl.has(k),add:k=>this.cl.add(k),remove:(...n)=>n.forEach(k=>this.cl.delete(k)),toggle:(k,w)=>{let b=w??!this.cl.has(k);if(b)this.cl.add(k);else this.cl.delete(k);return b}}}
    getContext(){return new Proxy({createLinearGradient(){return {addColorStop(){}}},createRadialGradient(){return {addColorStop(){}}}},{get(o,k){return o[k]||(()=>{})}})}
    get className(){return this.cn}
    set className(v){this.cn=v;this.cl=new Set(v.split(' '))}
    setAttribute(k,v){this.attr[k]=v;if(k==='class')this.className=v}
    append(...a){this.children.push(...a)}
    replaceChildren(...a){this.children=a}
    querySelector(k){return new E}
    animate(frames){for(const f of frames){if(f.offset!==undefined&&!Number.isFinite(f.offset))throw new Error("bad animation")};return {finished:Promise.resolve()}}
    decode(){return Promise.resolve()}
    addEventListener(k,fn){this[k]=fn}
    setPointerCapture(){}
    getBoundingClientRect(){return {width:960}}
    remove(){}
  }
  const elements=new Map;
  const document={createElement:()=>new E,createElementNS:()=>new E,querySelector(k){if(!elements.has(k)){if(k[0]==='#'&&!registered.includes(k.slice(1).split(' ')[0]))throw new Error(k);let el=new E;el.hidden=['#destinations','#cast','#pit','#market','#details','#event','#booth','#old','#toast'].includes(k);elements.set(k,el)}return elements.get(k)},addEventListener(){}};

  let clock=0;
  const performance={now:()=>clock},requestAnimationFrame=fn=>{if(fn.name==='tick'){clock+=110;fn(clock)}return 1},setTimeout=cb=>{cb();return 1},clearTimeout=()=>{};
  const matchMedia=()=>({matches:reducedFlag});
`;
  const test=`
  assert.equal(portal.classList.contains('arcade'),arcade);
  assert.equal(portal.classList.contains('rift-hall'),riftHall);
  assert.equal(riftHall, !/[?&]gate=(classic|arcade)(&|$)/.test(query));
  for(const [key,lens] of Object.entries(lensData)){
    for(const [x,y,u,v] of lens.tests){
      const p=lensPoint(key,[x,y],0);
      assert(Math.hypot(p[0]-u,p[1]-v)<.05,key+' projection');
    }
  }
  const go=async k=>{
    const b=stops.children.find(x=>x.dataset.key===k);
    assert(b&&!b.disabled,'route '+k);
    const line=travelPoints(k);
    assert.deepEqual(line[0],point());
    assert.deepEqual(line.at(-1),nodePoint(k));
    for(let i=1;i<line.length;i++)assert(line[i][0]>=line[i-1][0],k+' walks backwards');
    assert(Math.abs(anchor(k)[0]-camera-960)<925,'outside viewport '+k+' '+camera);
    b.onpointerenter();const walk=b.onclick();
    draw(clock+=65);await walk;draw(clock+=100);
  };
  const checkFork=entries=>{
    for(const key of entries){
      const linked=journey.second[key];
      const stop=stops.children.find(b=>b.dataset.key===linked);
      assert(stop.disabled&&stop.classList.contains('linked'),linked);
      assert(!journey.next(state).includes(linked));
      for(const target of [key,linked]){
        const [x,y]=anchor(target);
        assert(x-camera>=130&&x-camera<=1800,'fork framing '+target+' '+(x-camera));
        assert(y>200&&y<825);
      }
      assert(!journey.battle(state,key)&&!journey.battle(state,linked));
      highlight(key);assert(stop.classList.contains('lit'));highlight(null);
    }
  };
  if(preview==='exit'){
    assert.equal(state.node,'summit');
    await Promise.resolve();await Promise.resolve();await Promise.resolve();
    draw(1250);
    assert(!$('#coast').hidden);assert.equal($('#landscape').style.opacity,'0');
    assert.deepEqual(nodePoint('threshold'),project([6322,451]));
    await go('threshold');assert(!portal.hidden);
    return;
  }
  if(preview==='fork'||preview==='second'){
    const early=preview==='fork';
    assert.equal(state.node,early?'outpost':'pass');
    checkFork(early?journey.local:journey.later);
    if(early){
      assert.deepEqual(stops.children.filter(s=>!s.disabled).map(s=>s.dataset.key),['veteran','supplies']);
      await go('veteran');settle();
      await go('outlook');assert(!quietLine.hidden);
      await go('pass');checkFork(journey.later);
    }
    await go('trace');assert(!quietLine.hidden);await go('cave');settle();
    assert(state.ending);
    await go('last');assert(!pending);return;
  }
  if(preview==='portal'){
    assert.equal(windows.children.length,3);assert(!portal.hidden);assert.equal(state.region,1);
    windows.children[2].onclick();assert.equal(state.party.length,1);
    await $('#transfer').onclick();assert.deepEqual(state.party,['Spartan','Navigator']);return;
  }
  if(preview==='arena'){
    assert(!pit.hidden);assert.equal(state.node,'supplies');assert(pit.style.backgroundImage.includes('fracture/Arena.png'));
    const coins=state.coins;
    await $('#duelNow').onclick();$('#cashOut').onclick();assert.equal(state.coins,coins+2);
    await go('roadside');assert(!quietLine.hidden);await go('pass');return;
  }
  for(let i=0;i<3;i++)for(let a=0;a<3;a++)for(let b=0;b<3;b++){
    assert(cast.hidden&&!map.hidden&&state.costume===null&&choice===-1);
    state=journey.start(()=>b*.4,b?'ridge':'storm');scenery();
    assert.equal(place('fight')[0],'迷失之人');assert.equal(actors[0][1],'Plain');
    assert.equal(runner.dataset.clip,'Plain');assert($('#booth').hidden);
    assert.equal($('#region').textContent,'遗忘之地');assert.equal(camera,0);
    world.pointerdown({pointerId:1,clientX:920,button:0,isPrimary:true});
    world.pointermove({pointerId:1,clientX:120});world.pointerup({pointerId:1});
    assert.equal(camera,1600);assert(!$('#center').hidden);snap(0);
    await approach('fight');assert.equal(state.node,'start');
    await go('concept');assert(!cast.hidden&&map.inert);
    $('#troupe').children[i].onclick();draw(clock+=90);
    await $('#depart').onclick();draw(clock+=100);
    assert.equal(state.costume,journey.roles[i].id);assert.equal(runner.dataset.clip,state.costume);
    await go('fight');assert.equal(state.coins,2);
    await go('gate');
    for(let act=1;act<=3;act++){
      const z=journey.setting(state),owner=state.party.at(-1);
      assert.equal(z.owner,owner);assert.equal(state.region,act);
      assert.equal(state.party.length,act);
      assert.equal(state.costume,journey.roles[i].id);
      assert.equal(companions.length,act-1+Number(!!state.follower));
      assert(!('bridge' in route1)&&!('crossing' in route1));
      assert($('#landscape').src===stageArt(state.story.image));
      assert.equal($('#booth').src,src(z.stall));assert.equal($('#shopArt').src,src(z.closeup));
      assert.equal(state.node,'outpost');checkFork(journey.local);const entering=state.fights;
      const first=(a+act)%3;
      const left=first===1?'veteran':'supplies';
      const visit=async k=>{
        const coins=state.coins;
        await go(k);
        if(!pit.hidden){
          assert(!canLook());assert.equal(state.duel.round,0);
          const first=$('#duelNow').onclick;
          await first();await first();assert.equal(state.duel.round,1);
          for(let j=0;j<2;j++)await $('#duelNow').onclick();
          assert.equal(state.coins,coins);
          await $('#duelNow').onclick();$('#cashOut').onclick();
          assert.equal(state.coins,coins+10);assert(pit.hidden);
        }else if(pending){assert(!dialog.hidden);$('#accept').onclick()}
        assert.equal(state.node,k);
      };
      await visit(left);
      assert.deepEqual(journey.next(state),[journey.second[left]]);const atFork=state;
      await approach(left==='veteran'?'supplies':'veteran');assert.equal(state,atFork);
      await visit(journey.second[left]);assert(!quietLine.hidden);
      assert.deepEqual(journey.next(state),['pass']);
      await go('pass');checkFork(journey.later);assert(quietLine.hidden);
      if(a!==2){
        await go('shop');assert(!stall.hidden);assert.equal($('#goods').children.length,3);
        $('#goods').children[b].onclick();$('#buy').onclick();$('#leave').onclick();
        assert(state.bag.includes(z.goods[b].id));
        checkFork(journey.later);
      }
      const right=first===2?'arrows':'trace';
      await visit(right);
      assert.equal(quietLine.hidden,right==='arrows');
      await visit(journey.second[right]);assert.equal(quietLine.hidden,right==='trace');
      await visit('last');assert.equal(state.fights,entering+2+state.won);assert(quietLine.hidden);
      await go('summit');
      assert(pending==='summit'&&dialog.classList.contains('left'));
      if(z.id==='pass'&&i===1)$('#alternative').onclick();else $('#accept').onclick();
      assert.equal(state.node,'summit');assert.equal(state.party.length,act);assert(details.hidden);
      await go('threshold');assert.equal(state.party.length,act);
      if(act<3){
        assert(!portal.hidden&&map.inert);assert($('#transfer').disabled);
        assert.equal(windows.children.length,3);
        const before=state,idx=act===1?a:b,chosen=journey.offers(state)[idx];
        assert.equal(prospects.children.length,3);
        for(const p of previews){
          const drawn=state.pool.find(plan=>plan.stage.id===p.stage.id);
          assert.equal(p.story,drawn.story);assert(p.horizon.style.backgroundImage.includes(arcade?stageArt(drawn.story.image):src(drawn.story.image)));
          p.button.onpointerenter();assert(p.horizon.classList.contains('scene'));p.button.onpointerleave();
          assert.equal(selectedStage,null);assert.equal(state,before);
        }
        await nextAct();assert.equal(state,before);
        windows.children[(idx+1)%3].onclick();windows.children[idx].onclick();
        assert.equal(state,before);assert.equal(selectedStage,chosen.id);
        windows.children[(idx+1)%3].onpointerenter();
        assert.equal(selectedStage,chosen.id);assert(previews[(idx+1)%3].horizon.classList.contains('scene'));
        assert($('#transfer').disabled);await nextAct();assert.equal(state,before);
        windows.children[(idx+1)%3].onpointerleave();
        assert(previews[idx].horizon.classList.contains('scene'));assert(!$('#transfer').disabled);
        const previewed=previews[idx].story;
        await $('#transfer').onclick();assert(portal.hidden&&!map.inert);
        assert.equal(state.story,previewed);assert.equal(prospects.children.length,0);
        assert.equal(journey.setting(state).id,chosen.id);assert.equal(state.party.at(-1),chosen.owner);
      }else{
        assert(portal.hidden&&!details.hidden);assert.equal(state.journal.length,3);
        await $('#resume').onclick();assert.equal(state.node,'start');
      }
    }
  }
`;
  const view='const location={search:'+JSON.stringify(link)+'};';
  return new Function('assert','registered','reducedFlag','return (async()=>{'+prelude+view+source+test+'})()')(assert,ids,reducedFlag);
}
(async()=>{
  for(const motion of [true,false]){
    await exercise(motion,'?gate=classic');await exercise(motion,'?gate=arcade');
    await exercise(motion);await exercise(motion,'?preview=fork');await exercise(motion,'?preview=second');await exercise(motion,'?preview=portal');await exercise(motion,'?preview=arena');
    await exercise(motion,'?preview=exit&story=ridge');await exercise(motion,'?preview=exit&story=storm');
  }
  console.log('PASS 162 complete DOM journeys across three gates, perspective projection, paired lane previews, two mandatory fights per stage, one-way travel, portals, duel and preview entry points');
})().catch(e=>{console.error(e);process.exitCode=1});
