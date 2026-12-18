"""Shared 05_03 clothing material for the wardrobe and both qi skills."""
import hashlib
import json
import re
from pathlib import Path


def gi_renderer(code):
    anchor = 'const renderer=new Renderer(off,atlas);'
    if code.count(anchor) != 1:
        raise ValueError('05 renderer initialization changed')
    return code.replace(anchor, 'const renderer=giRenderer(off,atlas);')


def with_martial_preview(page):
    page = page.replace('舞装定稿</a>', '旧版形象稿</a><a href="gi-05-v4/idle.png" target="_blank">新版实机</a>')
    page = page.replace('武道服与护腕','龙珠舞装').replace('两侧共用原骨架和蒙皮','同一原骨架 · 左侧为 Godot 待机采样')
    page = page.replace(' const renderer=giRenderer(off,atlas);',''' const renderer=giRenderer(off,atlas);
 const giIdle=await Promise.all(Array.from({length:60},async(_,i)=>{
   const frame=new Image();frame.src='gi-05-v4/'+String(i).padStart(2,'0')+'.webp?v=tailor20';
   await frame.decode();return frame;
 }));''')
    return page.replace('''  renderer.paint({pieces:giPieces(f.pieces,el('cloth').checked)});
  left.drawImage(off,0,0,W,H);''','''  if(el('cloth').checked){
    const frame=giIdle[Math.min(59,Math.floor(t*60+1e-7))];
    left.drawImage(frame,origin-640/2.1,ground-642/2.1,1280/2.1,720/2.1);
  }else{
    renderer.paint({pieces:giPieces(f.pieces,false)});
    left.drawImage(off,0,0,W,H);
  }''')


def build_gi(root, html, base, data, js, feet):
    parts = {part['node']: data['meshes'][part['mesh']] for part in data['rig']['draw']}
    expected = {35:[51,270,204,368],14:[0,690,198,141],20:[0,839,178,180],
                45:[253,681,235,38],46:[253,753,235,38]}
    assert all(parts[i]['rect']==rect and parts[i]['texture']==parts[35]['texture']
               for i,rect in expected.items()), 'Check the 05_03 clothing UVs'
    page = html.replace('忍者舞装','龙珠武道服').replace('#ninja/costume','#goku/costume')
    page = page.replace('<label><input type=checkbox id=band checked>护额</label>', '')
    page = page.replace('上衣和袖片','武道服与护腕').replace('05_03 · 原装','05_03 · 医生原装')
    page = page.replace('1 秒　·','1 秒　·　60 Hz　·')
    page = page.replace('</nav>', '<a href="gi-05-design.png" target="_blank">舞装定稿</a></nav>')
    material = (root/'gi05.js').read_text('utf8')
    player = js[:js.index(' const band=new Image()')] + js[js.index(' const atlas='):]
    player = gi_renderer(player)
    player = player[:player.index('  const tones=')] + '''
  renderer.paint({pieces:giPieces(f.pieces,el('cloth').checked)});
  left.drawImage(off,0,0,W,H);
''' + player[player.index("  if(el('bones')"):]
    player = player.replace("'band','cloth'", "'cloth'").replace('忍者舞装','龙珠武道服')
    player = player.replace("'ninja/'+motion", "'goku/costume'")
    source = json.dumps(data,separators=(',',':'))
    result = page+'<script>'+base+'const source='+source+';\n'+material+'\n'+player.replace('function overlay',feet+'function overlay')+'</script>'
    out = Path('outputs/gi-05.html')
    out.write_text(with_martial_preview(result),'utf8')
    rev = hashlib.sha256(out.read_bytes()).hexdigest()[:12]
    hub = out.with_name('character-action-preview.html')
    before = hub.read_bytes()
    after, count = re.subn(rb'gi-05\.html(?:\?rev=[0-9a-f]+)?', ('gi-05.html?rev='+rev).encode(), before)
    assert count == 1
    if before != after:
        hub.write_bytes(after)
