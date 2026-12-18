import base64,json,re
from pathlib import Path
from ruby_motion import sample,renderer
from ruby18 import build,out
here=Path(__file__).resolve().parent

def burst_page(forest,html,js):
    data=sample(forest,'petal_burst_flow')
    folder=forest/'tools/character_preview/references/ruby_petal_burst'
    ref=json.loads((folder/'source.json').read_bytes())
    names=sorted({n for seg in ref['segments'] for n,d in seg['frames']})
    ticks=[names.index(n) for seg in ref['segments'] for n,d in seg['frames'] for _ in range(d)]
    assert len(names)==26 and len(ticks)==292 and ref['fps']==60
    data.update(names=names,refTicks=ticks,refs=['data:image/png;base64,'+base64.b64encode((folder/(n+'.png')).read_bytes()).decode() for n in names])
    common=(here/'ruby_motion.js').read_text('utf8')
    single=(here/'ruby-single.js').read_text('utf8')
    viewer=(forest/'tools/character_preview/viewer.js').read_text('utf8')
    vfx=viewer[viewer.index('  function burstLight'):viewer.index('  const danceHold')]
    for name in ('skillBackdrop','skillForeground'):
        start=viewer.index('  function '+name+'(')
        vfx+=viewer[start:viewer.index('\n  }',start)+4]+'\n'
    code=(here/'ruby-burst.js').read_text('utf8')
    code=code.replace('// @shared',common[common.index(' // @renderer'):common.index(' function poseAt(')])
    code=code.replace('// @player',common[common.index(' function render('):common.index(' return {poseAt,play,')])
    code=code.replace('// @bind',single[single.index(' function place('):single.index(' function poseAt(')])
    code=code.replace('// @renderer',renderer(forest)).replace('// @lines',(here/'ruby-burst-lines.js').read_text('utf8')).replace('// @fx',vfx)
    code=code.replace('/* @data */',json.dumps(data,separators=(',',':')))
    html=html.replace('18 号待机','花瓣突进').replace('露比舞装 · 待机','露比 · 花瓣突进').replace('18_01 · 原装待机','MOD · 同步原帧').replace('max=59','max=292')
    html=html.split('</nav>')[0]+'''</nav><small>18_01 · 4.87 秒 · 60 Hz　<span id="sample"></span>　<a id="original" target="_blank">原图</a>　遮挡处手脚为推断</small></main>'''
    html=html.replace('<nav>', '''<nav><label><input type="checkbox" id="flash" checked>突进特效</label><label><input type="checkbox" id="dummy" checked>对手</label><label><input type="checkbox" id="sketch">叠加手绘稿</label>''').replace('</style>','nav{flex-wrap:wrap}</style>')
    html=html.replace('</section>', '''<article>火柴人 · 手绘姿态稿　<span id="studyName"></span><canvas id="study" width="1040" height="740"></canvas></article></section>''')
    html=html.replace('</style>','section{grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}article{font-size:14px}#studyName{color:#edbb87}@media(max-width:650px){section{grid-template-columns:repeat(2,minmax(0,1fr))}article:last-child{grid-column:span 2;width:60%;margin:auto}}</style>')
    js=js.replace('await createFold()', 'await createBurst()').replace('const dressed=outfit(f,t);','motion.stage(left,f,renderer,off);const dressed=outfit(f,0);')
    js=js.replace('if(motion)return motion.update(f);','left.restore();motion.finish(left,f);return motion.update(f);')
    js=js.replace("el('sketch').onchange=draw;", "for(const id of ['flash','dummy','sketch'])el(id).onchange=draw;")
    js=js.replace('// @wardrobe-playback','}\ninit().catch(e=>{el("sample").textContent=e.message;throw e})')
    return html,code+'\n'+js

if __name__=='__main__':
    rev=build(burst=True)
    hub=out/'character-action-preview.html'
    old=hub.read_bytes()
    text=old.decode()
    entry="    burst18: {name:'花瓣突进 · 穿身',pages:['ruby-18-burst.html?rev="+rev+"'],player:'gokuIdle',note:'成品、MOD 原帧与手绘火柴人姿态稿共用进度。关掉特效可检查握点与落脚。'},"
    if 'ruby-18-burst.html' in text:
        text,n=re.subn(r'    burst18: .*ruby-18-burst\.html[^\r\n]*',entry,text)
    else:
        text,n=re.subn(r'(    rifle: .*ruby-18-rifle\.html[^\r\n]*)(\r?\n)',lambda m:m[0]+entry+m[2],text)
    assert n==1 and old==hub.read_bytes()
    hub.write_bytes(text.encode())
    print(rev)
