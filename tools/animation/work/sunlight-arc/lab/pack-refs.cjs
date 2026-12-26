// Rebuild the local, silent review frames from our isolated player captures.
const fs=require('node:fs'),path=require('node:path'), assert=require('node:assert/strict')
const captures=process.argv[2]
const out=path.resolve(__dirname,'../../../outputs/sunlight-arc/studies')
const entries=[
  ['glowRail','星穹铁道','BV1v5udzXEEt',80,'剑上十字闪光、地面被照亮后升起的光柱。原片以特写和远景交替，末段切回人物。',[[0,.1],[32,1],[56,3],[65,3.8],[73,4.2],[78,5.8],[80,6.2],[85,6.6],[89,7],[92,7.4],[96,7.8],[107,8.2],[119,8.6],[135,9],[158,10]]],
  ['glowLink','EXTELLA LINK','BV12W411J7QY',12,'向上拢的金色流线、脚下亮区与放出时的地面碎片。镜头里的方块留在原片。',[[0,28.6],[29,29],[41,29.8],[55,30.6],[66,32],[76,34],[80,34.5],[87,36],[92,37.5],[110,38],[144,41.1]]],
  ['glowArcade','FGO 街机','BV1iv411Y7yM',1,'按挥剑、波前逼近、切到受击方、贯穿、纵向爆发对齐。游戏向右。',[[0,.74],[36,2.58],[52,4.42],[64,5.64],[72,7.48],[76,9],[77,9.1],[78,9.2],[79,9.27],[80,9.35],[81,9.4],[82,9.46],[83,9.52],[84,9.58],[85,9.64],[86,9.7],[87,9.76],[88,9.84],[89,9.94],[90,10.55],[91,10.62],[92,10.78],[93,10.86],[94,10.94],[95,11.02],[96,11.05],[99,11.16],[109,11.78],[110,12.39],[121,13],[132,13.62]]],
  ['glowMoon','月姬格斗','BV1nQ4y167ht',1,'终结技后半段。白热的主束只有一条，外层金流翻卷。演示为斜上射，本作贴地向前。',[[42,187.4],[70,189.5],[78,189.9],[80,190.2],[86,191],[92,191.4],[107,191.8],[116,192.4],[127,192.8],[139,193.2],[165,194]]],
  ['glowFgo','FGO 手游','BV1HQVFzREbz',2,'按举剑、近景蓄光、后摆、放出、切向对手、闪白与光球爆发对齐。末帧后的回场为本作收势。',[[14,.7],[31,1.2],[36,2],[38,2.7],[41,3.5],[42,4],[50,4.7],[56,5.5],[62,6],[63,6.6],[74,7.4],[76,8],[78,8.5],[79,9],[80,9.4],[82,9.8],[83,10],[85,10.5],[88,11],[89,11.5],[92,12],[108,13],[121,14],[135,15]]]
]
const refs=entries.map(([id,name,bv,p,note,keys])=>{
  const src=path.resolve(captures,id),dest=path.join(out,id)
  const {rows,url,title,meta}=JSON.parse(fs.readFileSync(path.join(src,'timing.json')))
  assert.equal(url,'https://www.bilibili.com/video/'+bv+'/?p='+p)
  if(id==='glowArcade'){
    const folder=path.resolve(captures,'arcClose')
    const extra=JSON.parse(fs.readFileSync(path.join(folder,'timing.json')))
    assert.equal(extra.url,url)
    rows.push(...extra.rows.map(r=>({...r,folder})))
    rows.sort((a,b)=>a.t-b.t)
  }
  assert(rows.length>=keys.length && keys.every(([k,t],i)=>rows.some(r=>r.t===t)&&(!i||(k>keys[i-1][0]&&t>keys[i-1][1]))))
  fs.mkdirSync(dest,{recursive:true})
  // Some players return to a prior cut at the very last seek. Keep only reviewed frames.
  const samples=rows.filter(({t})=>t>=keys[0][1]&&t<=keys.at(-1)[1]).map(({path:file,state,t,folder},i)=>{
    assert(/^\d{3}\.jpg$/.test(file)&&Math.abs(state[0]-t)<.05&&state[1]===meta.w&&state[2]===meta.h)
    assert(!i||t>rows[i-1].t)
    const name=folder?'cut-'+file:file
    fs.copyFileSync(path.join(folder||src,file),path.join(dest,name))
    return {file:id+'/'+name,t}
  })
  console.log(name,samples.length,samples[0].t,samples.at(-1).t)
  return {id,name,url,title,meta,note,keys,samples}
})
fs.writeFileSync(path.join(out,'sources.json'),JSON.stringify(refs,null,2)+'\n')
