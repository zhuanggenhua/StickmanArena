const assert=require('node:assert/strict'),fs=require('fs'),path=require('path')
const out=path.join(__dirname,'../../../outputs/sunlight-arc/studies')
const clips=[
  ['originalField2','range','动画 · 汇聚景别','BV1RA411x7AE',
    '草地、岸边和举剑特写展示不同可见范围。按起势、汇聚和抬眼对齐，旁观者与场地只用于判断光点分布。',
    [[24,28],[28,31],[31,33.5],[33,36],[36,38],[39,41.5],[41,45],[43,48],[45,52],[46,61],[48,66],[50,69],[54,72],[58,75]]],
  ['shotRock','lateral','动画 · 侧向贯穿','BV1t4411z7sD',
    '黑色圣剑的另一场战斗。用斜向与侧向镜头区分剑光和沿途爆炸，只参考空间关系。颜色、雷电和地表破坏不采用。',
    [[65,129.4],[73,131.3],[78,134],[80,135.5],[84,136.25],[89,138],[91,139.6],[92,139.9],[99,140.5],[108,141.5],[110,141.75],[121,143],[132,145],[145,148]]],
  ['bladeLand','cross','动画 · 陆地对招','BV1Ai421Z7gG',
    '交锋和回切握剑近景。仅对照白芯、金缘和接触点，另一招的红光与碰撞后的扇面不用于推断自由飞行。',
    [[65,133],[74,135],[79,137],[92,138],[100,139],[112,142],[120,146],[127,148],[138,151],[145,153],[151,156]]]
]
const data=clips.map(([folder,id,name,bv,note,keys])=>{
  const {url,rows,title}=JSON.parse(fs.readFileSync(path.resolve(process.argv[2],folder,'timing.json')))
  assert.equal(url,'https://www.bilibili.com/video/'+bv+'/?p=1')
  const dir=path.join(out,id)
  fs.mkdirSync(dir,{recursive:true})
  const samples=rows.filter(x=>x.t>=keys[0][1]&&x.t<=keys.at(-1)[1]).map(({t,state,path:file},i)=>{
    assert(Math.abs(t-state[0])<.12&&state[1]>0&&state[2]>0)
    const target=id+'/'+String(i).padStart(3,'0')+'.jpg'
    fs.copyFileSync(path.join(process.argv[2],folder,path.basename(file)),path.join(out,target))
    return {t,file:target}
  })
  assert(keys.every(([i,time])=>samples.some(s=>s.t===time)))
  console.log(id,samples.length)
  return {id,name,url,title,note,keys,samples}
})
fs.writeFileSync(path.join(out,'angles.json'),JSON.stringify(data,null,2)+'\n')

