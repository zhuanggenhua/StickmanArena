// Run the reviewed dust emitters, not a browser capture. Only the source
// triangle meshes, model-space transforms and RGBA are needed by MultiMesh.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')
const zlib = require('node:zlib')
const evaluate = (file, name) => vm.runInNewContext(fs.readFileSync(require.resolve(file), 'utf8') + '\n' + name)
const T = evaluate('../spartan-28/three-bundle.js', 'TournamentThree')
const target = path.resolve(__dirname, '../../../../assets/presentation/fx/jump/source.json')
const pack = values => Buffer.from(new Float32Array(values).buffer).toString('base64')

function dust(name, study) {
  const create = evaluate('../' + name + '-jump/dust.js', 'createJumpLanding')
  const modelScale = study.modelPerHeight ?? 1.9
  const fx = create(T, new T.Scene(), study, modelScale, new T.PerspectiveCamera())
  const groups = new Map()
  for (const mesh of fx.group.children) {
    const geo = mesh.geometry
    assert(!geo.index && geo.attributes.position.count % 3 === 0)
    if (!groups.has(geo)) groups.set(geo, {xyz:pack(geo.attributes.position.array), keys:[], frames:[], capacity:0})
  }
  for (let t=0; t<study.height.length; t++) {
    fx.show(t, true, 1)
    const batches = new Map(Array.from(groups.keys(), geometry => [geometry, []]))
    if (fx.group.visible) {
      assert(fx.group.scale.equals(new T.Vector3(1,1,1)))
      for (const m of fx.group.children) {
        if (!m.visible) continue
        m.updateMatrix()
        // Three matrix columns match Basis(x,y,z). Store only the affine
        // components. Godot handles facing and camera depth at render time.
        const e = m.matrix.elements, dst = batches.get(m.geometry)
        for (const k of [0,4,8,12]) dst.push(e[k],e[k+1],e[k+2])
        const rgb = m.material.color.getHex()
        dst.push((rgb>>16)/255, ((rgb>>8)&255)/255, (rgb&255)/255, m.material.opacity)
      }
    }
    for (const [geo, values] of batches) {
      const batch = groups.get(geo)
      const packed = pack(values)
      const index = batch.frames.indexOf(packed)
      batch.keys.push(!packed ? -1 : index < 0 ? batch.frames.push(packed)-1 : index)
      batch.capacity = Math.max(batch.capacity, values.length / 16)
    }
  }
  const result = Array.from(groups.values())
  for (let t=0; t<study.height.length; t++) {
    const expected = name === 'spartan' ? t>=study.landing && t<study.landing+20 :
      (t>=study.lift && t<study.lift+14) || (t>=study.landing && t<study.landing+15)
    assert.equal(result.some(batch => batch.keys[t] !== -1), expected, name + ' dust tick ' + t)
  }
  return result
}

function thinRing() {
  // AIR 17100 uses cropped, individually registered cels. The source
  // encoder writes one IDAT and zero-filter RGBA rows (source.cjs).
  const {land,offset,touch} = require('../martial-jump/trajectory.cjs')
  const {cel} = require('../martial-jump/source.cjs')
  const sequence = land.flatMap((row,i) => Array(row.ticks).fill(i))
  assert.deepEqual(sequence, [0,1,2,3,4,4,5,5,6,6])
  const cels = land.map(({id}) => {
    const {src,w,h,x,y} = cel(id)
    const png = Buffer.from(src.split(',')[1], 'base64')
    assert.equal(png.toString('ascii',37,41), 'IDAT')
    const pixels = zlib.inflateSync(png.subarray(41,41+png.readUInt32BE(33)))
    const rgba = Buffer.alloc(w*h*4)
    for(let j=0; j<h; j++) {
      const at = j*(4*w+1)
      assert.equal(pixels[at], 0)
      pixels.copy(rgba, j*w*4, at+1, at+1+w*4)
    }
    // Match CanvasTexture. Do not interpolate an invisible palette entry
    // into the visible edge when sampling the mip chain.
    for(let i=0; i<rgba.length; i+=4) if (!rgba[i+3]) rgba.fill(0, i, i+3)
    return {x,y,w,h,rgba:zlib.deflateSync(rgba).toString('base64')}
  })
  return {first:touch+1, offset, sequence, cels}
}

const source = JSON.stringify({
  martial:thinRing(),
  ninja:dust('ninja',require('../ninja-jump/build.cjs').study),
  spartan:dust('spartan',require('../spartan-jump/perform.cjs').study)
})+'\n'
if (process.argv.includes('--check')) assert(fs.readFileSync(target,'utf8').replaceAll('\r\n','\n') === source, 'Jump 001 FX require re-export')
else {
  fs.mkdirSync(path.dirname(target),{recursive:true})
  fs.writeFileSync(target,source)
}
console.log('Jump 001 FX: AIR 17100, Ninja + Spartan mesh trajectories verified.')
