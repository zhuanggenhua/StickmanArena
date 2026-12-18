"""Build only the selected 0.8 s single attack in the shared local player."""
import base64, io, json, os, re
from pathlib import Path
from PIL import Image
from ruby_motion import renderer, sample

here=Path(__file__).resolve().parent

def references():
    gif=Path(os.getenv('RUBY_SINGLE_GIF',Path.home()/'Downloads/Baphomet_action17.gif'))
    recovery=Path(os.getenv('RUBY_RECOVERY_FRAME',r'C:/Users/Administrator/Documents/Codex/2026-11-18/e-zhanggenhua-temp-2/work/ruby/mod-ref/alliance-gallery/remake/5BB/refs/rrb202_09.png'))
    def png(b):
        return 'data:image/png;base64,'+base64.b64encode(b).decode()
    frames=[]
    with Image.open(gif) as im:
        assert im.n_frames==8
        for i in range(8):
            im.seek(i)
            assert im.info['duration']==150
            stream=io.BytesIO()
            im.convert('RGBA').save(stream,'PNG')
            frames.append(png(stream.getvalue()))
    return frames+[png(recovery.read_bytes())]

def ex_references(forest,data):
    folder=forest/'tools/character_preview/references/ruby_ex_shot'
    ref=json.loads((folder/'source.json').read_bytes())
    shots=[round(e['time']*60) for e in data['clip']['events'] if e['name']=='开火']
    assert shots==ref['shotTicks']==[28,49,70,91]
    assert ref['fps']==60 and ref['total_ticks']==130
    data.update(shots=shots,refTicks=[],refs=[])
    for entry in ref['sequence']:
        assert entry['start_tick']==len(data['refTicks'])
        data['refTicks'].extend([int(entry['sprite'][-2:])]*entry['ticks'])
    assert len(data['refTicks'])==130
    for i in range(20):
        image=(folder/f'rrb404_{i:02}.png').read_bytes()
        data['refs'].append('data:image/png;base64,'+base64.b64encode(image).decode())
    actual=[i for i,f in enumerate(data['clip']['frames']) if any(d['layer']=='effect' for d in f['draws'])]
    assert actual==[s+i for s in shots for i in range(8)]

def single_page(forest,html,js,ex=False,rifle=False):
    data=sample(forest,'rifle_shot' if rifle else 'ex_shot' if ex else 'attack_old')
    if rifle:
        folder=forest/'tools/character_preview/references/ruby_rifle_shot'
        ref=json.loads((folder/'source.json').read_bytes())
        shots=[round(e['time']*60) for e in data['clip']['events'] if e['name']=='开火']
        assert shots==ref['shot_ticks']==[4,12,20]
        data.update(shots=shots,refTicks=[],refs=[])
        for e in ref['sequence']:
            assert len(data['refTicks'])==e['start_tick']==e['original_tick']-6
            data['refTicks'].extend([int(e['sprite'][-2:])-2]*e['ticks'])
        assert len(data['refTicks'])==36
        for i in range(2,6):
            data['refs'].append('data:image/png;base64,'+base64.b64encode((folder/f'rrb407_{i:02}.png').read_bytes()).decode())
    elif ex:
        ex_references(forest,data)
    else:
        data['refs']=references()
    common=(here/'ruby_motion.js').read_text('utf8')
    code=(here/'ruby-single.js').read_text('utf8')
    code=code.replace('// @shared',common[common.index(' // @renderer'):common.index(' function poseAt(')])
    code=code.replace('// @player',common[common.index(' function render('):common.index(' return {poseAt,play,')])
    code=code.replace('// @renderer',renderer(forest)).replace('// @lines',(here/'ruby-single-lines.js').read_text('utf8'))
    if ex:
        keys='ruby-rifle-lines.js' if rifle else 'ruby-ex-lines.js'
        code=(here/'ruby-shot-guide.js').read_text('utf8')+'\n'+(here/keys).read_text('utf8')+'\n'+code
    code=code.replace('/* @data */',json.dumps(data,separators=(',',':')))
    html=html.replace('18 号待机','单次挥镰').replace('露比舞装 · 待机','露比 · 单次挥镰')
    html=html.replace('18_01 · 原装待机','原帧 · 按动作阶段对照').replace('max=59','max=48')
    html=html.split('</nav>')[0]+'''<label><input type="checkbox" id="sketch">姿态线稿</label></nav>
<small>18_01 · 0.80 秒 · 60 Hz　<span id="sample"></span>　<a id="original" target="_blank">原图</a></small></main>'''
    if ex:
        html=html.replace('</style>', '''section:has(#ink:not([hidden])){grid-template-columns:repeat(3,minmax(0,1fr))}
@media(max-width:740px){section:has(#ink:not([hidden])){grid-template-columns:1fr 1fr}#ink{grid-column:2}}
nav{flex-wrap:wrap;gap:8px 12px}</style>''')
        html=html.replace('</section>','''<article id="ink">原帧线稿 · <span id="cel"></span><canvas width=1040 height=740></canvas></article></section>''')
        html=html.replace('<label><input type="checkbox" id="sketch">姿态线稿</label>', '')
        html=html.replace('<nav>', '''<nav><label><input type="checkbox" id="paper" checked>原帧线稿</label><label><input type="checkbox" id="sketch">叠到 MOD 原帧</label>''')
        html=html.replace('</small>', '　线稿按原图描绘，遮挡处关节为推断。</small>')
        html=html.replace('<nav>','<nav><label><input type="checkbox" id="rightGuide">连射右臂适配稿</label>')
        js=js.replace("if(motion&&el('sketch').checked)motion.guide(left,f);","if(motion&&el('rightGuide').checked)motion.guide(left,f);")
        js=js.replace("el('sketch').onchange=draw;", "el('rightGuide').onchange=el('sketch').onchange=draw;")
        js=js.replace("el('sketch').onchange=draw;", "el('paper').onchange=()=>{el('ink').hidden=!el('paper').checked;draw()};el('sketch').onchange=draw;")
        html=html.replace('单次挥镰','EX 四连射').replace('原帧 · 按动作阶段对照','MOD · EX 同步原帧').replace('max=48','max=130').replace('0.80 秒','2.17 秒')
        html=html.replace('</nav>','<label><input type="checkbox" id="flash" checked>闪光</label></nav>')
        js=js.replace("el('sketch').onchange=draw;","el('sketch').onchange=el('flash').onchange=draw;")
    if rifle:
        html=html.replace('EX 四连射','闭合三连射').replace('EX 同步','闭合三连射').replace('max=130','max=36').replace('2.17 秒','0.60 秒').replace('遮挡处关节','遮挡的后手')
    js=js.replace('await createFold()', 'await createSingle()')
    js=js.replace('const dressed=outfit(f,t);','left.save();left.translate(26,40);left.scale(.9,.9);const dressed=outfit(f,0);')
    js=js.replace('if(motion)return motion.update(f);','left.restore();return motion.update(f);')
    js=js.replace('// @wardrobe-playback','}\ninit().catch(e=>{el("sample").textContent=e.message;throw e})')
    return html,code+'\n'+js

if __name__=='__main__':
    from ruby18 import build,out
    rev=build(single=True)
    hub=out/'character-action-preview.html'
    old=hub.read_bytes()
    text=old.decode()
    entry="    single: {name:'普攻 · 单次挥镰',pages:['ruby-18-single.html?rev="+rev+"'],player:'gokuIdle',note:'旧版单击。右侧按阶段对照 RO 原帧（原长 1.2 秒），回收参考 MOD 单帧。手臂和挥落中间姿态为骨骼适配。'},"
    if 'ruby-18-single.html' in text:
        text,n=re.subn(r"    single: .*ruby-18-single\.html[^\r\n]*",entry,text)
    else:
        text,n=re.subn(r"(    fold: .*ruby-18-fold\.html[^\r\n]*)(\r?\n)",lambda m:m[0]+entry+m[2],text)
    assert n==1 and old==hub.read_bytes()
    hub.write_bytes(text.encode())
    print(rev)
