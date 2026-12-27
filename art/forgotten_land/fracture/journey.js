'use strict';
const media=/*__MEDIA__*/{};
const src=k=>media[k]||k+'.png';
const $=q=>document.querySelector(q);
const map=$('#map'),board=$('#board'),stage=$('#stage'),walker=$('#walker'),runner=$('#walker .sprite');
const paths=$('#paths'),stops=$('#stops'),sign=$('#caption'),dialog=$('#event');
const icon=k=>'<svg aria-hidden="true"><use href="#'+k+'"/></svg>';
const reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
const wait=ms=>new Promise(r=>setTimeout(r,reduced?0:ms));
const art=()=>acts[state.act], geometry=()=>scenes[state.act];
const direct=Number(new URLSearchParams(location.search).get('act'))-1;
let state=start([1,2].includes(direct)?direct:0);
let busy=false,hover=null,prior=null,tip=0,running=false,duelTime=null;
const loc=([x,y])=>({left:x/19.2+'%',top:y/10.8+'%'});
const at=(el,p)=>Object.assign(el.style,loc(p));
const road=i=>i?geometry().lower:geometry().upper;
const idleFrame=t=>Math.floor(t*.012)%12;
for(const k of ['Plain','Spartan','Run','Strike','Recoil','ShieldHit'])
  $('#shell').style.setProperty('--'+k,'url("'+src(k)+'")');
function pose(el,k,f){
  const cols=k==='Strike'?5:4,rows=cols-1;
  if(el.dataset.clip!==k){
    el.style.backgroundImage='var(--'+k+')';el.dataset.clip=k;
    el.style.backgroundSize=cols*100+'% '+rows*100+'%';
  }else if(el.dataset.pose===String(f))return;
  el.dataset.pose=f;
  el.style.backgroundPosition=(f%cols)*100/(cols-1)+'% '+Math.floor(f/cols)*100/(rows-1)+'%';
}
function draw(t){
  if(!map.hidden)pose(runner,running?'Run':'Plain',Math.floor(t*(running ? .016 : .012))%12);
  if(!stage.hidden&&duelTime!==null)duelFrame(t);
  if(!reduced)requestAnimationFrame(draw);
}
function weather(host,type,count){
  host.className='weather '+type;
  const rain=type==='rain',elems=[];
  for(let i=0;i<count;i++){
    const dot=document.createElement('i'), rand=Math.random;
    dot.style.cssText='--x:'+rand()*107+'%;--y:'+rand()*103+'%;--r:'+(rand()*.17+.07)+'cqw;--time:'+(rain ? .48+rand()*.42:3.6+rand()*7)+'s;--off:-'+rand()*12+'s';
    elems.push(dot);
  }
  host.replaceChildren(...elems);
}

function pathIndex(s,side){
  return s.done.length?plan(s,side)[s.done.length-1].index:0;
}
function restPoint(n){
  const offsets={phone:[-65,4],case:[-36,17],light:[-35,7],bottle:[-25,13],rack:[-14,12],port:[-22,9]};
  const d=offsets[n.key]||[0,0];
  return [n.pos[0]+d[0],n.pos[1]+d[1]];
}
function position(){
  const side=state.side??0;
  return state.done.length?restPoint(plan(state,side)[state.done.length-1]):road(side)[0];
}
function hint(str,ms=0){
  clearTimeout(tip);sign.textContent=str;
  if(ms)tip=setTimeout(()=>describe(),ms);
}
function describe(){
  if(busy||state.mode!=='map')return;
  const a=art(),n=target(state,state.side??0);
  if(n.key==='goal')hint('准备就绪　·　点击右侧舞台入场');
  else if(a.before===n.key)hint('先到售票处取票，再选择站内路线');
  else if(a.after===n.key)hint('两路在此汇合　·　去帆下小摊看看');
  else if(state.side!==null)hint('下一站　·　'+encounters[n.key][0]);
  else if(hover!==null)hint(a.roads[hover]+'　/　'+a.routes[hover].map(k=>encounters[k][0]).join('　→　'));
  else hint('点击沿途地点选路，本幕只能走一侧');
}
function highlight(side){
  if(busy||state.mode!=='map')return;
  hover=side;
  for(const element of [...stops.children,...paths.children]){
    const own=element.dataset.side;
    if(own==='both')continue;
    element.classList.toggle('active',side!==null&&Number(own)===side);
    element.classList.toggle('faint',state.side===null&&side!==null&&Number(own)!==side);
  }
  describe();
}
function selectEvents(el,side){
  el.onpointerenter=el.onfocus=()=>highlight(side);
  el.onpointerleave=el.onblur=()=>highlight(null);
  el.onclick=()=>approach(side??state.side??0);
}
function layPath(points,side,canUse,locked){
  if(points.length<2)return;
  const ns='http://www.w3.org/2000/svg';
  const g=document.createElementNS(ns,'g');
  g.dataset.side=side??'both';g.setAttribute('class',locked?'locked':canUse?'open':'faint');
  for(const type of canUse?['thread','glow','way']:['thread']){
    const line=document.createElementNS(ns,'path');
    line.setAttribute('class',type);
    line.setAttribute('d','M'+points.map(p=>p.join(' ')).join('L'));
    if(type==='way')selectEvents(line,side);
    g.append(line);
  }
  paths.append(g);
}
function paintRoads(){
  paths.replaceChildren();
  const a=art(),m=geometry();
  const before=a.before?m.commonIndex:0;
  const last=side=>a.after?m.commonIndex[side]:road(side).length-1;
  const ticket=a.before&&state.done.length===0;
  if(ticket)layPath(m.upper.slice(0,before+1),null,true,false);
  for(const side of [0,1]){
    const blocked=state.side!==null&&state.side!==side;
    const from=Math.max(before,blocked?0:pathIndex(state,side));
    layPath(road(side).slice(from,last(side)+1),side,!blocked&&!ticket,blocked);
  }
  if(a.after)layPath(m.upper.slice(last(0)),null,state.done.includes(a.after),false);
}
function landmark(n){
  const b=document.createElement('button'),goal=n.key==='goal';
  const [title,tag,glyph]=goal?['入场','战斗','cross']:encounters[n.key];
  const visited=state.done.includes(n.key);
  const locked=n.side!==null&&state.side!==null&&state.side!==n.side;
  const ready=target(state,n.side??state.side??0)?.key===n.key;
  b.className='node '+(goal?'goal ':'')+(visited?'visited':locked?'locked':ready?(goal?'ready':'next'):'future');
  b.dataset.side=n.side??'both';
  b.disabled=visited||locked;
  b.setAttribute('aria-label',goal?'进入'+art().name:title+' · '+tag);
  const action=goal?(ready?'进入战斗':art().name):title;
  const extra=goal||visited?'':'<small>'+tag+'</small>';
  b.innerHTML='<span class="zone"></span><span class="medal">'+icon(visited?'check':glyph)+'</span><span class="badge">'+action+extra+'</span>';
  at(b,n.label);
  // Artwork and captions are separate hit areas, with their anchors authored in Blender.
  const hit=b.querySelector('.zone');
  hit.style.left='calc(50% + '+(n.pos[0]-n.label[0])/19.2+'cqw)';
  hit.style.bottom='calc(50% + '+Math.max(0,(n.label[1]-n.pos[1]-60)/19.2)+'cqw)';
  if(!b.disabled){
    selectEvents(b,n.side);
    if(goal||n.side===null)b.onclick=()=>{
      if(ready)approach(state.side??0);
      else hint(state.side===null?'先选择沿途地点，再进入下一段':'先走完已选路线',1800);
    };
  }
  stops.append(b);
}
function refresh(){
  hover=null;paintRoads();stops.replaceChildren();
  const seen=new Set();
  for(const side of [0,1])for(const n of plan(state,side)){
    if(seen.has(n.key))continue;
    seen.add(n.key);landmark(n);
  }
  at(walker,position());
  $('#inventory').innerHTML='<span>'+icon('coin')+'旧币 <b>'+state.bag.coins+'</b></span><span>'+icon('sword')+'力道 <b>'+state.bag.power+'</b></span>';
  $('#undo').disabled=state.done.length===0;
  describe();
}
function mapScene(){
  const a=art();
  $('#landscape').src=src(a.key+'-route');
  $('#landscape').alt=a.name+' · 分岔与汇合';
  $('h1').textContent=a.name;
  $('#banner').textContent=['I','II','III'][state.act];
  $('#future').innerHTML=state.act<2?'<small>下一幕</small>'+acts[state.act+1].name+icon('arrow'):'<small>试演</small> 第三幕';
  map.classList.remove('near','clean','entering');
  $('#clear').setAttribute('aria-pressed','false');
  board.style.transform='none';dialog.hidden=true;
  weather($('#dust'),a.weather==='rain'?'rain':'ash',a.weather==='rain'?48:25);
  pose(runner,'Plain',0);refresh();
}
async function walk(points){
  if(points.length<2||reduced){at(walker,points.at(-1));return;}
  let sum=0;
  const frames=points.map(([x,y],i)=>{
    if(i)sum+=Math.hypot(x-points[i-1][0],y-points[i-1][1]);
    return {...loc([x,y]),offset:sum};
  });
  for(const f of frames)f.offset/=sum;
  running=true;walker.classList.add('running');
  await walker.animate(frames,{duration:Math.min(1580,Math.max(400,sum*1.45)),easing:'linear'}).finished;
  at(walker,points.at(-1));running=false;walker.classList.remove('running');
}
function zoom(p,cx,cy,scale){
  // Keep every edge covered, including when an event sits near the border.
  const clamp=v=>Math.max(1-scale,Math.min(0,v));
  board.style.transform='translate('+clamp(cx-scale*p[0]/1920)*100+'%,'+clamp(cy-scale*p[1]/1080)*100+'%) scale('+scale+')';
}
async function approach(side){
  if(busy||state.mode!=='map'||map.classList.contains('clean'))return;
  const n=target(state,side);if(!n)return;
  busy=true;prior=state;clearTimeout(tip);
  const route=road(side).slice(pathIndex(state,side),n.index+1);
  const foot=restPoint(n);
  route[0]=position();route[route.length-1]=foot;
  state=advance(state,side);
  sign.textContent=n.key==='goal'?'登上舞台':'前往'+encounters[n.key][0];
  for(const node of [...paths.children,...stops.children]){
    if(state.side!==null&&node.dataset.side!=='both'&&Number(node.dataset.side)!==state.side)node.classList.add('locked');
  }
  await walk(route);
  if(n.key==='goal'){await enter(n.pos);return;}
  map.classList.add('near');
  const left=n.pos[0]>960;
  zoom(n.pos,left ? .728 : .272,.60,1.96);
  const [name,tag,glyph,line,options]=encounters[n.key];
  dialog.classList.toggle('left',left);
  $('#eventMeta').innerHTML=icon(glyph)+tag+'　/　旧币 '+state.bag.coins+'　 力道 '+state.bag.power;
  $('#eventName').textContent=name;$('#story').textContent=line;
  $('#choices').replaceChildren();
  options.forEach(([label,description,cost,gain,fx],i)=>{
    const b=document.createElement('button');
    b.disabled=cost+state.bag.coins<0;
    const detail=b.disabled?'旧币不足':fx&&state.bag.fx.includes(fx)?'已有'+traits[fx]+'　力道 +1':description;
    b.innerHTML='<span>'+label+'</span><small>'+detail+'</small>';
    b.onclick=()=>settle(i);
    $('#choices').append(b);
  });
  await wait(310);dialog.hidden=false;busy=false;
}
function settle(index){
  if(busy||state.mode!=='event')return;
  const next=index===null?prior:resolveStop(state,index);
  if(next===state)return;
  state=next;prior=null;dialog.hidden=true;
  map.classList.remove('near');board.style.transform='none';refresh();
}

const fighters=[],ghosts=[];
let flags,impacts,doneDuel=false;
function performer(name,side=false){
  const root=document.createElement('div'),s=document.createElement('span');
  root.className='actor'+(side?' right':'');root.style.top=art().floor+'%';
  s.className='sprite';root.append(s);
  root.setAttribute('role','img');root.setAttribute('aria-label',name);
  $('#actors').append(root);
  return {root,s};
}
function flash(x,y){
  const zone=$('#hit'),paper=flags.includes('paper'),hot=flags.includes('ember');
  const count=12+Math.min(12,state.bag.power*2);
  for(let i=0;i<count;i++){
    const ray=document.createElement('i');
    const angle=(i*137.51)%360,d=2+Math.random()*5;
    const tint=hot?['#ffeaa7','#ff7835','#ffd056']:['#fff6d1','#8cd6fa','#fffdf5'];
    ray.style.cssText='left:'+x+'%;top:'+y+'%;width:'+(paper ? .65 : .8+Math.random()*2.2)+'cqw;height:'+(paper ? .42 : .1)+'cqw;--tone:'+tint[i%3];
    zone.append(ray);
    const a='rotate('+angle+'deg) ';
    const animation=ray.animate([{opacity:1,transform:a+'translateX(.3cqw) scale(.4)'},{opacity:1,transform:a+'translateX('+d*.52+'cqw) scale(1)',offset:.33},{opacity:0,transform:a+'translateX('+d+'cqw) rotate('+(paper?166:0)+'deg) scale(.2)'}],{duration:270+Math.random()*260,easing:'ease-out'});
    animation.finished.then(()=>ray.remove());
  }
  const force=Math.min(.45,.12+state.bag.power*.04);
  $('#shot').animate([0,-1,.76,-.4,.18,0].map(v=>({transform:'scale(1.02) translate('+v*force+'cqw,'+v*force*.44+'cqw)'})),{duration:155});
}
function play(){
  if(state.mode!=='stage')return;
  doneDuel=false;impacts=0;
  $('#hit').replaceChildren();$('#again').disabled=!reduced;
  duelTime=performance.now();
  if(reduced){
    pose(fighters[0].s,'Plain',0);pose(fighters[1].s,art().key==='Station'?'Plain':'Spartan',2);
    fighters[0].root.style.left='33%';fighters[1].root.style.left='67%';
    duelTime=null;doneDuel=true;
  }
}
function duelFrame(t){
  const u=Math.max(0,t-duelTime),[hero,foe]=fighters;
  const station=art().key==='Station';
  const progress=(a,b)=>Math.min(1,Math.max(0,(u-a)/(b-a)));
  const blend=p=>p*p*(3-2*p);
  const strength=Math.min(7,state.bag.power);
  const impactTime=1420;
  const echo=flags.includes('pulse');
  const kick=blend(progress(impactTime,1670))*(4.2+strength*1.25)+(echo?blend(progress(1680,1900))*3:0);
  const heroX=33+27.8*blend(progress(230,755))-14.8*blend(progress(2060,2390));
  const foeX=67+kick;
  hero.root.style.left=heroX+'%';foe.root.style.left=foeX+'%';
  const moving=u>225&&u<690, striking=u>=690&&u<2024;
  const clip=moving?'Run':striking?'Strike':'Plain';
  const frame=striking?Math.min(19,Math.floor((u-690)*.015)):idleFrame(t);
  pose(hero.s,clip,frame);
  const recoil=u>=impactTime&&u<(echo?2390:2170);
  const hitStart=echo&&u>1680?1680:impactTime;
  pose(foe.s,recoil?(station?'Recoil':'ShieldHit'):(station?'Plain':'Spartan'),recoil?Math.min(11,Math.floor((u-hitStart)*.016)):idleFrame(t+230));
  for(const [i,g] of ghosts.entries()){
    g.root.style.left=heroX-(i+1)*(moving?3.4:1.8)+'%';
    g.root.style.opacity=String((.42-.13*i)*progress(245,505)*(1-progress(1470,1710)));
    pose(g.s,clip,frame);
  }
  if(!impacts&&u>=impactTime){flash(65,art().floor-12);impacts++;}
  if(echo&&impacts===1&&u>=1680){flash(foeX-2,art().floor-12);impacts++;}
  if(!doneDuel&&u>2390){doneDuel=true;$('#again').disabled=false;}
}
function prepareStage(){
  const a=art();
  $('#art').src=src(a.key);$('#art').alt=a.name+' · 演出预览';
  $('#act').textContent='第'+a.number+'幕　/　演出预览';
  $('#name').textContent=a.name;
  $('#exit span').textContent=state.act===2?'重新启程':'下一幕 · '+acts[state.act+1].name;
  flags=state.bag.fx;
  $('#loadout').textContent=['力道 '+state.bag.power,...flags.map(f=>traits[f])].join('　·　');
  $('#actors').replaceChildren();fighters.length=ghosts.length=0;
  if(flags.includes('echo')&&!reduced){
    for(let i=0;i<2;i++){
      const ghost=performer('残影');ghost.root.style.opacity=0;
      ghost.root.setAttribute('aria-hidden','true');ghost.s.style.filter='drop-shadow(0 0 .53cqw #90e9ff)';
      ghosts.push(ghost);
    }
  }
  fighters.push(performer('主角 · 抽象的人形'),performer(a.key==='Station'?'对手 · 人形':'对手 · 斯巴达舞装',true));
  weather($('#local'),a.weather,a.key==='Station'?104:32);
  return $('#art').decode().catch(()=>{});
}
async function curtain(change){
  if(reduced){change();return;}
  const veil=$('#curtain');veil.style.visibility='visible';
  const sweep=veil.animate([{transform:'translateY(-105%)'},{transform:'translateY(0) scaleY(1.25)',offset:.44},{transform:'translateY(0) scaleY(1.25)',offset:.56},{transform:'translateY(106%)'}],{duration:530,easing:'ease-in-out'});
  await wait(265);change();await sweep.finished;veil.style.visibility='hidden';
}
async function enter(p){
  const ready=prepareStage();map.classList.add('entering');
  zoom(p,.5,.6,3.26);
  await Promise.all([ready,wait(400)]);
  await curtain(()=>{stage.hidden=false;map.hidden=true;play();});
  busy=false;
}
async function leave(reset){
  if(busy||state.mode!=='stage')return;
  busy=true;duelTime=null;
  state=reset?start(state.act,state.base):nextAct(state);
  prior=null;mapScene();
  await $('#landscape').decode().catch(()=>{});
  await curtain(()=>{stage.hidden=true;map.hidden=false;$('#hit').replaceChildren();});
  busy=false;describe();
}
function restart(){
  if(busy)return;
  if(state.mode==='event'){settle(null);return;}
  if(state.mode==='stage'){leave(true);return;}
  state=start(state.act,state.base);prior=null;refresh();
}
$('#undo').onclick=restart;
$('#cancel').onclick=()=>settle(null);
$('#exit').onclick=()=>leave(false);
$('#redo').onclick=()=>leave(true);
$('#again').onclick=()=>{if(!busy)play();};
$('#clear').onclick=()=>{
  if(busy)return;
  const hide=map.classList.toggle('clean');
  $('#clear').setAttribute('aria-pressed',String(hide));
  $('#clear').title=hide?'恢复选路':'纯场景';
};
$('#fullbtn').onclick=async()=>{
  try{if(document.fullscreenElement)await document.exitFullscreen();else await document.documentElement.requestFullscreen();}
  catch{hint('当前浏览器不支持全屏，可打开离线版查看',2300);}
};
document.addEventListener('keydown',e=>{
  if(busy)return;
  if(e.key==='Escape'&&map.classList.contains('clean')){$('#clear').click();return;}
  if(e.key==='Escape'&&state.mode!=='map'){restart();return;}
  if(state.mode!=='map'||map.classList.contains('clean'))return;
  if(e.key==='Backspace'){e.preventDefault();restart();}
  if(['ArrowUp','ArrowDown','ArrowRight'].includes(e.key)){
    const side=e.key==='ArrowDown'?1:0;
    const next=$('.node.next[data-side="'+side+'"]')||$('.node.next')||$('.node.ready');
    if(next){e.preventDefault();next.focus();}
  }
});
mapScene();draw(0);
