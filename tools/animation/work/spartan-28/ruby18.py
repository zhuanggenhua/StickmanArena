"""Build Ruby's 18_01 dressing-room entry from the gallery's unmodified pack."""
from pathlib import Path
import json, re, hashlib, base64

here = Path(__file__).resolve().parent
out = here.parents[1] / 'outputs'
forest = Path('E:/zhanggenhua/temp/project/ForestLegions')
weapon = forest/'assets/hero/ruby_skin/weapon_mechanical_source.png'

def build(fold=False, single=False, ex=False, rifle=False, burst=False):
    ex=ex or rifle
    gallery = (out/'stickmans-90.html').read_text('utf8')
    base, raw = gallery.split('<script>')[1].split('(async()=>')[0].split('const pack=')
    pack = json.loads(raw.rstrip(';\n\r '))
    rig = pack['rigs']['18_01']
    donor = pack['rigs']['05_03']
    clip = pack['clips']['18']
    assert (clip['name'],clip['length'],clip['fps']) == ('18_Idle_ANIM',1,60)
    assert all(rig['nodes'][i] == donor['nodes'][i] for i in (3,4,5))
    assert [p['targets'] for p in rig['draw'] if p['node'] in (41,42,49)] == [
        [55,56,57,58],[43,44,45,46,47,48],[50,51,52,53,54]]
    # Reuse the clothing subtree at its matching body02 parent, never import a second body.
    dress = next(p for p in donor['draw'] if p['node']==35)
    assert dress['targets']==[36,37,38] and [n['parent'] for n in donor['nodes'][35:39]]==[5,35,36,37]
    assert pack['meshes'][dress['mesh']]['rect']==[51,270,204,368]
    collar = pack['rigs']['18_02']
    assert collar['nodes'][42] == rig['nodes'][41]
    folds = [dict(p,rest=collar['nodes'][p['node']]) for p in collar['draw'] if p['node'] in (56,57,58)]
    assert len(folds)==3 and all(p['rest']['parent']==42 and not p['targets'] for p in folds)
    hood_source = pack['rigs']['24_02']
    assert hood_source['nodes'][5]['path']==rig['nodes'][27]['path']
    hood = next(p for p in hood_source['draw'] if p['node']==5)
    assert pack['meshes'][hood['mesh']]['rect']==[0,0,520,458] and not hood['targets']
    # Only the aperture matters here. Do not import the other head or its rig.
    opening = next(p for p in pack['rigs']['26_01']['draw'] if p['node']==5)
    mask = pack['meshes'][opening['mesh']]
    assert mask['rect']==[0,0,520,458] and mask['pivot']==[.5,.5]
    garment_nodes=donor['nodes'][:39]
    garment_track={n['path']:pack['clips']['05']['channels'][n['path']] for n in garment_nodes
                   if n['path'] in pack['clips']['05']['channels']}
    pieces = rig['draw']+[dress,hood]+folds
    meshes = {p['mesh']:pack['meshes'][p['mesh']] for p in pieces}
    textures = {m['texture']:pack['textures'][m['texture']] for m in meshes.values()}
    textures[mask['texture']]=pack['textures'][mask['texture']]
    for name in ('dress','sleeve','hair','tucked','eyes','pants','boots'):
        path=here/'ruby-stock'/f'{name}.svg'
        textures['ruby'+name.title()]=dict(url='data:image/svg+xml;base64,'+base64.b64encode(path.read_bytes()).decode())
    data = dict(rig=rig,clip=clip,dress=dress,
                garment=dict(nodes=garment_nodes,channels=garment_track),
                meshes=meshes,textures=textures,folds=folds,hood=hood,opening=mask['texture'],
                scythe='data:image/png;base64,'+base64.b64encode(weapon.read_bytes()).decode())
    html = (here/'ui.html').read_text('utf8').split('<nav>')[0]
    html = html.replace('斯巴达舞装','露比舞装').replace('28 号','18 号').replace('#spartan/costume','#ruby/costume')
    html = html.replace('原包素体','18_01 · 原装待机')+'''<nav>
<label><input type="checkbox" id="gear" checked>长镰</label>
<label><input type="checkbox" id="dress" checked>黑裙与衣袖</label>
<label><input type="checkbox" id="cape" checked>红披风</label>
<label><input type="checkbox" id="hood">戴上兜帽</label>
<label><input type="checkbox" id="hair" checked>头发</label>
<label><input type="checkbox" id="eyes" checked>眼睛</label>
<label><input type="checkbox" id="pants" checked>裤子</label>
<label><input type="checkbox" id="boots" checked>靴子</label>
<label><input type="checkbox" id="bones">骨骼叠图</label></nav>
<small>18_01_PF　·　18_Idle_ANIM　·　1 秒　·　60 Hz　·　05_03 衣身　·　两侧共用原包待机曲线<span id="pace" hidden></span></small></main>'''
    # Reuse the wardrobe's texture loader, dual canvases, timeline and frame stepping.
    player=(here/'costume.js').read_text('utf8')
    setup=player[player.index(' const atlas='):player.index(' const renderer=')]
    controls=player[player.index("  el('timeline').value="):player.index(" for(const id of ['bones'")]
    js=(here/'ruby18.js').read_text('utf8')
    js=js.replace('// @wardrobe-loader',setup).replace('// @wardrobe-controls',controls)
    if burst:
        from ruby_burst import burst_page
        html,js=burst_page(forest,html,js)
        data.pop('scythe')
    elif single or ex:
        from ruby_single import single_page
        html,js=single_page(forest,html,js,ex=ex,rifle=rifle)
        data.pop('scythe')
    elif fold:
        from ruby_motion import fold_page
        html,js=fold_page(forest,html,js)
        data.pop('scythe')
    else:
        js=js.replace('// @wardrobe-playback',player[player.index(' function tick'):])
    result=html+'<script>'+base+'const source='+json.dumps(data,separators=(',',':'))+';\n'+js+'</script>'
    target=out/('ruby-18-ex.html' if ex else 'ruby-18-single.html' if single else 'ruby-18-fold.html' if fold else 'ruby-18.html')
    if rifle: target=out/'ruby-18-rifle.html'
    if burst: target=out/'ruby-18-burst.html'
    target.write_bytes(result.encode())
    return hashlib.sha256(target.read_bytes()).hexdigest()[:12]

def export_card(rev):
    """Use the same player for the role picker. No separate costume illustration."""
    from playwright.sync_api import sync_playwright
    with sync_playwright() as pw:
        browser=pw.chromium.launch(channel='chrome',headless=True,args=['--enable-unsafe-swiftshader','--mute-audio'])
        page=browser.new_page()
        result=page.goto('http://127.0.0.1:8766/outputs/ruby-18.html?rev='+rev)
        assert result.ok and hashlib.sha256(result.body()).hexdigest()[:12]==rev
        page.wait_for_function('document.querySelector("#timeline").oninput !== null')
        page.locator('#timeline').evaluate("(e)=>{e.value=38;e.dispatchEvent(new Event('input'))}")
        url=page.locator('#left canvas').evaluate("c=>c.toDataURL('image/png')")
        browser.close()
    card=base64.b64decode(url.split(',')[1])
    assert len(card)>12000
    (out/'ruby-18-design.png').write_bytes(card)

def register(rev,fold_rev):
    hub=out/'character-action-preview.html'
    before=hub.read_bytes()
    text=before.decode('utf8')
    if 'ruby-18.html' not in text:
        key='  ruby: {'
        assert text.count(key+'\n') + text.count(key+'\r\n') == 1
        text=text.replace(key,key+"\n    costume: {name:'露比舞装 · 骨骼待机',pages:['ruby-18.html'],player:'gokuIdle',note:'左侧为红披风和黑裙，右侧为 18_01 原装。两边同步播放同一条待机。'},",1)
    entry="    fold: {name:'收镰变枪 · 骨骼',pages:['ruby-18-fold.html?rev="+fold_rev+"'],player:'gokuIdle',note:'火柴人舞装与《异世界生活》同步对照。两侧共用同一条武器动画。'},"
    if 'ruby-18-fold.html' not in text:
        assert text.count('  ruby: {\n')+text.count('  ruby: {\r\n')==1
        text=re.sub(r"(    costume: [^\n]*ruby-18\.html[^\n]*\n)",lambda m:m[1]+entry+'\n',text,count=1)
        text=text.replace("shot: { name: '收镰变枪', pages: ['ruby-shot-review", "shot: { name: '收镰变枪 · 旧平涂', pages: ['ruby-shot-review")
    text,n=re.subn(r'ruby-18-fold\.html\?rev=[0-9a-f]+','ruby-18-fold.html?rev='+fold_rev,text)
    assert n==1
    text,count=re.subn(r'ruby-18\.html(?:\?rev=[0-9a-f]+)?','ruby-18.html?rev='+rev,text)
    assert count==1 and 'ruby-legacy-actions.html' in text
    text,count=re.subn(r"  ruby: \{name: '露比', image: '(?:ruby-static-flat-color|ruby-18-design)\.png(?:\?rev=[0-9a-f]+)?', summary: '[^']*'\},",
                       "  ruby: {name: '露比', image: 'ruby-18-design.png?rev="+rev+"', summary: '红披风与长镰 · 18_01 原包骨骼待机。平涂稿与旧版动作保留对照。'},",text)
    assert count==1
    if text.encode()!=before:
        assert hub.read_bytes()==before
        hub.write_bytes(text.encode())

if __name__=='__main__':
    rev=build()
    fold_rev=build(fold=True)
    export_card(rev)
    register(rev,fold_rev)
