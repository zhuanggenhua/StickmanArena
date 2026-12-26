export function mapSamples({keys,samples},count){
  let key=0,index=0
  return Array.from({length:count},(_,i)=>{
    while(key+1<keys.length&&keys[key+1][0]<=i)key++
    const [start,a]=keys[key], [end,b]=keys[key+1]??[start+1,a]
    const time=a+(b-a)*Math.max(0,i-start)/(end-start)
    const prev=index
    while(index+1<samples.length&&time>(samples[index].t+samples[index+1].t)/2)index++
    const hold=i<keys[0][0]?'起势前 · 定格':i>keys.at(-1)[0]?'末帧定格':
      i>0&&prev===index&&i!==keys[0][0]?'定格':''
    return {...samples[index],hold}
  })
}

// The animation supplies the light and smoke designs. Its release stays
// on the caster, while the arcade shot cuts to the opponent at F89.
export function animationReference(times){
  const samples=Object.entries(times).map(([t,file])=>({t:Number(t),file:'source/'+file})).sort((a,b)=>a.t-b.t)
  const keys=[
    [0,21],[14,23],[22,24.5],[28,31],[32,36],[40,38.5],[42,41.25],[43,64],
    [50,75],[54,76.8],[56,78.25],[60,80],[65,83],[71,85],[75,87.25],
    [78,88.5],[80,88.75],[84,89.5],[88,90],[92,90.5],[104,91],
    [108,91],[109,91.5],[110,92],[114,93],[118,94],[121,95],[124,96],
    [127,97],[130,98],[139,99],[145,100],[165,101.5]
  ]
  if(keys.some(([,t])=>!samples.some(sample=>sample.t===t)))throw Error('动画关键选帧缺失')
  return {id:'anime',name:'动画 · 光效',url:'https://www.bilibili.com/video/BV1RA411x7AE/',
    note:'动画选帧在 00:41.25 后跳至 01:04。01:31 的海面只辅助判断传播方向。',
    scope(t){
      if(t<=36)return '夜景底色保留在原片。核对金粒运动，场地受光与竞技场底片比较。'
      if(t<=41.25)return '剑身近景，核对刃侧流光。下一选帧跳至 01:04。'
      if(t<76.25)return '夜间远景切至人物特写，只核对局部亮芯与遮挡。'
      if(t<81)return '核对脚下受光与外扩。石板地面只保留相应的受力反馈。'
      if(t<83)return '旁观者反应镜头，没有施放者姿势证据。'
      if(t<=85)return '握柄特写，核对手部受光。后摆方向可切换街机 07.48 秒附近对照。'
      if(t<=88.5)return '面部特写，只核对蓄势到闪光的时序。'
      return this.note
    },keys,samples}
}
