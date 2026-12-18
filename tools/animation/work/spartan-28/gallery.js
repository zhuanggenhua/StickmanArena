(async()=>{
const $=s=>document.querySelector(s),{rigs,clips,meshes,textures}=pack;
const geo=Object.fromEntries(Object.entries(meshes).map(([k,m])=>[k,meshData(m,textures[m.texture])]));
const off=document.createElement('canvas');off.width=624;off.height=444;
const atlas=Object.fromEntries(await Promise.all(Object.entries(textures).map(async([k,x])=>{let im=new Image();im.src=x.url;await im.decode();return [k,im]})));
const rr=new Renderer(off,atlas),modal=$('dialog'),items=[],jump=$('#jump');
let t=0,run=true,last=performance.now(),zoom=null;
const notes=/* @parts */;
$('#info').insertAdjacentHTML('beforebegin','<nav id="lookup"><input type="search" aria-label="查原包" placeholder="搜部件、编号、节点或贴图名"></nav>');
const query=$('#lookup input');
modal.insertAdjacentHTML('beforeend','<nav><select id="node" aria-label="原包节点"></select><select id="mode" aria-label="查看模式"><option>整套</option><option>单看部件</option><option>隐藏部件</option></select></nav><div id="binding"></div>');
const node=$('#node'),mode=$('#mode');
function inspect(){
 const o=zoom.r.draw[node.selectedIndex],ns=zoom.r.nodes,n=ns[o.node],m=meshes[o.mesh];
 const binding=o.mesh.endsWith('-static')?'静态替代，不能验证蒙皮':o.targets.length?'蒙皮目标 '+o.targets.map(k=>k+' '+ns[k].path).join(' · '):'刚性挂接';
 $('#binding').textContent=[n.path+'　父节点 '+(ns[n.parent]?.name||'根'),binding,
 '贴图 '+textures[m.texture].name+' / '+m.name+'　原始层序 '+o.order+'　'+(zoom.clip.channels[n.path]?'有直接待机曲线':'无直接待机曲线')].join('\n');
 paint(zoom,$('dialog canvas'));
}
node.onchange=mode.onchange=inspect;
function paint(i,c){
 viewScale=i.r.name.startsWith("14_")?52:68;const f=drawables(i.r,stockPose(i.r,i.clip,t%i.clip.length),geo);
 if(i===zoom && c!==i.c){
  const selected=i.r.draw[node.selectedIndex].node;
  const visible=f.pieces.some(p=>p.part.node===selected);
  node.title=visible?'当前帧参与绘制':'当前帧未显示';
  if(mode.selectedIndex)f.pieces=f.pieces.filter(p=>(p.part.node===selected)===(mode.selectedIndex===1));
 }
 rr.paint(f);const ctx=c.getContext('2d');ctx.clearRect(0,0,c.width,c.height);ctx.drawImage(off,0,0,c.width,c.height);
}
for(const key of Object.keys(clips).sort()){
 const row=document.createElement('article');$('main').append(row);row.id='g'+key;jump.add(new Option(key+' 组',row.id));
 for(const num of ['01','02','03']){
 const id=key+'_'+num,r=rigs[id],clip=clips[key],box=document.createElement('section');
 box.innerHTML='<span>'+id+'　<small>'+clip.length.toFixed(2)+' s</small></span><canvas width="624" height="444" style="cursor:zoom-in"></canvas>';row.append(box);
 const c=box.lastChild,i={id,r,clip,c};items.push(i);paint(i,c);
 box.insertAdjacentHTML('beforeend','<small></small>');box.lastChild.textContent=notes[id];
 i.text=[id,notes[id],...r.draw.map(o=>r.nodes[o.node].path+' '+meshes[o.mesh].name+' '+textures[meshes[o.mesh].texture].name)].join(' ').toLowerCase();
 c.onclick=()=>{
  zoom=i;$('dialog b').textContent=id+'_PF · '+clip.name;
  node.replaceChildren(...r.draw.map(o=>new Option(o.node+' · '+r.nodes[o.node].name+(o.mesh.endsWith('-static')?'（静态替代）':''),o.node)));
  mode.selectedIndex=0;inspect();modal.showModal();
 };
 }}
jump.onchange=()=>document.getElementById(jump.value)?.scrollIntoView();
$('#closeBtn').onclick=()=>modal.close();modal.onclose=()=>{
 zoom=null;
 const url=new URL(location.href);url.searchParams.delete('piece');history.replaceState(null,'',url);
};
$('#play').onclick=e=>{run=!run;e.target.textContent=run?'暂停':'播放'};
const related={眼睛:'红眼 黄眼 白眼',裤子:'26_ 27_ 30_',靴子:'靴 足甲',鞋:'靴',头发:'头发',衣袖:'袖',上衣:'短衣 衣 白大褂 外套',裙:'裙 腰布',护腕:'护腕 手甲',手套:'手甲 护手'};
function filter(initial=false){
 const q=query.value.trim().toLowerCase(),words=(related[q]||q).split(/\s+/);
 let count=0;
 for(const i of items){
  const box=i.c.parentNode,hit=words.some(w=>i.text.includes(w));
  box.classList.toggle('match',!!q&&hit);if(hit)count++;
 }
 for(const row of document.querySelectorAll('article')){
  row.hidden=!!q&&!row.querySelector('.match');
  row.style.scrollMarginTop=($('header').offsetHeight+4)+'px';
  jump.querySelector('[value="'+row.id+'"]').disabled=row.hidden;
 }
 $('#info').textContent=count+' / 90 套'+(q==='裤子'?'（腿部近例，未确认独立裤装）':'')+'　·　保留同组对照　·　点击查看绑定与拆件　·　待机重放，不含独立特效';
 const url=new URL(location.href);
 if(q)url.searchParams.set('part',q);else url.searchParams.delete('part');
 if(!initial){url.hash='';jump.selectedIndex=0;scrollTo(0,0)}
 history.replaceState(null,'',url);
}
for(const word of ['全部','头发','眼睛','兜帽','衣袖','披风','护腕','裙','裤子','靴子']){
 const btn=document.createElement('button');btn.textContent=word;btn.onclick=()=>{query.value=word==='全部'?'':word;filter()};$('#lookup').append(btn);
}
query.oninput=()=>filter();query.value=new URL(location.href).searchParams.get('part')||'';filter(true);
document.getElementById(location.hash.slice(1))?.scrollIntoView();
const [role,part]=(new URL(location.href).searchParams.get('piece')||'').split('.');
const target=items.find(i=>i.id===role&&i.r.draw.some(o=>String(o.node)===part));
if(target){target.c.click();node.value=part;mode.selectedIndex=1;inspect()}
function tick(now){if(run&&now-last>31){t+=(now-last)*Number($('#speed').value)/1000;last=now;if(zoom)paint(zoom,$('dialog canvas'));else for(const i of items){const b=i.c.getBoundingClientRect();if(b.bottom>0&&b.top<innerHeight)paint(i,i.c)}}if(!run)last=now;requestAnimationFrame(tick)}requestAnimationFrame(tick)
})().catch(e=>document.querySelector('#info').textContent=e.message)
