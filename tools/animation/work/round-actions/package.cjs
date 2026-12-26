// node package.cjs <isolated capture directory> [...]
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const convert = require('../duel-study/frames.cjs')
const run = require('node:child_process').execFileSync
function renderSound(cues, dest, seconds) {
  const inputs=[], filters=[], channels=[]
  for(const {params:p,at} of cues){
    if(p.gain<=-60)continue
    assert(/^[a-z]+$/.test(p.sound) && p.pitch>0 && p.pitch<=2 && at>=0)
    const i=channels.length
    inputs.push('-i',path.join(__dirname,'../../../../assets/presentation/impact_audio',p.sound+'.wav'))
    filters.push(`[${i}:a]asetrate=${Math.round(44100*p.pitch)},aresample=44100,volume=${p.gain}dB,adelay=${Math.round(at*1000)}[a${i}]`)
    channels.push('[a'+i+']')
  }
  if(!channels.length)return false
  filters.push(channels.join('')+'amix=inputs='+channels.length+':normalize=0,apad[out]')
  run('ffmpeg',['-v','error','-y',...inputs,'-filter_complex',filters.join(';'),'-map','[out]','-t',String(seconds),path.join(dest,'mix.wav')])
  return true
}
module.exports = {renderSound}
if (require.main === module) for (const dir of process.argv.slice(2)) {
  const m = JSON.parse(fs.readFileSync(path.join(dir, 'manifest.json')))
  const {scene, frames, id, fps, rival} = m
  assert(!m.live && m.side === 0 && fps === 60 && scene === 'res://games/xubodang/classic/battle/battle.tscn')
  const outfit = frames[0].outfit
  assert(['martial','ninja','spartan'].includes(outfit))
  assert(frames.every((f,i) => f.outfit === outfit && f.file === String(i).padStart(4,'0')+'.png'))
  assert.equal(frames.at(-1).motion, m.knockout ? 'Defeat' : 'Idle')
  const marks = {起势:0}
  const receiving = id === '003' && rival === '000'
  if (m.knockout) {
    assert(receiving && m.hp_before === 1 && m.hp_after === 0)
    const at = Math.round(m.contact * fps)
    assert(at > 0 && frames[at-1].motion === 'Xu')
    assert(frames.length > at+37)
    const floor = m.sounds.find(c=>c.key==='000.floor')
    const ko = m.sounds.find(c=>c.key.endsWith('.ko'))
    assert(ko && floor && frames.slice(at,at+ko.params.stop+1).every(f=>f.frame===0))
    assert(frames.slice(at).every((f,i)=>f.motion==='Defeat' && (!i || f.frame>=frames[at+i-1].frame)))
    const reach = n=>frames.findIndex(f=>f.motion==='Defeat' && f.frame>=n)
    Object.assign(marks,{致命一击:at,失衡:reach(9),翻倒:reach(21),落地:Math.round(floor.at*fps),停稳:reach(37)})
    assert(marks.停稳>marks.落地 && marks.落地>marks.翻倒)
  } else if (receiving) {
    const at = Math.round(m.contact*fps)
    const peak = frames.findIndex(f=>f.motion==='Hurt' && f.frame===24)
    const idle = frames.findIndex((f,i)=>i>at && f.motion==='Idle')
    assert(at>0 && frames[at-1].motion==='Xu' && frames[at].motion==='Hurt')
    assert(peak>at && peak<idle && Math.round((frames[idle].sec-m.contact)*fps)===30)
    assert(frames.slice(at,idle).every((f,i)=>f.motion==='Hurt' && (!i || f.frame>=frames[at+i-1].frame)))
    assert(frames.every(f=>f.x===frames[0].x && f.y===frames[0].y))
    Object.assign(marks,{命中:at,后仰:peak,回正:idle-6,站稳:idle})
  } else if (id === '000') {
    const launch = frames.findIndex(f => f.motion === 'Retreat')
    const peak = frames.reduce((best,f,i) => f.y < frames[best].y ? i : best, 0)
    const land = frames.findIndex((f,i) => i > peak && f.x === frames[0].x && f.y === frames[0].y)
    assert(launch > 0 && peak > launch && land > peak)
    marks[rival === '110' ? '落空' : '接触'] = Math.round(m.contact*fps)
    Object.assign(marks,{蹬地:launch,腾空:peak,落地:land})
  } else {
    assert(id === '003' && rival === '003')
    const skill = fs.readFileSync(path.join(__dirname,'../../../../games/xubodang/shared/skills/charge.gd'),'utf8')
    const gain = skill.split('const GAIN_FRAME := ')[1].split('}')[0]
    marks.得气 = Number(gain.split('"'+outfit+'":')[1].split(',')[0])
    assert(Number.isInteger(marks.得气) && frames[marks.得气].motion === 'Xu')
  }
  marks[m.knockout?'回合结束':'待机'] = frames.length-1
  const key = m.knockout ? 'defeat' : receiving ? 'hit' : id === '000' && rival === '110' ? 'miss' : id
  const dest = path.join(__dirname,'../../outputs/round-actions',outfit,key)
  convert(dir,dest,frames.length)
  const audio=renderSound(m.sounds || [],dest,frames.length/fps)
  fs.writeFileSync(path.join(dest,'manifest.json'),JSON.stringify({scene,id,rival,outfit,fps,marks,audio}))
  console.log(outfit,key,marks)
}
