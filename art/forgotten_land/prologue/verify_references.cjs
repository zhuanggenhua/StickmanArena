// Gallery behavior without a browser or image capture. Run via node verify_references.cjs.
'use strict';
const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path');
const read=f=>fs.readFileSync(path.join(__dirname,f),'utf8');
const gallery=read('references.html');
const {URL}=require('node:url');
const viaFile=read('Prologue-Offline.html');
const start=viaFile.lastIndexOf('const page='),end=viaFile.lastIndexOf('.replace("HotGates.png"');
assert(start>0&&end>start);
assert(JSON.parse(viaFile.slice(start+'const page='.length,end))===gallery,'offline book differs');
const originalURLs=[...gallery.matchAll(/<a href="(https?:[^"]+)"/g)].map(m=>new URL(m[1].replaceAll('&amp;','&')));
assert(originalURLs.length>=200);
const compact=gallery.replace(/base64,[^"]+/g,'embedded');
class El{
 constructor(text=''){this.textContent=text;this.dataset={};this.attrs={};this.children=[];this.nodes={};this.open=false}
 querySelector(k){return this.nodes[k]||null}
 querySelectorAll(k){return this.nodes[k]||[]}
 append(...a){this.children.push(...a);for(const el of a)if(el.className)this.nodes['.'+el.className]=el}
 replaceChildren(...a){this.children=a}
 setAttribute(k,v){this.attrs[k]=v}
 addEventListener(k,v){this[k]=v}
 cloneNode(){return Object.assign(new El,this)}
 showModal(){this.open=true}
 close(){this.open=false}
 click(){this.onclick()}
 closest(){return this}
}
function trial(protocol,hash){
 const nodes={};
 for(const [,id] of compact.matchAll(/ id="([^"]+)"/g))nodes['#'+id]=Object.assign(new El,{id});
 const figs=[...compact.matchAll(/<figure data-work="([^"]+)" id="([^"]+)">([\s\S]*?)<\/figure>/g)].map(([,work,id,src])=>{
   const f=nodes['#'+id];f.dataset.work=work;
   f.nodes.button=new El;f.nodes.img=new El;f.nodes.img.src=id;
   for(const name of ['p','h3'])f.nodes[name]=new El(src.split('<'+name+'>')[1].split('</')[0]);
   f.nodes.a=[...src.matchAll(/<a href=/g)].map(()=>new El);
   f.nodes['.links']=new El;
   f.nodes['.links'].append=el=>{f.nodes['.pin']=el};
   return f;
 });
 const entries=[...compact.matchAll(/<li data-tags="([^"]+)"/g)].map(([,tags])=>Object.assign(new El,{dataset:{tags}}));
 const nav=[...compact.split('<nav')[1].split('</nav>')[0].matchAll(/href="(#[^"]+)"/g)].map(([,hash])=>Object.assign(new El,{hash}));
 const online=[new El],map={'figure':figs,'nav a':nav,'#catalog li':entries,'[data-online]':online};
 const el=s=>nodes[s]||map[s]?.[0];
 const document={querySelector:el,querySelectorAll:s=>map[s]||[],createElement:()=>new El,getElementById:id=>nodes['#'+id]};
 const script=compact.split('<script>')[1].split('</script>')[0];
 new Function('window','document','location',script)(new El,document,{protocol,hash});
 assert.equal(figs.length,76);assert.equal(entries.length,44);assert.equal(online[0].hidden,protocol!=='http:');
 assert.equal(el('#catalog').open,hash==='#catalog');
 el('nav a').click();assert(el('#catalog').open);
 for(const value of ['LIVE A LIVE','单挑','雪居之地']){
  const lookup=el('#lookup');lookup.value=value;lookup.oninput();
  assert(entries.some(e=>!e.hidden));assert(entries.some(e=>e.hidden));
 }
 figs[0].nodes.button.click();assert(el('#lightbox').open);assert.equal(el('#big').src,figs[0].id);
 el('#prev').click();assert.equal(el('#big').src,figs.at(-1).id);
 el('#next').click();assert.equal(el('#big').src,figs[0].id);
 el('#exit').click();assert(!el('#lightbox').open);
 for(const f of figs){f.nodes.button.click();assert.equal(el('#big').src,f.id);el('#exit').click()}
 el('#scene-A').nodes['.pin'].click();assert(el('#compare').disabled);
 el('#scene-B').nodes['.pin'].click();assert(el('#side').open);assert.equal(el('#twins').children.length,2);
 el('#single').click();el('#empty').click();assert(el('#pairbar').hidden);
}
trial('http:','#catalog');trial('blob:','#arena');trial('file:','#portals');
console.log('PASS offline gallery equals source, '+originalURLs.length+' valid-format URLs, 44 index entries, search, 76 previews, navigation and A/B selection in simulated DOM');
