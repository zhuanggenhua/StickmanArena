// Freeze the independently recorded official battle paths. Never compile a plan here.
// Input is the verified capture directory, with hashes from the published preview.
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')
const {createHash} = require('node:crypto')
const {scenarios} = require('../../animation/outputs/clone-godot/combat.json')
const result = {}
for (const count of [3, 6, 8, 32]) {
  const entry = scenarios.find(s => s.id === String(count))
  const file = process.argv[2] ? path.join(process.argv[2], 'melee-'+count+'.json') : entry.source_capture
  const raw = fs.readFileSync(file)
  const sha256 = createHash('sha256').update(raw).digest('hex')
  assert.equal(sha256, entry.source_capture_sha256)
  const {tracks, frames, duration, min_gap, complete} = JSON.parse(raw)
  assert(complete && frames.at(-1).reset && tracks.length === count)
  const samples = frames.filter(f=>!f.reset).map(f=>{
    assert.equal(f.actors.length,count)
    return [Math.round(f.time*60), ...f.actors.flatMap(a=>a.slice(0,2).map(n=>Math.round(n*1e6)))]
  })
  result[count] = {sha256, duration, min_gap, tracks, samples}
}
fs.writeFileSync(path.join(__dirname,'melee-direct-tracks.json'), JSON.stringify(result)+'\n')
