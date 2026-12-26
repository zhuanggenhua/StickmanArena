import {file,json,player} from '../duel-study/review.js'
const base='../../outputs/guard-godot/'
const study=json('pose-study.json')
function interpolate(i,points){
  const j=points.findIndex(([tick])=>tick>=i)
  if(j<1)return points[0][1]
  const [a,x]=points[j-1], [b,y]=points[j]
  return x+(i-a)*(y-x)/(b-a)
}
player(async scene=>{
  const root=base+scene+'/'
  const [data,m]=await Promise.all([study,json(root+'manifest.json')])
  const hit=m.contact!==null, key=hit?'j8Mqkb':'eaT8RJ', n=m.poses.length
  const raw=Object.entries(data.sourceTraces[key]).map(([name,r])=>({
    ...r,source:base+key+'/'+file(parseInt(name,10))
  })).sort((a,b)=>a.timeMs-b.timeMs)
  const events=hit?[[0,0],[12,357],[Math.round(m.contact*m.fps),890],[31,1015],[39,1265],[48,1515],[49,1544],[n-1,2107]]:
    [[0,1],[12,375],[n-13,1191],[n-12,1241],[n-1,1866]]
  const rows=m.poses.map((tick,i)=>{
    const t=interpolate(i,events)
    const r=raw.reduce((a,b)=>Math.abs(a.timeMs-t)<=Math.abs(b.timeMs-t)?a:b)
    const pose=data.frames[tick]
    return {rig:pose.rigSvg,pose:'F'+tick,source:r.source,background:r.source,svg:r.traceSvg,crop:r.actorBox,
      time:r.timeMs+' ms',status:pose.phase,segment:r.phase,note:[r.note,pose.note].filter((v,j,a)=>v&&a.indexOf(v)===j).join(' ')}
  })
  const cues=hit?[['护额',12],['挡中',Math.round(m.contact*m.fps)],['回弹',31],['稳住',41],['收势',55]]:
    [['护额',12],['保持',36],['收势',65]]
  return {root,manifest:m,rows,raw,events:cues}
})
