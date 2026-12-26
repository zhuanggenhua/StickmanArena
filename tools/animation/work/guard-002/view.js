import {json,player} from '../duel-study/review.js'
const outfit=new URLSearchParams(location.search).get('outfit')
const sp=outfit==='spartan'
const base='../../outputs/guard-godot/'
const L='#45efdc',R='#ffb569',C='#fff5dd'
function line(points,color,w,dash=false){
  return '<polyline points="'+points.map(p=>p.join(',')).join(' ')+'" fill="none" stroke="'+color+'" stroke-linecap="round" stroke-linejoin="round" stroke-width="'+w+'" '+(dash?'stroke-dasharray="'+w*1.6+' '+w*1.5+'"':'')+'/>'+
    points.map(([x,y])=>'<circle cx="'+x+'" cy="'+y+'" r="'+w*.8+'" fill="'+color+'"/>').join('')
}
function ring([x,y],rx,ry=rx){
  return '<ellipse cx="'+x+'" cy="'+y+'" rx="'+rx+'" ry="'+ry+'" fill="#94a7a31a" stroke="#ffe081" stroke-width="3"/>'
}
function svg(box,content){return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="'+box+'">'+content+'</svg>'}
function rig(p){
  return svg(sp?'-175 -252 405 269':'-162 -256 350 274',
    line(p.legL,L,5)+line(p.legR,R,5)+line(p.trunk,C,5)+line([p.right[0],p.left[0]],C,4)+
    ring(p.trunk[0],sp?28:32)+line(p.left,L,5)+line(p.right,R,5)+
    (sp?line(p.spear,'#e8d3a4',4)+ring(p.shield,39,48):''))
}
// Measurements in the original viewport, never taken from the target rig.
function ninja(ms,hit){
  const hold=hit?ms>=328&&ms<1810:ms>=300&&ms<1375
  const occluded=hit&&ms>=1024&&ms<=1208
  const x=hit?482:4,y=681
  let g=''
  if(!occluded){
    const front=hold?[[150,112],[179,118],[155,109]]:[[154,108],[168,137],[185,159]]
    const back=hold?[[115,112],[98,133],[131,130]]:[[114,108],[87,138],[78,168]]
    g=line([[134,hold?98:80],[131,112],[127,168]],C,4)+
      line([[127,168],[167,201],[182,236]],L,4)+line([[127,168],[93,202],[74,235]],R,4)+
      line(back,R,5,true)+(hit&&ms<1208?'':line(front,L,5,true))
  }
  return {crop:[x-40,y-12,350,261],svg:svg('0 0 1400 1050','<g transform="translate('+x+' '+y+')">'+g+'</g>'),
    segment:occluded?'闪光遮挡 · 留空':hold?'双拳护面':'待机过渡'}
}
function shield(ms){
  // 56.546 s starts already braced. Camera follows the defender after impact.
  // Shield centre measurements relative to (384,240). The source pans
  // during the initial hold, even though the feet are planted.
  const centers=[[0,31,45],[46,33,44],[92,41,43],[138,46,42],[183,49,42],[215,53,41],
    [261,57,40],[292,60,39],[338,64,38],[372,68,38],[403,71,37],[434,74,37],
    [483,76,36],[512,79,36],[557,82,35],[589,86,35],[636,90,34],[668,93,34],
    [700,96,33],[745,98,32],[776,99,32],[1007,117,31],[1039,121,31],
    [1085,120,30],[1130,122,30],[1175,122,30],[1205,123,30],[1237,123,30],
    [1269,124,30],[1302,124,30],[1348,124,30],[1393,124,30],[1424,124,30],[1455,124,30]]
  const hidden=ms>=826&&ms<1007||ms>1455
  const [,x,y]=centers.find(row=>row[0]===ms)||centers.at(-1)
  const g=hidden?'':line([[318,84],[326,103],[330,151]],C,3)+
    line([[330,151],[301,174],[288,201]],L,3,true)+line([[330,151],[352,174],[371,204]],R,3)+
    line([[337,100],[357,113],[360,138]],R,3,true)+line([[309,101],[316,128],[294,118]],L,3,true)+
    line([[255,169],[360,138],[398,125]],'#ffe081',3)+ring([294,118],15,30)
  return {crop:[384+x-90,240+y-49,187,123],svg:svg('0 0 960 540','<g transform="translate('+(384+x)+' '+(240+y)+') scale(.5) translate(-294 -118)">'+g+'</g>'),
    segment:hidden?'接触遮挡 · 留空':'左盾 · 右矛'}
}
function map(i,knots){
  const j=knots.findIndex(([f])=>f>=i)
  if(j<=0)return knots[j===0?0:knots.length-1][1]
  const [a,x]=knots[j-1],[b,y]=knots[j]
  return x+(i-a)*(y-x)/(b-a)
}
player(async scene=>{
  const root=base+outfit+'/'+scene+'/',m=await json(root+'manifest.json')
  const raw=m.raw.map(r=>({...r,source:base+r.file})),hit=m.contact!==null,end=m.poses.length-1
  const knots=sp?(hit?[[0,0],[12,0],[m.contact,826],[m.contact+4,1007],[m.contact+12,1205],[end,1430]]:
    [[0,0],[12,0],[end-12,776],[end,776]]):hit?
    [[0,1],[12,328],[m.contact,1024],[m.contact+4,1112],[m.contact+12,1333],[end-12,1774],[end,2266]]:
    [[0,0],[12,345],[end-12,1341],[end,1595]]
  const rows=m.poses.map((tick,i)=>{
    const t=map(i,knots),r=raw.reduce((a,b)=>Math.abs(a.timeMs-t)<=Math.abs(b.timeMs-t)?a:b)
    const action=tick<12?'起手':tick>48?'收势':tick>=30&&tick<42?'受力':sp?'架盾':'护面'
    return {...(sp?shield(r.timeMs):ninja(r.timeMs,hit)),rig:rig(m.rig[tick]),pose:'F'+tick,
      source:r.source,background:r.source,time:sp?((56546+r.timeMs)/1000).toFixed(3)+' s':r.timeMs+' ms',
      status:action,note:sp?'原片右侧，游戏左侧。原片切入时已举盾，起手与收势由装备待机衔接。同步只对齐挡刀，原片连播可看后续飞弹。':'原片左侧。双拳护面，静守无光。刀弧属于进攻方。接触段按亮面出现和破环消退对齐。'}
  })
  return {root,manifest:m,raw,rows,events:[['起手',0],[sp?'架盾':'护面',12],...(hit?[['挡中',m.contact],['回弹',m.contact+4],['稳住',m.contact+12]]:[]),['收势',end-6]]}
})

