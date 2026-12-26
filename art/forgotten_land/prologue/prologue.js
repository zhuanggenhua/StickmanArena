'use strict';
const media=/*__MEDIA__*/{};
const query=typeof location==='undefined'?'':location.search;
const arcade=!/[?&]gate=classic(?:&|$)/.test(query);
const riftHall=arcade&&!/[?&]gate=arcade(?:&|$)/.test(query);
// A fixed long-lens Blender shot, read through a travelling 1920px window.
// Invert the original orthographic camera at the known floor elevation, then
// apply the same pinhole divide as Blender. Keep UI in screen space.
function lensPoint(name,[x,y],z=0){
  const {f,angle,px,width}=lensData[name],a=angle*Math.PI/180;
  const scale=f/(f+(540-y)/Math.tan(a)-z*px/Math.sin(a));
  return [width/2+(x-width/2)*scale,540+(y-540)*scale,scale];
}
function trackHeight(name,x,y){
  if(name==='MistPass')return (597-y)*.017;
  if(name==='Terminus')return (600-y)*.009;
  if(name==='Courtyard'){
    if(x>=5650)return Math.round(10*Math.max(0,Math.min(1,(x-5900)/230)))*.5;
    const h=Math.max(0,Math.min(1,(x-1300)/270,(2390-x)/340),Math.min(1,(x-3930)/460,(5190-x)/460));
    return Math.round(4*h*(y<562?2:-.76))*.5;
  }
  if(name==='Verge')return x<823?0:x<=1454?1.84:x<=1828?.18:x<=2411?3.79:x<=2820?1.51:5.98;
  if(name==='HotGates'||name==='StormGates')return y>610&&(x>1300&&x<2360||x>3960&&x<5140)?-.23:0;
  return 0;
}
function projectVerge(p){
  const [x,y]=lensPoint('Verge',p,trackHeight('Verge',...p));
  return [Math.round(x),Math.round(y)];
}
function actorAt(el,p){
  at(el,p);
  const name=state.region?state.story.image:'Verge';
  const [x,y]=state.region?[p[0]/zoom,(p[1]+trimY)/zoom]:p;
  const {f,angle,px}=lensData[name],a=angle*Math.PI/180;
  const z=trackHeight(name,x,y);
  el.style.scale=String((f+(y-540)/Math.tan(a))/(f-z*px/Math.sin(a)));
}
function stageArt(key){
  return lensArt[key]&&!coastPlates[key]?lensArt[key]:src(key);
}

const src=k=>media[k]||sources[k]+'.png';
const $=q=>document.querySelector(q);
const shell=$('#shell'),cast=$('#cast'),map=$('#map'),board=$('#board'),walker=$('#walker');
const runner=$('#walker .sprite'),veteran=$('#old .sprite'),paths=$('#paths'),stops=$('#stops');
const sign=$('#caption'),dialog=$('#event'),stall=$('#market'),details=$('#details');
const icon=k=>'<svg aria-hidden="true"><use href="#'+k+'"/></svg>';
const reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
const wait=ms=>new Promise(r=>setTimeout(r,reduced?0:ms));
const feet=[490,960,1430],figures=[];
const world=$('#world'), extras=$('#figures');
const loc=([x,y])=>({left:x/19.2+'cqw',top:y/10.8+'%'});
const at=(el,p)=>Object.assign(el.style,loc(p));
// A preview link pins only the first visit. Restart always draws a fresh journey.
const previewStory=typeof location==='undefined'?'':(location.search.match(/[?&]story=(ridge|storm)(?:&|$)/)?.[1]||'');
let state=journey.start(Math.random,previewStory),choice=-1,hover=-1,focusKey=null,busy=false,pending=null,running=false,trail=null;
let selected=-1,dialogType=null,toastTimer=0,lastDraw=-80;
let camera=0,goal=0,stage=ground,drag=null,suppressClick=false;
const actors=[],companions=[];
let stand=coastStand;
const pit=$('#pit'),portal=$('#destinations'),windows=$('#windows');
const preview=typeof location==='undefined'?'':(location.search.match(/[?&]preview=(arena|portal|fork|second|exit)(?:&|$)/)?.[1]||'');
let selectedStage=null,inspected=-1,doorTime=-2;
const coast=createCoast($('#coast'),$('#landscape'));
const previews=[];
const actName=()=>['序幕','第一幕','第二幕','第三幕'][state.region];
const locationName=()=>journey.setting(state)?.name||'选择舞装后揭晓';
// Sample each companion at its own position on the lane, including steep ramps.
function laneY(x,y,probe){
  let closest=Infinity,result=y;
  for(const [k,{points}] of Object.entries(route1)){
    if(x<points[0][0]||x>points.at(-1)[0])continue;
    const height=atX=>{
      const n=points.findIndex(([u])=>u>=atX);
      if(n<1)return n<0?points.at(-1)[1]:points[0][1];
      const [a,b]=points[n-1],[c,d]=points[n];return b+(d-b)*(atX-a)/(c-a);
    };
    const d=Math.abs(height(x)-y);
    if(d<closest){closest=d;result=height(probe)}
  }
  return result;
}
function march(p){
  actorAt(walker,p);
  for(let i=0;i<companions.length;i++){
    const [x,y]=p;
    const step=Math.min(91,Math.max(67,(x-54)/3));
    const u=Math.max(48,x-(i+1)*step);
    actorAt(companions[i].root,[u,laneY(x,y,u)+((i%2)?13:-8)]);
  }
}
function lock(v){busy=v;shell.classList.toggle('busy',v)}
function toast(mark,words){
  const el=$('#toast');el.innerHTML=icon(mark)+words;el.hidden=false;
  clearTimeout(toastTimer);toastTimer=setTimeout(()=>{el.hidden=true},1900);
}
function backdrop(k){$('#surround').style.backgroundImage='url("'+src(k)+'")'}
function pose(el,k,f=0){
  if(el.dataset.clip!==k){
    el.style.backgroundImage='var(--'+k+')';el.dataset.clip=k;
    el.style.backgroundSize='400% 300%';
  }else if(el.dataset.pose===String(f))return;
  el.dataset.pose=f;el.style.backgroundPosition=(f%4)*100/3+'% '+Math.floor(f/4)*50+'%';
}
const frame=(ms,period)=>Math.floor(ms*12/period)%12;
function draw(t){
  if(!reduced)requestAnimationFrame(draw);
  if(!reduced&&t-lastDraw<30)return;
  if(!running&&camera!==goal)position(Math.abs(camera-goal)<.8?goal:camera+(goal-camera)*(1-Math.exp(-(t-lastDraw)/108)));
  lastDraw=t;
  if(!cast.hidden)journey.roles.forEach((r,i)=>pose(figures[i],r.id,frame(t,r.idleMs)));
  else if(!portal.hidden){
    for(const {role,el} of previews)pose(el,role.id,frame(t,role.idleMs));
  }else {
    const r=journey.role(state);
    pose(runner,running?r.run:r.id,frame(t,running?r.runMs:r.idleMs));
    if(state.region)pose(veteran,'Veteran',frame(t+480,1000));
    if(!pit.hidden){
      pose($('#performer .sprite'),r.id,frame(t,r.idleMs));
      const enemy=journey.rounds[state.duel?.round];
      if(enemy)pose($('#challenger .sprite'),enemy.id,frame(t+320,1000));
    }
    for(const {el,role,offset} of companions)pose(el,running&&role.run?role.run:role.id,
      frame(t+offset,running&&role.run?role.runMs:role.idleMs));
    for(const [el,k,offset] of actors)pose(el,k,frame(t+offset,1000));
  }
  drawLights(t);
}
// World light is drawn in map coordinates under the labels. Sparks for the
// cast, purchases and scene transitions stay in screen coordinates.
const sky=$('#weather').getContext('2d'),front=$('#light').getContext('2d');
const glows=new Map(),sparks=[];
function glow(c,x,y,w,h,color,alpha){
  if(alpha<=0)return;
  if(!glows.has(color)){
    const stamp=document.createElement('canvas');stamp.width=stamp.height=128;
    const s=stamp.getContext('2d'),g=s.createRadialGradient(64,64,0,64,64,64);
    for(const [r,a] of [[0,'ff'],[.2,'94'],[.55,'30'],[1,'00']])g.addColorStop(r,color+a);
    s.fillStyle=g;s.fillRect(0,0,128,128);glows.set(color,stamp);
  }
  c.globalAlpha=Math.min(1,alpha);c.drawImage(glows.get(color),x-w,y-h,w*2,h*2);
}
function shard(c,x,y,size,angle,color,opacity){
  c.save();c.globalAlpha=Math.max(0,Math.min(1,opacity));
  c.translate(x,y);c.rotate(angle);c.fillStyle=color;
  c.beginPath();c.moveTo(0,-size);c.lineTo(.38*size,0);c.lineTo(0,size);c.lineTo(-.38*size,0);c.fill();c.restore();
}
function scatter(x,y,color,count=24,travel=1){
  if(reduced)return;
  const time=performance.now();
  for(let n=0;n<count;n++){
    const a=Math.random()*Math.PI*2,v=(60+Math.random()*148)*travel;
    sparks.push({x,y,dx:Math.sin(a)*v,dy:(Math.cos(a)-.88)*v,size:Math.random()*5+2,
      color,start:time+Math.random()*65,life:520+Math.random()*570});
  }
}
function motes(c,t,count){
  for(let i=1;i<=count;i++){
    const f=(t*(.042+.006*(i%9))+i*.618)%1;
    const x=i*557%1960-20+Math.sin(t*.93+i)*22,y=1060-f*1040;
    const opacity=Math.sin(f*Math.PI)*(.4+.32*Math.cos(t*2.3+i));
    if(i%6===0)glow(c,x,y,11,11,'#ffd483',opacity*.66);
    shard(c,x,y,1.8+(i%5)*.95,t*.56+i,i%3?'#fff2bb':'#e3fcff',opacity);
  }
}
// The contact beam terminates at the base-light rendered in Verge.blend.
function beacon(x,y,t){
  const wave=.5+.5*Math.sin(2.6*t);
  glow(sky,x,y-200,190,610,'#ffbe55',.15+.08*wave);
  glow(sky,x,y-238,48,575,'#ffe582',.52+.12*wave);
  glow(sky,x,y,190,28,'#ffd266',.84);
  sky.save();sky.translate(x,y);
  const color=sky.createLinearGradient(0,0,0,-y);
  color.addColorStop(0,'#fffceb');color.addColorStop(.25,'#ffe792ea');color.addColorStop(1,'#ffd97a55');
  sky.fillStyle=color;
  for(let i=-6;i<=6;i++){
    const dx=i*(5+.8*Math.sin(t*1.7+i)),r=i===0?8:1+i%3*.36;
    sky.globalAlpha=i===0?.95:.45+.29*Math.sin(t*3+i);
    sky.beginPath();sky.moveTo(dx-r,0);sky.lineTo(dx-2*r,-y);sky.lineTo(dx+2*r,-y);sky.lineTo(dx+r,0);sky.fill();
  }
  sky.lineWidth=2;
  for(let i=0;i<3;i++){
    const f=(t*.57+i/3)%1;
    sky.globalAlpha=(1-f)*.9;sky.strokeStyle='#fffab0';
    sky.beginPath();sky.ellipse(0,0,38+f*99,9+23*f,0,0,Math.PI*2);sky.stroke();
  }
  for(let i=1;i<62;i++){
    const f=(t*(.18+.015*(i%9))+i*.618)%1,dx=Math.cos(f*6+i*7.8)*(77-45*f);
    shard(sky,dx,-f*520,1.6+(i%7),t+i,'#ffeaaa',Math.sin(Math.PI*f)**.6);
  }
  sky.restore();
}
function coastWeather(t){
  // Slanting rain is in screen space. Its touch points follow the actual road in world space.
  if(state.story.id==='storm'){
    sky.save();
    sky.strokeStyle='#c3e0e8';
    for(let layer=0;layer<2;layer++){
      sky.beginPath();sky.lineWidth=layer?1.45:.8;sky.globalAlpha=layer?.24:.18;
      for(let i=0;i<(layer?68:180);i++){
        const u=(t*(.64+layer*.41+i%7*.033)+i*.4831)%1;
        const x=(i*733+layer*131+480-u*420)%2150-110,y=u*1160-40;
        sky.moveTo(x,y);sky.lineTo(x-(layer?11:6),y+(layer?30:14));
      }
      sky.stroke();
    }
    for(let i=1;i<80;i++){
      const leg=longMap.legs[i%longMap.legs.length],j=(i*23)%(leg.points.length-1);
      const p=leg.points[j],q=leg.points[j+1],f=(i*.485+t*1.78)%1;
      const x=p[0]+(q[0]-p[0])*(i*.668%1)-camera,y=p[1]+(q[1]-p[1])*(i*.668%1)+Math.sin(i)*23;
      if(x<0||x>1920)continue;
      sky.globalAlpha=(1-f)*.35;sky.beginPath();sky.ellipse(x,y,1+f*16,.6+f*4,0,0,Math.PI*2);sky.stroke();
    }
    sky.restore();
  }
  // Signal the changed battlefield with a fire near the guard.
  if(state.ending&&!state.history.includes('last')){
    const [x,y]=nodePoint('last');
    glow(sky,x-camera+80,y-92,91,169,'#ffa330',.48+.11*Math.sin(t*5));
    for(let n=0;n<22;n++){
      const f=(t*.74+n*.394)%1;
      shard(sky,x-camera+80+Math.sin(n)*34+f*46,y-27-f*163,2+n%5,.55,'#ffd573',1-f);
    }
  }
  if(state.region&&!state.history.includes('shop')){
    const [x,y]=longMap.counter;
    glow(sky,x-camera,y-94,130,75,'#ffb94b',.11+.05*Math.cos(t*3.6));
  }
}
function seaWind(t){
  coastWeather(t);
  for(const [worldX,y] of [[1599,299],[2739,513],[3033,493],[4777,685],[6100,433],[6512,391]].map(p=>project(p,p[0]===4777?2.2:3.16))){
    const x=worldX-camera;
    if(x< -80||x>2000)continue;
    glow(sky,x,y-17,64,97,'#ff8331',.54+.09*Math.sin(t*6+worldX*.01));
    for(let i=0;i<6;i++){
      const f=(i*.37+t*1.56)%1,lean=f*(24+10*Math.sin(t*5+i));
      glow(sky,x-lean+Math.cos(i*2)*9,y-7-39*f,11-5*f,28-9*f,i%2?'#ff922e':'#ffcc69',.63*(1-f));
    }
    for(let i=0;i<9;i++){
      const u=(i*.41+t*(.74+.06*(i%3)))%1;
      shard(sky,x-54*u+9*Math.cos(i+t),y-111*u,1.9+i%3,-.36,'#ffd070',1-u);
    }
  }
  for(let n=0;n<(state.story.id==='storm'?8:90);n++){
    const f=(n*.616+t*(.056+.004*(n%9)))%1;
    const y=80+n*113%899-62*f+Math.sin(.98*t+n)*15;
    shard(sky,2000*f-40,y,1+n%6,1.14+Math.sin(t+n)*.18,n%5?'#ffc472':'#ff4c26',Math.sin(f*Math.PI)*.56);
  }
  // Long slanting shadows only on the high path above the cave.
  const proximity=Math.max(0,1-Math.abs(camera+960-4600*zoom)/1100);
  if(proximity>0){
    sky.save();sky.globalCompositeOperation='source-over';sky.globalAlpha=proximity*.4;sky.strokeStyle='#291614';sky.lineWidth=2;
    for(let i=0;i<53;i++){
      const f=(t*.4+.618*i)%1, x=4650*zoom-camera+(i*61%1260)-470-f*615,y=f*404-80;
      sky.beginPath();sky.moveTo(x,y);sky.lineTo(x+33,y-22);sky.stroke();
    }
    sky.restore();
  }
}
function drawLights(ms){
  const t=ms*.001;
  front.clearRect(0,0,1920,1080);
  front.globalCompositeOperation='lighter';
  if(!cast.hidden){
    motes(front,t,69);
    for(let i=0;i<3;i++){
      const x=feet[i],on=hover===i||choice===i,c=journey.roles[i].color;
      glow(front,x,688,190,19,c,on ? .7 : .18);
      if(!on)continue;
      glow(front,x,687,227,93,c,.21+.055*Math.cos(3*t));
      for(let j=0;j<36;j++){
        const f=(t*.56+j*.381)%1,r=138*(.77+f*.38);
        const u=x+r*Math.sin(j*22+t+f),v=688-385*f;
        const a=(1-f)*(.68+.24*Math.cos(j+t));
        shard(front,u,v,j%3+2.5,.12*Math.sin(j+t),c,a);
        if(j%5===0)glow(front,u,v,10,10,c,a*.62);
      }
    }
  }else if(!portal.hidden){
    const focused=inspected;
    for(const [i,{role}] of previews.entries()){
      const x=feet[i],on=i===focused;
      glow(front,x,690,165,17,role.color,on ? .64:.2);
      for(let j=0;j<(on?24:8);j++){
        const f=(j*.381+t*(.28+(j%4)*.028))%1;
        const u=x+Math.sin(14*j+t*.51+f*.7)*(116+24*f);
        shard(front,u,688-333*f,1.8+j%4,.3*t,role.color,(on ? .82:.44)*Math.sin(f*Math.PI));
      }
    }
  }else{
    sky.clearRect(0,0,1920,1080);sky.globalCompositeOperation='lighter';
    if(state.region){
      if(journey.setting(state).id==='pass'){
        if(pit.hidden&&stall.hidden)coast.paint(t);
        seaWind(t);
      }
      else{
        const night=['mist','rail'].includes(state.story.id);
        motes(sky,t,night?36:14);
        sky.save();sky.globalCompositeOperation='source-over';
        for(let i=0;i<(night?39:28);i++){
          const v=(t*(.038+i%5*.009)+i*.363)%1;
          const x=(i*737+v*374+Math.cos(t*.8+i)*44)%2144-100;
          shard(sky,x,v*1110,3+(i%6),i+t*.98,night?'#e98446':'#fff3d2',.69*Math.sin(v*Math.PI));
        }
        sky.restore();
      }
      if(camera>longMap.width-2610)paintDoor(t);
    }else{
      motes(sky,t,67);
      if(!state.costume&&camera<1510)beacon(ground.light[0]-camera,ground.light[1],t);
      if(camera>1280){
        const [x,y]=ground.exit;
        glow(sky,x-camera,y-164,120,268,'#81e8ff',.17+.09*Math.cos(t*2.1));
        for(let i=0;i<24;i++){
          const f=(t*.28+i*.62)%1;
          shard(sky,x-camera+Math.sin(i+t)*96,y-280*f,3+i%4,.1,'#c9faff',Math.sin(Math.PI*f));
        }
      }
    }
    if(focusKey){
      const [x,y]=anchor(focusKey);
      glow(sky,x-camera,y,129,25,'#ffcd6a',.61);
      for(let i=0;i<12;i++){
        const f=(i*.41+t*.49)%1;
        shard(sky,x-camera+83*Math.cos(i*7.42+t*.5),y-125*f,4+2*(i%2),.31,'#ffe9b0',1-f);
      }
    }
    if(running&&trail){
      for(let i=0;i<11;i++){
        const [x,y]=trace(trail,(ms-trail.start-27*i)/trail.duration);
        if(!i)glow(sky,x-camera,y,46,12,'#fed184',.52);
        shard(sky,x-camera+Math.sin(44*i)*15,y-i*3,3,.8,'#ffe7b2',1-i/11);
      }
    }
  }
  for(let i=sparks.length-1;i>=0;i--){
    const p=sparks[i],f=(ms-p.start)/p.life;
    if(f>=1){sparks.splice(i,1);continue}
    if(f<0)continue;
    const e=1-(1-f)**3,x=p.x+p.dx*e,y=p.y+p.dy*e+f*f*65;
    glow(front,x,y,p.size*2,p.size*2,p.color,(1-f)*.78);
    shard(front,x,y,p.size*(1-f*f),f*4,p.color,1-f);
  }
  front.globalAlpha=sky.globalAlpha=1;
}

async function fade(change,gold=false){
  if(reduced){change();return}
  const veil=$('#veil');
  veil.style.background=gold?'radial-gradient(ellipse at 86% 39%,#fffef6,#ffebbc 49%,#ffdb9c)':'#071724';
  await veil.animate([{opacity:0},{opacity:1}],{duration:gold?375:270,easing:'ease-in'}).finished;
  veil.style.opacity='1';change();
  await veil.animate([{opacity:1},{opacity:0}],{duration:550,easing:'ease-out'}).finished;
  veil.style.opacity='0';
}
function buildCast(){
  journey.roles.forEach((r,i)=>{
    const b=document.createElement('button');
    b.className='role';b.style.left=feet[i]/19.2+'%';
    b.style.setProperty('--tone',r.color);b.style.setProperty('--delay',i*.09+'s');
    b.setAttribute('aria-label',r.name+'，'+r.gift);
    b.innerHTML='<span class="actor'+(i===2?' right':'')+'"><span class="sprite"></span></span>'+
      '<span class="sigil">'+icon('mark')+'</span><span class="castName">'+r.name+'</span>'+
      '<span class="bonus">'+icon(r.mark)+'第一幕 · '+journey.home(r.id).name+'</span>';
    const sprite=b.querySelector('.sprite');figures.push(sprite);pose(sprite,r.id);
    b.onpointerenter=b.onfocus=()=>{hover=i};b.onpointerleave=b.onblur=()=>{hover=-1};
    b.onclick=()=>pick(i);$('#troupe').append(b);
  });
}
function pick(i){
  if(busy||cast.hidden||i<0||i>2)return;
  choice=i;
  const r=journey.roles[i];scatter(feet[i],672,r.color,26,.76);
  renderCast();
}
function renderCast(){
  for(const [i,b] of [...$('#troupe').children].entries()){
    b.classList.toggle('picked',choice===i);b.setAttribute('aria-pressed',String(choice===i));
  }
  const r=journey.roles[choice],button=$('#depart');
  button.disabled=!r;button.innerHTML=r?'以「'+r.name+'」出发 '+icon('arrow'):'请选择一套舞装';
  $('#reset').hidden=$('#clear').hidden=true;
}
async function depart(){
  if(busy||choice<0||cast.hidden)return;
  lock(true);
  const r=journey.roles[choice];
  scatter(feet[choice],610,r.color,72,1.4);
  await wait(260);
  await fade(()=>{
    state=journey.dress(state,r.id);cast.hidden=true;map.inert=false;
    $('#reset').hidden=$('#clear').hidden=false;
    const pre=document.createElement('img');pre.src=src(state.plans[0].story.image);pre.decode().catch(()=>{});
    renderMap();scatter(point()[0]-camera,point()[1]-32,r.color,45);
    toast(r.mark,'舞装成形　·　'+r.name);
  },true);
  lock(false);
}
$('#depart').onclick=depart;
// One viewport is always 1920 world units across. Routes keep their native scale.
ground.points=ground.points.map(projectVerge);
ground.light=projectVerge(ground.light);ground.exit=projectVerge(ground.exit);
const route0={};
for(const [i,key] of ['concept','fight','gate'].entries()){
  const from=['start','concept','fight'][i];
  route0[key]={points:ground.points.slice(ground.stops[from],ground.stops[key]+1)};
}
const zoom=1.15,trimY=110;
let longMap,route1,skirmish;
function project([x,y],elevation){
  const scene=state.story.image;
  const [u,v]=lensPoint(scene,[x,y],elevation??trackHeight(scene,x,y));
  return [Math.round(u*zoom),Math.round(v*zoom)-trimY];
}
function makeRoutes(){
  longMap={width:Math.round(passage.width*zoom),height:1080,
    counter:project(passage.counter),legs:passage.legs.map(l=>({...l,points:l.points.map(p=>project(p))}))};
  route1=Object.fromEntries(longMap.legs.map(leg=>[leg.key,leg]));
  function splitLane(key,first,last,source=key){
    const pts=route1[source].points;
    if(key!==source)delete route1[source];
    route1[key]={points:pts.slice(0,first+1),stop:first};
    route1[journey.second[key]]={points:pts.slice(first),stop:last-first};
  }
  splitLane('veteran',7,11);
  splitLane('supplies',7,11);
  splitLane('arrows',5,8);
  splitLane('trace',5,8,'cave');
  // After the first confrontation the party walks up to the shared stall.
  // Do not count the approach as a second encounter or require opening the market.
  skirmish=route1.pass.points.at(-1);
  const approachShop=route1.shop.points.slice(0,-1);
  route1.pass={points:route1.pass.points.concat(approachShop.slice(1))};
  route1.shop={points:route1.shop.points.slice(-2)};
  // Stop before the threshold so the host, party and open door have distinct footprints.
  route1.summit={points:route1.summit.points.slice(0,4)};
  at($('#booth'),longMap.counter);actorAt($('#old'),speakerFoot('veteran'));
}
const speakerFoot=key=>{
  const p=route1[key].points.at(-1);
  const pts=route1[journey.second[key]]?.points;
  if(!pts)return p;
  const [x,y]=p,[a,b]=pts[1],dx=Math.min(92,a-x);
  return [x+dx,y+Math.round((b-y)*dx/(a-x))];
};
const quietLine=$('#roadTalk');
function roadArt(){
  const rift=$('#rift');
  rift.hidden=!state.region;
  if(!state.region)return;
  const [x,y]=doorways[state.story.id];
  route1.threshold={points:[route1.summit.points.at(-1),project([6150,499]),project([x,y])]};
  at(rift,nodePoint('threshold'));
}
function place(k){
  if(k==='concept')return ['接触概念','mark','走近光柱，选择初始舞装'];
  if(k==='fight')return ['迷失之人','duel'];
  if(k==='gate')return ['穿过裂隙','gate','前往第一幕 · '+locationName()];
  if(journey.unknown(state,k))return ['未知遭遇','unknown','到达后揭晓，错过本幕线索仍可在摊位补救'];
  if(k==='threshold')return state.region<3?['传送门','gate','选择下一幕与入队舞装']:['十六强','medal','进入总决赛候场区'];
  const z=journey.setting(state),l=z.labels;
  if(k==='shop')return [z.market,'tent','去'+z.market+'看看，也可不买东西'];
  if(k==='cave'){
    const info=journey.encounter(state,k);
    return [journey.aided(state)?info.title:l[3],info.mark,info.reward];
  }
  if(k==='last')return [journey.opponent(state),'duel'];
  if(journey.lane(k)){
    const e=journey.encounter(state,k);
    const mark=k==='supplies'?'chest':e.mark;
    return [e.title,mark,e.quiet?'走近听听沿途的消息':e.reward];
  }
  return {pass:[l[1],'duel'],summit:[l[5],journey.ownerOf(z.owner).mark,z.id==='pass'?'拜访旗手，决定是否邀请他随行':z.goal]}[k];
}
const routes=()=>state.region?route1:route0;
const nodePoint=k=>{
  const l=routes()[k];return l.points[l.stop??(l.points.length-1)];
};
const point=()=>state.node==='start'?ground.points[0]:nodePoint(state.node);
const anchor=k=>(state.region?{pass:skirmish,shop:longMap.counter,summit:project([6132,506])}:{concept:ground.light,gate:ground.exit})[k]||nodePoint(k);
const constrain=x=>Math.min(stage.width-1920,Math.max(0,x));
function position(v){
  camera=constrain(v);
  board.style.transform='translate3d('+(-camera/19.2)+'cqw,0,0)';
  // Walk and pointer events can advance the board between two atmosphere frames.
  if(running||drag?.moving)coast.paint(reduced?0:performance.now()*.001);
  $('#panLeft').disabled=camera<=1;$('#panRight').disabled=camera>=stage.width-1921;
  const player=point()[0]-camera;
  $('#center').hidden=player>100&&player<1810;
}
function snap(x){position(goal=constrain(x));if(reduced)draw(0)}
function pan(x){goal=constrain(x);if(reduced)snap(goal)}
function follow(x){
  if(!state.region)return constrain(x-525);
  const ease=(at,range)=>Math.max(0,1-Math.abs(x-at)/range);
  const base=x-525+220*ease(880*zoom,476)+255*ease(3280*zoom,590);
  // Frame the actual end of each pair, even when the high path recedes toward the centre.
  let adjustment=0;
  for(const [from,ends] of [['outpost',['outlook','roadside']],['pass',journey.later.map(k=>journey.second[k])]]){
    const start=nodePoint(from)[0],right=Math.max(...ends.map(k=>nodePoint(k)[0]));
    const offset=start-525+220*Math.max(0,1-Math.abs(start-880*zoom)/476)+255*Math.max(0,1-Math.abs(start-3280*zoom)/590);
    adjustment+=Math.max(0,Math.min(start-166,right-1740)-offset)*ease(start,585);
  }
  return constrain(base+adjustment);
}
const canLook=()=>!busy&&!pending&&cast.hidden&&details.hidden&&stall.hidden&&pit.hidden&&portal.hidden;
$('#panLeft').onclick=()=>pan(goal-1120);
$('#panRight').onclick=()=>pan(goal+1120);
$('#center').onclick=()=>pan(follow(point()[0]));
world.addEventListener('wheel',e=>{
  if(!canLook()||e.ctrlKey)return;
  e.preventDefault();
  const d=Math.abs(e.deltaX)>Math.abs(e.deltaY)?e.deltaX:e.deltaY;
  pan(goal+Math.sign(d)*Math.min(840,Math.abs(d)*(e.deltaMode?54:2.8)));
},{passive:false});
world.addEventListener('pointerdown',e=>{
  if(!canLook()||e.button!==0||!e.isPrimary)return;
  drag={id:e.pointerId,x:e.clientX,from:camera,moving:false};goal=camera;suppressClick=false;
});
world.addEventListener('pointermove',e=>{
  if(!drag||drag.id!==e.pointerId||!canLook())return;
  const delta=drag.x-e.clientX;
  if(!drag.moving&&Math.abs(delta)<5)return;
  if(!drag.moving){
    drag.moving=true;world.setPointerCapture(e.pointerId);world.classList.add('dragging');
    highlight(null);
  }
  snap(drag.from+1920*delta/world.getBoundingClientRect().width);
});
for(const name of ['pointerup','pointercancel','lostpointercapture'])world.addEventListener(name,e=>{
  if(!drag||drag.id!==e.pointerId)return;
  suppressClick=drag.moving;drag=null;world.classList.remove('dragging');
});
world.addEventListener('click',e=>{
  if(suppressClick&&e.detail){e.preventDefault();e.stopImmediatePropagation();suppressClick=false}
},true);
function hint(k){
  if(k){
    const pay=journey.battle(state,k);
    if(k==='last'&&pay===6)return journey.stock(state)[2].name+'　·　跳过战斗，旧币 +6';
    if(journey.second[k]){
      const later=journey.second[k],fight=journey.local.includes(k)?'pass':'last';
      const target=k==='arrows'||k==='trace'?'合流迎战':place(fight)[0];
      return place(k)[0]+'　→　'+place(later)[0]+'　→　'+target;
    }
    return pay?'战斗自动跳过　·　获得 '+pay+' 枚旧币':place(k)[2];
  }
  if(state.node==='start')return '点击光柱靠近　·　左右拖动查看前路';
  if(state.node==='outpost')return '选一条路，沿途经过两处遭遇后迎战';
  if(state.node==='pass')return journey.aided(state)?'可先逛摊位，或继续沿上路、下路前进':'可在摊位购入'+journey.stock(state)[1].name+'改道，或直接选路';
  if(state.node==='shop')return journey.aided(state)?'下路有转机　·　选定后不能折返':'选一条路继续前进　·　离开岔口后不能折返';
  if(state.node==='summit')return state.region<3?'踏入传送门，选择下一幕与队友':'踏入传送门，进入十六强候场区';
  const next=journey.next(state)[0];
  if(next&&journey.second[state.node])return '沿路前往'+place(next)[0];
  return next?journey.battle(state,next)?'前往'+place(next)[0]+'　·　战斗自动跳过':place(next)[2]:'';
}
function highlight(k){
  if(busy||drag?.moving)return;
  focusKey=k;sign.textContent=hint(k);
  for(const g of paths.children){
    const active=k===g.dataset.key||(k&&journey.second[k]===g.dataset.key)||(journey.lane(k)&&g.dataset.key==='both');
    g.classList.toggle('active',active);
    g.classList.toggle('faint',!!k&&!active&&g.dataset.key!=='both');
  }
  for(const b of stops.children)b.classList.toggle('lit',b.dataset.key===k||journey.second[k]===b.dataset.key);
}
function hook(el,k){
  el.onpointerenter=()=>highlight(k);
  el.onfocus=()=>{
    if(!drag&&canLook()&&Math.abs(anchor(k)[0]-camera-960)>800)pan(anchor(k)[0]-1080);
    highlight(k);
  };
  el.onpointerleave=el.onblur=()=>highlight(null);
  el.onclick=()=>approach(k);
}
function ribbon(k,points,mode=''){
  if(points.length<2)return;
  const ns='http://www.w3.org/2000/svg',g=document.createElementNS(ns,'g');
  g.dataset.key=k;if(mode)g.classList.add(mode);
  const live=journey.next(state).includes(k)&&!mode;
  for(const name of ['rope','thread','glint',...(live?['hit']:[])]){
    const p=document.createElementNS(ns,'path');
    p.setAttribute('d','M'+points.map(x=>x.join(' ')).join(' L'));
    p.setAttribute('class',name);g.append(p);
  }
  if(live)hook(g,k);
  paths.append(g);
}
function travelPoints(k){
  const target=routes()[k],prev=routes()[state.node];
  const points=target.points.slice(0,target.stop==null?undefined:target.stop+1);
  if(state.node==='pass'&&journey.later.includes(k))return route1.shop.points.concat(points.slice(1));
  return prev?.stop==null?points:prev.points.slice(prev.stop).concat(points.slice(1));
}
const missed=k=>journey.missed(state,k);
function renderRoad(){
  paths.replaceChildren();
  const available=journey.next(state);
  for(const [k,leg] of Object.entries(routes())){
    const done=state.history.includes(k),live=available.includes(k),points=leg.points;
    const group=journey.local.includes(k)?4:journey.later.includes(k)?3:0;
    if(group&&(k==='veteran'||k==='arrows'))ribbon('both',points.slice(0,group+1),live?'':done||missed(k)?'traveled':'muted');
    if(done||missed(k)){
      if(k===state.node&&leg.stop!=null)ribbon(k,points.slice(group,leg.stop+1),'traveled');
      else ribbon(k,points.slice(group),done?'traveled':'abandoned');
    }else if(live){
      if(leg.stop!=null){
        ribbon(k,points.slice(group,leg.stop+1));
        ribbon(k,points.slice(leg.stop),'muted');
      }else ribbon(k,travelPoints(k));
    }else ribbon(k,points.slice(group),available.some(q=>journey.second[q]===k)?'linked':'muted');
  }
}
function spawn(k,p,cls='right'){
  const a=document.createElement('div'),s=document.createElement('span');
  a.className='actor '+cls;s.className='sprite';a.append(s);actorAt(a,p);
  extras.append(a);pose(s,k);actors.push([s,k,actors.length*275]);
}
function assembleParty(){
  companions.length=0;
  const others=state.party.slice(1).map(journey.ownerOf);
  if(state.follower)others.push({id:'Companion',idleMs:1000});
  for(const role of others){
    const root=document.createElement('div'),el=document.createElement('span');
    root.className='actor party'+(role.id==='Companion'?' support':'');
    el.className='sprite';root.setAttribute('aria-label',role.name||state.follower);
    root.append(el);extras.append(root);pose(el,role.id);
    companions.push({el,root,role,offset:290*(companions.length+1)});
  }
}
function stakes(k){
  if(k==='veteran')return '打听近路';
  if(k==='supplies')return journey.unknown(state,k)?'抵达时揭晓':'搜寻物资';
  if(k==='arrows')return '途中求助';
  if(k==='trace')return journey.aided(state)?'线索有了用处':'探查小径';
  if(k==='cave')return journey.aided(state)?'可改写结局':'沿途见闻';
  return '';
}
// Short scenes are read in place. The next stop is already available.
function showRoadTalk(){
  const e=state.region&&journey.encounter(state,state.node);
  quietLine.hidden=!e?.quiet;
  if(quietLine.hidden)return;
  const [x,y]=point(),npc=state.node!=='trace';
  if(npc){
    const [a,b]=route1[state.node].points[route1[state.node].stop+1];
    const dx=Math.min(95,a-x);
    spawn('Plain',[x+dx,y+Math.round((b-y)*dx/(a-x))]);
  }
  at(quietLine,[x+(npc?154:90),y-96]);
  quietLine.innerHTML='<strong>'+e.title+'</strong><span>'+e.story+'</span>';
}
function renderMap(){
  focusKey=null;renderRoad();stops.replaceChildren();
  const available=journey.next(state);
  actors.length=0;extras.replaceChildren();
  const z=journey.setting(state);
  $('#old').hidden=!state.region||z.id!=='pass';
  $('#booth').hidden=!state.region;
  if(state.region&&z.id!=='pass')spawn('Plain',speakerFoot('veteran'));
  showRoadTalk();
  for(const k of Object.keys(routes())){
    if(state.history.includes(k)||missed(k)||(k==='threshold'&&state.node!=='summit'))continue;
    const [name,mark]=place(k),ready=available.includes(k),[x,y]=anchor(k);
    if(k==='fight')spawn('Plain',[x+24,y-3]);
    else if(journey.battle(state,k))spawn(z.id==='pass'?'Sentry':z.owner,[x+53,y-3]);
    else if(k==='arrows')spawn('Plain',speakerFoot(k));
    if(k==='summit')spawn(z.id==='pass'?'Companion':'Plain',[x,y],z.id==='pass'?'right bearer':'right');
    const b=document.createElement('button');b.dataset.key=k;b.disabled=!ready;
    const linked=available.some(entry=>journey.second[entry]===k);
    b.className='node '+(ready?'available':linked?'linked':'future');
    b.setAttribute('aria-label',name+(ready?'，'+hint(k):'，稍后可达'));
    b.innerHTML='<span class="zone"></span><span class="emblem">'+icon(mark)+'</span><span class="badge">'+name+'</span>';
    if(ready){
      const note=stakes(k);
      if(note)b.innerHTML+='<span class="stakes">'+note+'</span>';
      if(journey.unknown(state,k))b.classList.add('mystery');
      if((k==='cave'||k==='trace')&&journey.aided(state))b.classList.add('unlocked');
    }
    const offset=k==='shop'?145:k==='gate'?163:k==='threshold'?109:['veteran','outlook','arrows','escort'].includes(k)?78:97;
    at(b,[x,y+offset]);
    const zone=b.querySelector('.zone');
    zone.style.left='50%';zone.style.bottom='50%';
    if(ready)hook(b,k);
    stops.append(b);
  }
  const r=journey.role(state);
  assembleParty();march(point());pose(runner,r.id);pose(veteran,'Veteran');
  walker.setAttribute('aria-label','主角 · '+r.name);
  $('#pack').innerHTML=icon('coin')+'旧币 <b>'+state.coins+'</b>'+icon('bag')+'行囊 <b>'+state.bag.length+'</b>';
  $('#loadout').innerHTML=icon(r.mark)+r.name+(state.region?'　·　舞装 '+state.party.length+'/3':'');
  const goalText=$('#objective');
  goalText.hidden=!state.region;
  if(state.region)goalText.textContent=state.node==='summit'?'本幕落幕　·　前往传送门':z.goal;
  sign.textContent=hint();position(camera);
  if(reduced)draw(0);
}
function scenery(arrive=false){
  if(state.region)makeRoutes();
  stage=state.region?longMap:ground;
  const art=$('#landscape');
  art.style.height=state.region?zoom*100+'%':'100%';
  art.style.top=state.region?-trimY/10.8+'%':'0';
  const scene=state.region?state.story.image:'Verge';
  const setting=journey.setting(state);
  map.dataset.weather=stall.dataset.weather=state.region?state.story.id:'';
  if(state.region){
    stand=setting.id==='pass'?coastStand:localStand;
    $('#marketTitle').textContent=setting.market;$('#shopRegion').textContent=setting.name;
    $('#booth').src=src(setting.stall);$('#shopArt').src=src(setting.closeup);
    $('#booth').alt=setting.market;$('#shopArt').alt=setting.market+' · '+setting.goods.map(g=>g.name).join('、');
  }
  map.dataset.act=state.region;
  $('#landscape').src=stageArt(scene);backdrop(scene);coast.change(scene);
  $('#landscape').alt=state.region?setting.name+' · '+state.story.name:'遗忘之地的浮空长廊';
  $('#chapter').textContent=state.region?actName()+'　/　'+state.story.name:'英雄之旅　/　序幕';
  $('#region').textContent=state.region?setting.name:'遗忘之地';
  $('#banner').textContent=['序','一','二','三'][state.region];
  board.style.width=stage.width/19.2+'cqw';
  paths.setAttribute('viewBox','0 0 '+stage.width+' 1080');
  roadArt();snap(state.region&&!arrive?follow(point()[0]):0);renderMap();
  if(arrive)march(route1.outpost.points[0]);
}
function trace(track,f){
  const a=track.frames;
  if(f<=0)return track.points[0];
  if(f>=1)return track.points.at(-1);
  const end=a.findIndex(k=>k.offset>=f);
  const part=(f-a[end-1].offset)/(a[end].offset-a[end-1].offset);
  return track.points[end-1].map((v,i)=>v+(track.points[end][i]-v)*part);
}
async function walk(points){
  let sum=0;
  const frames=points.map(([x,y],i)=>{
    if(i)sum+=Math.hypot(x-points[i-1][0],y-points[i-1][1]);
    return {offset:sum};
  });
  for(const f of frames)f.offset/=sum;
  if(!reduced&&sum){
    const duration=Math.min(2300,Math.max(520,sum*1.25));
    const from=camera;
    const track=trail={points,frames,duration,start:performance.now()};
    running=true;walker.classList.add('running');
    await new Promise(resolve=>{
      function tick(t){
        const f=Math.min(1,(t-track.start)/duration),p=trace(track,f);
        const blend=1-(1-Math.min(1,Math.max(0,f)*2.4))**3;
        march(p);position(goal=from*(1-blend)+follow(p[0])*blend);
        if(f<1)requestAnimationFrame(tick);else resolve();
      }
      requestAnimationFrame(tick);
    });
    walker.classList.remove('running');running=false;trail=null;
  }
  march(points.at(-1));snap(follow(points.at(-1)[0]));
}
async function approach(k){
  if(!canLook()||map.classList.contains('clean')||!journey.next(state).includes(k))return;
  highlight(null);lock(true);$('#toast').hidden=true;stops.inert=true;
  const coins=journey.battle(state,k);
  sign.textContent=coins?'正在前往'+place(k)[0]:'';
  quietLine.hidden=true;
  const line=travelPoints(k);
  const clash=k==='pass'?line.indexOf(skirmish):-1;
  await walk(clash<0?line:line.slice(0,clash+1));
  if(k==='concept'){
    state=journey.visit(state,k);
    scatter(ground.light[0]-camera,ground.light[1],'#fff0b0',68,1.7);
    await wait(180);map.inert=true;cast.hidden=false;renderCast();
  }else if(k==='gate'){
    await walk([nodePoint('gate'),ground.exit]);
    scatter(ground.exit[0]-camera,ground.exit[1]-98,'#b1fcff',65,1.5);
    await fade(()=>{state=journey.visit(state,k);scenery(true)},true);
    await walk(route1.outpost.points);
    toast(journey.role(state).mark,journey.setting(state).name+'　·　'+state.story.name);
  }else if(coins){
    // Combat deliberately bypassed. Only this arrival can credit the reward.
    state=journey.visit(state,k);
    const hit=anchor(k);
    scatter(hit[0]-camera,hit[1]-55,'#ffd580',30);
    toast('coin',place(k)[0]+(k==='last'&&coins===6?'　·　'+journey.stock(state)[2].name:'')+'　·　已跳过战斗　　旧币 +'+coins);
    if(clash>=0){
      renderMap();march(hit);
      await walk(line.slice(clash));
    }
    renderMap();
    if(!reduced)$('#pack').animate([{scale:1},{scale:1.1,color:'#ffe380'},{scale:1}],{duration:580});
  }else if(k==='shop'){
    state=journey.visit(state,k);renderMap();market();
  }else if(k==='threshold'){
    state=journey.visit(state,k);renderMap();scatter(point()[0]-camera,point()[1]-66,'#a4faff',68,1.6);
    const [x,y]=point();
    world.style.transformOrigin=(x-camera)/19.2+'% '+(y-114)/10.8+'%';
    map.classList.add('crossing');
    await wait(255);
    await fade(()=>{
      map.classList.remove('crossing');
      if(state.region===3)summary('end');else openPortal();
    },true);
  }else if(journey.encounter(state,k)?.quiet){
    state=journey.visit(state,k);renderMap();
  }else if(journey.unknown(state,k)&&state.mystery==='arena'){
    state=journey.visit(state,k);renderMap();openPit();
  }else{
    const [x,y]=nodePoint(k);
    world.style.transformOrigin=(x-camera)/19.2+'% '+(y-78)/10.8+'%';
    pending=k;map.classList.add('near');dialog.hidden=false;
    const e=journey.encounter(state,k);
    dialog.classList.toggle('left',nodePoint(k)[0]-camera>1090);
    $('#eventMeta').textContent=locationName()+'　/　'+state.story.name+'　·　'+(k==='summit'?'谢幕':'遭遇');
    $('#alternative').hidden=!e.alt;$('#alternative').textContent=e.alt?.action||'';
    $('#eventName').textContent=e.title;
    $('#story').textContent=e.story;
    $('#reward').innerHTML=icon(e.mark)+e.reward;
    $('#accept').innerHTML=e.action+icon('arrow');
  }
  lock(false);stops.inert=!!pending;
}
function settle(alt=false){
  if(busy||!pending)return;
  const k=pending;
  if(k==='summit')doorTime=performance.now()*.001;
  state=journey.visit(state,k,alt);
  pending=null;dialog.hidden=true;map.classList.remove('near');
  scatter(point()[0]-camera,point()[1]-45,'#ffe093',36);
  renderMap();stops.inert=false;
}
function backToMap(){
  stall.hidden=true;map.inert=false;
  map.classList.remove('near','shopping');renderMap();
}
$('#alternative').onclick=()=>settle(true);
$('#accept').onclick=()=>settle();
function market(){
  selected=-1;
  map.classList.add('shopping','near');map.inert=true;
  const goods=$('#goods');goods.replaceChildren();
  for(const [i,w] of journey.stock(state).entries()){
    const b=document.createElement('button'),[x,y]=stand.goods[i],[width,height]=stand.shopSize;
    b.className='good';b.style.left=x/width*100+'%';
    b.style.top=(y/height*100-15.5)+'%';
    b.onclick=()=>{selected=i;showItem()};
    goods.append(b);
  }
  stall.hidden=false;showItem();
}
function showItem(bought=false){
  const own=w=>state.bag.includes(w.id);
  const w=journey.stock(state)[selected];
  for(const [i,item] of journey.stock(state).entries()){
    const b=$('#goods').children[i],p=journey.price(state,item);
    b.classList.toggle('picked',selected===i);b.classList.toggle('sold',own(item));
    b.setAttribute('aria-pressed',String(selected===i));
    b.setAttribute('aria-label',item.name+(own(item)?'，已携带':'，'+p+' 枚旧币'));
    b.innerHTML='<i></i><span>'+item.name+'</span><b>'+(own(item)?icon('check')+'已携带':icon('coin')+p)+'</b>';
  }
  $('#wallet').innerHTML=icon('coin')+'旧币 <strong>'+state.coins+'</strong><small>'+(
    state.bag.includes(journey.ticket(state))?'货签抵 2 枚':'行囊内有 '+state.bag.length+' 件物品')+'</small>';
  const btn=$('#buy'),cost=w?journey.price(state,w):0;
  btn.disabled=!w||own(w)||cost>state.coins;
  btn.innerHTML=!w?'点选摊上的物品':own(w)?icon('check')+'已在行囊中':cost>state.coins?'还差 '+(cost-state.coins)+' 枚旧币':'买下　'+icon('coin')+cost;
  const welcome=state.story.id==='storm'?'昨夜的风把船掀了。海蚀洞那头还有人在敲船板，你听见了吗？':journey.setting(state).intro;
  $('#speech').textContent='“'+(bought?'拿稳了。下回路过，记得给我讲讲后来发生的事。':w?w.line:welcome)+'”';
  const usage=selected===1&&state.history.includes('veteran')?'已有信物，另一条路已开启':w?.use;
  $('#description').innerHTML=w?'<b>'+w.name+(own(w)?'　·　已携带':'')+'</b><span>'+usage+'</span>':'<b>看看货物</b><span>点选'+journey.stock(state).map(g=>g.name).join('、')+'</span>';
}
$('#buy').onclick=()=>{
  if(busy||stall.hidden||selected<0)return;
  const updated=journey.buy(state,journey.stock(state)[selected].id);
  if(updated===state)return;
  state=updated;showItem(true);
  const [x,y]=stand.goods[selected];
  scatter(697+x*.831,104+y*.831,'#ffde90',38,.85);
  if(!reduced)$('#wallet').animate([{color:'#fff'},{color:'#ffdda0'}],{duration:560});
};
$('#leave').onclick=()=>{if(!busy&&!stall.hidden)backToMap()};

function openPit(){
  pit.hidden=false;map.inert=true;$('#toast').hidden=true;
  pose($('#performer .sprite'),state.costume);
  renderBout();
}
function renderBout(){
  const {round,bank}=state.duel,enemy=journey.rounds[round];
  const button=$('#duelNow'),take=$('#cashOut');
  $('#challenger').hidden=!enemy;
  if(enemy)pose($('#challenger .sprite'),enemy.id);
  $('#versus').textContent=enemy?'第 '+(round+1)+' 轮　'+journey.role(state).name+' 对 '+enemy.name:'三连胜';
  $('#pot').innerHTML=icon('coin')+'累计赏金　'+bank+' 枚旧币';
  $('#prizes').innerHTML=journey.rounds.map((o,i)=>'<div class="'+(i<round?'earned':i===round?'current':'')+'">'+
    icon(i<round?'check':'duel')+'<span>+'+o.coins+'</span></div>').join('');
  button.innerHTML=(enemy?'跳过单挑　+'+enemy.coins:'领取 '+bank+' 枚旧币')+icon('arrow');
  button.onclick=async()=>{
    if(busy||!state.duel||state.duel.round!==round)return;
    if(!enemy){leavePit();return}
    lock(true);
    state=journey.challenge(state,round);
    scatter(964,937,'#ffdf94',26,.68);
    await wait(220);
    renderBout();lock(false);
  };
  take.hidden=!enemy;
  take.textContent=round?'领取 '+bank+' 枚离场':'放弃挑战';
}
function leavePit(){
  if(busy||pit.hidden||!state.duel)return;
  const {bank}=state.duel;
  state=journey.collect(state);pit.hidden=true;map.inert=false;renderMap();
  if(bank)toast('coin',state.won+' 连胜　·　旧币 +'+bank);
}
$('#cashOut').onclick=leavePit;
// Three destinations share a single floor. Confirmation commits the next act.
const prospects=$('#prospects');
const portalIndex=()=>previews.findIndex(p=>p.stage.id===selectedStage);
const skyline={ridge:43,storm:67,court:36,mist:72,sea:77,rail:69};
function openPortal(){
  const options=journey.offers(state);
  if(options.length!==3)throw Error('传送门目的地不足');
  map.inert=true;portal.hidden=false;$('#toast').hidden=true;
  selectedStage=null;previews.length=0;windows.replaceChildren();prospects.replaceChildren();
  $('#exitAct').textContent=actName()+'　·　'+locationName()+' 落幕';
  $('#nextHeading').textContent='选择第'+(state.region===1?'二':'三')+'幕';
  for(const [i,z] of options.entries()){
    const role=journey.ownerOf(z.owner),b=document.createElement('button');
    const story=state.pool.find(plan=>plan.stage.id===z.id).story;
    const horizon=document.createElement('span');
    horizon.className='horizon';
    horizon.style.backgroundImage='url("'+(arcade?stageArt(story.image):src(story.image))+'")';
    const view=arcade?{ridge:14,storm:14,court:12,mist:95,sea:88,rail:32}:skyline;
    horizon.style.backgroundPosition=view[story.id]+'% center';
    prospects.append(horizon);
    b.className='window';b.style.left=feet[i]/19.2+'%';
    b.style.setProperty('--tone',role.color);
    b.style.setProperty('--delay',i*.08+'s');
    b.setAttribute('aria-label',z.name+'，'+role.name+'加入队伍，'+z.goal);
    b.setAttribute('aria-pressed','false');
    b.innerHTML='<span class="actor'+(i===2?' right':'')+'"><span class="sprite"></span></span>'+
      '<span class="stageName">'+z.name+'</span><span class="joiner">'+icon(role.mark)+role.name+'</span>';
    const el=b.querySelector('.sprite');
    pose(el,role.id);previews.push({role,el,stage:z,horizon,button:b,story});
    b.onpointerenter=b.onfocus=()=>reveal(i);
    b.onpointerleave=b.onblur=()=>{if(inspected===i)reveal(portalIndex())};
    b.onclick=()=>selectStage(i);windows.append(b);
  }
  $('#transfer').disabled=true;$('#transfer').textContent='选择一个舞台';
  reveal(-1);
}
function reveal(i){
  inspected=i;
  const current=previews[i];
  prospects.classList.toggle('showing',!!current);
  for(const [j,p] of previews.entries()){
    p.horizon.classList.toggle('scene',j===i);
    p.button.classList.toggle('dim',!!current&&j!==i);
    p.button.classList.toggle('lit',j===i);
  }
  $('#handoff').textContent=current?
    current.stage.goal+'　·　'+current.role.name+'将于开场时加入队伍':'选定下一幕，台上的舞装将与你同行';
  if(selectedStage){
    const comparing=i!==portalIndex();
    $('#transfer').disabled=comparing;
    $('#transfer').innerHTML=comparing?'点击舞装更换舞台':'前往'+previews[portalIndex()].stage.name+icon('arrow');
  }
  if(reduced)draw(0);
}
function selectStage(i){
  if(busy||portal.hidden||!previews[i])return;
  const {stage:z,role}=previews[i];
  selectedStage=z.id;
  for(const [j,p] of previews.entries()){
    p.button.classList.toggle('chosen',j===i);p.button.setAttribute('aria-pressed',String(j===i));
  }
  reveal(i);
  $('#transfer').disabled=false;
  $('#transfer').innerHTML='前往'+z.name+icon('arrow');
  scatter(feet[i],688,role.color,31,.8);
}
async function nextAct(){
  if(busy||portal.hidden||!selectedStage||inspected!==portalIndex())return;
  const chosen=selectedStage;
  lock(true);
  await fade(()=>{
    state=journey.enter(state,chosen);portal.hidden=true;map.inert=false;
    previews.length=0;windows.replaceChildren();prospects.replaceChildren();selectedStage=null;scenery(true);
  },true);
  await walk(route1.outpost.points);
  const role=journey.ownerOf(journey.setting(state).owner);
  scatter(point()[0]-camera,point()[1]-65,role.color,52);
  toast(role.mark,actName()+'　·　'+locationName()+'　　'+role.name+'加入队伍');
  lock(false);
}
$('#transfer').onclick=nextAct;
function summary(type){
  const end=type==='end',restart=type==='reset',r=journey.role(state);
  dialogType=type;details.hidden=false;details.classList.toggle('end',end);
  map.inert=true;$('#toast').hidden=true;
  $('#detailNote').textContent=$('#region').textContent+'　/　'+(end?actName()+'落幕':restart?'重新出发':'队伍与行囊');
  $('#detailName').textContent=end?'十六强候场':restart?'重新出发？':'英雄之旅';
  $('#detailCopy').textContent=end?'三幕演出结束，三名舞装已到齐。总决赛尚未开放。':
    restart?'这次的路线、舞装和行囊将重置。':state.costume?'主角 · '+r.name:'靠近光柱，让被遗忘的形象与你结合。';
  const row=(key,title,detail)=>'<div class="detailRow">'+icon(key)+'<span>'+title+'</span><small>'+detail+'</small></div>';
  let html='';
  if(state.party.length)html+=row(r.mark,'舞装　'+state.party.length+' / 3',state.party.map(id=>journey.ownerOf(id).name).join(' · '));
  if(state.follower)html+=row('helm',state.follower,'普通随从');
  html+=row('coin','旧币　'+state.coins+' 枚','跳过战斗　'+state.fights+' 场');
  if(end){
    for(const log of state.journal)html+=row('book',log.stage,(log.ending?'改写结局 · '+log.opponent:'迎战'+log.opponent)+(log.won?' · 角斗 '+log.won+' 胜':''));
  }else for(const id of state.bag){
    const g=journey.item(state,id);
    html+=row(g.mark,g.name,g.source||g.use);
  }
  $('#contents').innerHTML=html;$('#contents').scrollTop=0;
  $('#resume').innerHTML=(end?'再走一次':restart?'重新出发':'返回地图')+icon(end||restart?'retry':'back');
  $('#secondary').hidden=!restart;
  $('#secondary').textContent='取消';
}
function closeSummary(){
  if(details.hidden||busy||dialogType==='end')return;
  details.hidden=true;dialogType=null;map.inert=false;
}
async function startOver(){
  if(busy)return;
  lock(true);
  await fade(()=>{
    choice=hover=selected=-1;state=journey.start();dialogType=pending=focusKey=null;
    stall.hidden=details.hidden=cast.hidden=dialog.hidden=true;
    map.inert=stops.inert=false;map.className='';
    $('#clear').setAttribute('aria-pressed','false');
    $('#reset').hidden=$('#clear').hidden=false;scenery();
  });lock(false);
}
$('#resume').onclick=()=>dialogType==='pack'?closeSummary():startOver();
$('#secondary').onclick=closeSummary;
$('#pack').onclick=()=>{if(canLook())summary('pack')};
$('#loadout').onclick=()=>{if(canLook())summary('pack')};
$('#reset').onclick=()=>{if(canLook())summary('reset')};
$('#clear').onclick=()=>{
  if(!canLook())return;
  const clean=map.classList.toggle('clean');$('#clear').setAttribute('aria-pressed',String(clean));
  highlight(null);stops.inert=clean;
};
$('#fullbtn').onclick=async()=>{
  try{if(document.fullscreenElement)await document.exitFullscreen();else await document.documentElement.requestFullscreen()}
  catch{toast('full','当前窗口不支持全屏')}
};
document.addEventListener('keydown',e=>{
  if(busy||e.repeat||e.altKey||e.ctrlKey||e.metaKey)return;
  if(!pit.hidden)return;
  if(!portal.hidden){
    if(['1','2','3'].includes(e.key))selectStage(Number(e.key)-1);
    if(['ArrowLeft','ArrowRight'].includes(e.key)){
      const i=journey.offers(state).findIndex(z=>z.id===selectedStage);
      const j=(i<0?(e.key==='ArrowLeft'?2:0):(i+(e.key==='ArrowLeft'?2:1))%3);
      e.preventDefault();selectStage(j);windows.children[j].focus();
    }
    if(e.key==='Enter'&&selectedStage&&(document.activeElement===document.body||document.activeElement===windows.children[portalIndex()])){e.preventDefault();nextAct()}
    return;
  }
  if(!cast.hidden){
    if(['1','2','3'].includes(e.key))pick(Number(e.key)-1);
    if(e.key==='ArrowRight'||e.key==='ArrowLeft'){
      e.preventDefault();const i=choice<0?(e.key==='ArrowRight'?0:2):(choice+(e.key==='ArrowRight'?1:2))%3;
      pick(i);$('#troupe').children[i].focus();
    }
    if(e.key==='Enter'&&choice>=0&&(document.activeElement===document.body||document.activeElement=== $('#troupe').children[choice])){
      e.preventDefault();depart();
    }
    return;
  }
  if(canLook()&&['ArrowLeft','ArrowRight','Home'].includes(e.key)){
    e.preventDefault();pan(e.key==='Home'?follow(point()[0]):goal+(e.key==='ArrowRight'?870:-870));
    return;
  }
  if(e.key!=='Escape')return;
  if(!details.hidden)closeSummary();
  else if(!stall.hidden)backToMap();
  else if(map.classList.contains('clean'))$('#clear').click();
});
// Optional review entry points exercise the same transitions as normal play.
function startPreview(){
  state=journey.dress(journey.visit(state,'concept'),'Spartan');
  for(const k of ['fight','gate'])state=journey.visit(state,k);
  if(preview==='arena'){
    state=journey.visit({...state,mystery:'arena'},'supplies');
  }else if(preview!=='fork'){
    for(const k of ['veteran','outlook','pass'])state=journey.visit(state,k);
    if(preview==='portal'||preview==='exit'){
      for(const k of ['arrows','escort','last','summit'])state=journey.visit(state,k);
      if(preview==='portal')state=journey.visit(state,'threshold');
    }
  }
  scenery();snap(follow(point()[0]));
  if(preview==='arena')openPit();else if(preview==='portal')openPortal();
}
function init(){
  for(const k of ['Plain','Run','Companion','Sentry','Veteran','Spartan','Martial','Ninja','GuardRun','MartialRun','NinjaRun','Navigator','Conductor','NavigatorRun','ConductorRun']){
    if(k.endsWith('Run')){const pre=document.createElement('img');pre.src=src(k);pre.decode().catch(()=>{})}
    shell.style.setProperty('--'+k,'url("'+src(k)+'")');
  }
  if(arcade)portal.style.setProperty('--arcade','url("'+lensArt[riftHall?'Threshold':'Arcade']+'")');
  else portal.style.backgroundImage='url("'+src('Overture')+'")';
  pit.style.backgroundImage='url("'+src('Pit')+'")';
  portal.classList.toggle('arcade',arcade);
  portal.classList.toggle('rift-hall',riftHall);
  $('#reset').hidden=$('#clear').hidden=false;
  buildCast();if(preview)startPreview();else scenery();draw(0);
}
init();
