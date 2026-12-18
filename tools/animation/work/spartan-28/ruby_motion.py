"""Import ForestLegions' published Godot samples into the existing 18_01 player."""
import base64
import json
from pathlib import Path


def sample(forest, clip_id='fold_to_rifle'):
    cache = (forest/'.cache/character_preview').resolve()
    def read(url):
        path = (cache/url.removeprefix('/data/')).resolve()
        assert url.startswith('/data/') and path.is_relative_to(cache)
        return path.read_bytes()

    manifest = json.loads((cache/'manifest.json').read_bytes())
    char = next(c for c in manifest['characters'] if c['id']=='ruby_rose')
    spec = next(c for c in char['clips'] if c['id']==clip_id)
    clip = json.loads(read(spec['url']))
    ticks={'ex_shot':130,'rifle_shot':36,'petal_burst_flow':292}.get(clip_id,48)
    assert clip['id']==spec['id'] and clip['fps']==60 and abs(clip['duration']*60-ticks)<1e-6
    assert len(clip['frames'])==spec['frameCount']==ticks+1
    ids=set()
    for f in clip['frames']:
        f['draws']=[d for d in f['draws'] if not d.get('outfitOld')]
        parts=[d for d in f['draws'] if d.get('equipmentRole')=='weapon']
        if clip_id=='petal_burst_flow':
            f['roots']=[next(d['transform'][4:] for d in f['draws'] if d['node'].endswith(t)) for t in ('/Skeleton2D/Shadow','/Visual/Shadow','/Visual/Body')]
            f['draws']=parts+[d for d in f['draws'] if d['layer']=='effect']
        if clip_id=='attack_old':
            f['draws']=parts
        if clip_id in ('ex_shot','rifle_shot'):
            f['draws']=parts+[d for d in f['draws'] if d['node']=='Hero/MuzzleFlash/Flash']
        assert parts and all(d['geometryId'] in clip['meshGeometries'] for d in parts)
        assert parts[0]['node'].endswith('/Lever/Art0')
        ids.update(d['texture'] for d in f['draws'] if d.get('texture'))
    images={k:'data:image/png;base64,'+base64.b64encode(read(manifest['textures'][k]['url'])).decode()
            for k in sorted(ids)}
    return dict(clip=clip,images=images,fingerprint=manifest['sourceFingerprint'],source=spec['url'])


def renderer(forest):
    # Share the original geometry decoder and WebGL draw path. Skip the workbench,
    # network, direction overrides, cinematic passes and its independent clock.
    viewer=(forest/'tools/character_preview/viewer.js').read_text('utf8')
    def section(start,end):
        pos=viewer.index(start)
        return viewer[pos:viewer.index(end,pos)]
    return '\n'.join((
        section('  const IDENTITY =','  const clamp ='),
        section('  function cameraFor(', '  const attackDirectionLabels'),
        section('  function triangulate(', '  const layerOf'),
        section('  function resolveMeshGeometries(', '  // Direct the live'),
        section('  class SnapshotRenderer {','    render(target, clip,'),
        '    sampleFrame(frame,store,camera,target){',
        section('      if (this.lost) throw', '      let camera = multiply(cameraFor'),
        '      for(const draw of frame.draws){',
        section('        const image = draw.texture ? store.image', '        const actorView=shot'),
        '        const matrix=multiply(camera,draw.transform||IDENTITY);',
        section('        const color = draw.color || WHITE;', '      const ctx = target.getContext'),
        '      return this.canvas;\n    }\n  }',
    ))


def fold_page(forest,html,js):
    data=sample(forest)
    code=Path(__file__).with_name('ruby_motion.js').read_text('utf8')
    code=code.replace('// @lines',Path(__file__).with_name('ruby-fold-lines.js').read_text('utf8'))
    html=html.replace('</nav>','<label><input type="checkbox" id="sketch">姿态线稿</label></nav>')
    html=html.replace('18 号待机','收镰变枪').replace('露比舞装 · 待机','露比 · 收镰变枪')
    html=html.replace('18_01 · 原装待机','异世界生活 · 源动画').replace('id="label">露比舞装','id="label">蓄波挡 · 露比')
    html=html.replace('max=59','max=48').replace('>长镰</label>','>武器</label>')
    html=html.split('<small>')[0]+'''<small>18_01 原包骨架　·　0.80 秒　·　60 Hz　·　<span id="sample"></span>　<a href="http://127.0.0.1:8767/?item=ruby_rose&amp;clip=fold_to_rifle" target="_blank" rel="noopener">查看源动画</a></small></main>'''
    js=js.replace('// @wardrobe-playback','}\ninit().catch(e=>{el("sample").textContent=e.message;throw e})')
    return html,code.replace('// @renderer',renderer(forest)).replace('/* @data */',json.dumps(data,separators=(',',':')))+'\n'+js
