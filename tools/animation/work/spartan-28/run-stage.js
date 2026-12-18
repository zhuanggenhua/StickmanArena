// All views sample the same 60 Hz action index, including held reference poses.
let shots, busy = false, revision = 0
const details = loadDetails()
const stage = $('stage').getContext('2d')
const sets = new Map()
function run(on){
 playing=on;last=performance.now();remain=0
 $('play').textContent=on?'暂停':'播放'
}
function show(i){
 if(!shots || busy)return
 n=(i+shots.length)%shots.length
 bar.value=n
 $('position').value=(n+1)+' / '+shots.length+' · '+(n/60).toFixed(3)+' s'
 bar.setAttribute('aria-valuetext',$('position').value)
 stage.drawImage(shots[n],0,0)
 $('stage-link').href=shots[n].src
 drawDetails(n)
}
function seek(i){run(false);show(i)}
$('previous').onclick=()=>seek(n-1)
$('next').onclick=()=>seek(n+1)
bar.oninput=()=>seek(+bar.value)
$('play').onclick=()=>{if(!playing&&n===shots.length-1)show(0);run(!playing)}
$('bones').onchange=$('overlay').onchange=()=>show(n)
function tick(t){
 if(playing&&!busy){
  remain+=Math.max(0,t-last)*.060*Number($('rate').value)
  const delta=Math.floor(remain);remain-=delta
  if(delta){
   if(n+delta>=shots.length&&!$('loop').checked)seek(shots.length-1)
   else show(n+delta)
  }
 }
 last=t;requestAnimationFrame(tick)
}
async function selectStage(){
 const rev=++revision, count=+$('duration').value
 const suffix=$('effects').checked?($('layers')?.value||''):'-clean', key=count+suffix
 busy=true
 const controls=[bar,$('previous'),$('next'),$('play')]
 controls.forEach(c=>c.disabled=true)
 $('stamp').textContent='载入实景…'
 try{
  if(!sets.has(key))sets.set(key,Promise.all(Array.from({length:count},async (_,i)=>{
   const image=new Image()
   image.src='stage/'+count+'-'+String(i).padStart(2,'0')+suffix+'.webp'+location.search
   await image.decode()
   return image
  })))
  const [images]=await Promise.all([sets.get(key),details])
  if(rev!==revision)return
  const first=!shots
  shots=images;bar.max=count-1;busy=false
  controls.forEach(c=>c.disabled=false)
  show(Math.min(n,count-1))
  run(first||playing)
 }catch(e){
  sets.delete(key)
  if(rev===revision){run(false);$('stamp').textContent='实景或对照帧加载失败'}
  console.error(e)
 }
}
$('duration').onchange=$('effects').onchange=selectStage
if($('layers'))$('layers').onchange=()=>{$('effects').checked=true;selectStage()}
if(parent!==window && document.referrer && new URL(document.referrer).origin===location.origin){
 const resize=()=>document.documentElement.style.setProperty('--screen',parent.innerHeight+'px')
 resize();parent.addEventListener('resize',resize)
 window.addEventListener('pagehide',()=>parent.removeEventListener('resize',resize))
}
selectStage()
requestAnimationFrame(tick)
