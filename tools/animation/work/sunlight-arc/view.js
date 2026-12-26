import {file,json,player} from '../duel-study/review.js'
const base='../../outputs/sunlight-arc/'
const side='../../vfx-web/outputs/remaining/sun-reference/'
const timecode=t=>String(Math.floor(t/60)).padStart(2,'0')+':'+(t%60).toFixed(2).padStart(5,'0')
player(async ()=>{
  const root=base+'presentation/'
  const [study,m,times,old]=await Promise.all([json('pose-study.json'),json(root+'manifest.json'),
    json(base+'times.json'),json(base+'battle/manifest.json')])
  if(m.fps!==old.fps||Math.abs(m.contact-old.contact)>1e-6||m.poses.length!==601||
    m.poses.some((p,i)=>p!==old.poses[p]||(i>0&&p<m.poses[i-1])))throw Error('前后实机时序不一致')
  const beats=study.events.map(e=>[e.label,e.tick])
  if(beats.find(([label])=>label==='命中')[1]!==Math.ceil(m.contact*m.fps))throw Error('命中时刻已变更')
  const rows=m.poses.map((tick,i)=>{
    const p=study.frames[tick]
    const source=base+'source/'+times[p.sourceTime]
    const film=p.traceSource==='bilibili'
    const background=(film?base+'source/':side)+p.traceFile
    const beat=study.events.findLast(e=>e.tick<=tick)
    const status=tick>=165||!beat||tick-beat.tick>5?p.phase:beat.label
    const hint=tick>=165?'原片末帧定格，收剑按游戏动作。':status===beat?.label?beat.note:''
    return {source,background,svg:p.traceSvg,rig:p.rigSvg,pose:'F'+tick,status,
      old:base+'battle/'+file(tick),oldTime:(tick/old.fps).toFixed(3)+' s',
      segment:film?'B 站 · '+timecode(p.sourceTime):'侧视 · F'+parseInt(p.traceFile.slice(4),10),
      time:timecode(p.sourceTime),note:hint+' '+p.traceNote+' '+p.note}
  })
  return {root,manifest:m,rows,events:beats.map(([label,tick])=>[label,m.poses.indexOf(tick)])}
})
