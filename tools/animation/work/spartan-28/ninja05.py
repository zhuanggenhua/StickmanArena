from pathlib import Path
import sys
p=Path('work/spartan-28')
sharingan_only='--sharingan-only' in sys.argv
amaterasu_only='--amaterasu-only' in sys.argv
s=Path('outputs/ninja-substitution.html').read_text('utf8')
import json
base=s.split('<script>',1)[1].split('const source=',1)[0]
stock_renderer=base
d=json.loads(s.split('const source=',1)[1].split(',encoded=',1)[0])
r=d['rig']
ms=d['meshes']
tracks=json.loads((p/'motion05.json').read_text('utf8'))
assert tracks==d['tracks']
assert all(track['length']==1 and track['fps']==60 for track in tracks.values())
data=dict(rig=r,tracks=tracks,meshes=ms,textures=d['textures'])
base=base.replace('void main() { gl_FragColor = texture2D(sprite, texcoord); }','''uniform float cloth;
      void main(){
       vec4 src=texture2D(sprite,texcoord);
       vec2 p=vec2(texcoord.x,1.-texcoord.y)*1024.;
       vec3 navy=vec3(.155,.18,.29),orange=vec3(1.,.412,.064);
       if(cloth==1.){
        float hem=675.-.0017*(p.x-142.)*(p.x-142.);
        if(p.y>hem)discard;
        float seam=162.+.058*(p.y-489.);
        vec3 fabric=mix(orange,navy,1.-smoothstep(489.,494.,p.y-.42*abs(p.x-seam)));
        if(p.y>hem-25.)fabric=navy;
        if(p.y>hem-9.)fabric=vec3(.04);
        if(p.y<488.&&abs(p.x-159.)<.75*(490.-p.y)+4.)fabric=orange;
        src.rgb*=fabric;
        if(abs(p.x-seam)<3.&&p.y>488.&&p.y<hem-10.)src.rgb=vec3(.83,.84,.85);
       }else if(cloth==2.||cloth==3.){
        float edge=cloth==2.?p.y-.61*p.x-219.:p.y+.65*p.x-158.;
        src.rgb*=edge>0.?orange:navy;
       }
       gl_FragColor=src;
      }''').replace('this.gl = gl;',"""this.gl = gl;this.tone=gl.getUniformLocation(prog,'cloth');""").replace('for (const {vertices, mesh} of pieces) {','for (const {vertices, mesh, tone=0} of pieces) { gl.uniform1f(this.tone,tone);')
html=(p/'ui.html').read_text('utf8').replace('斯巴达舞装','忍者舞装').replace('28 号','05 号').replace('#spartan/costume','#ninja/costume').replace('原包素体','05_03 · 原装待机')
html=html.split('<nav>')[0]+"""<nav><label><input type=checkbox id=band checked>护额</label><label><input type=checkbox id=cloth checked>上衣和袖片</label></nav><small>05_03_PF　·　05_Idle_ANIM　·　1 秒　·　两侧共用原骨架和蒙皮</small></main>"""
js=(p/'costume.js').read_text('utf8')
html=html.replace('</nav>','<label><input type=checkbox id=bones>骨骼叠图</label></nav>').replace('05_03 · 原装待机','05_03 · 原装<span id="motionName"></span>').replace('05_Idle_ANIM','<span id="clipName"></span>')
js="""const {rig,tracks,textures,meshes}=source,el=id=>document.getElementById(id);
const motion=new URLSearchParams(location.search).get('motion')||'idle',clip=tracks[motion];
const title={idle:'待机',walk:'行走',run:'跑步'}[motion];
el('motionName').textContent=title;el('clipName').textContent=clip.name;
document.title=document.querySelector('h1').textContent='忍者舞装 · '+title;
if(motion!=='idle')document.querySelector('header a').hash='ninja/'+motion;
function overlay(ctx,world){
 const at=i=>screen(point(world[i],0,0));
 ctx.save();ctx.lineWidth=2;
 for(const [color,chain] of [['#156cee',[6,7,8,10]],['#156cee',[22,23,24,25]],['#ed3973',[15,16,17,19]],['#ed3973',[26,27,28,29]],['#0ba284',[4,5,30]],['#bd7a04',[36,37,38]]]){
   ctx.strokeStyle=color;ctx.fillStyle='#fff';ctx.beginPath();
   chain.forEach((id,i)=>i?ctx.lineTo(...at(id)):ctx.moveTo(...at(id)));ctx.stroke();
   for(const id of chain){ctx.beginPath();ctx.arc(...at(id),3,0,Math.PI*2);ctx.fill();ctx.stroke()}
 }
 for(const {id,parent,side} of ankles05){
   const a=at(id),b=screen(point(world[id],side==='left'?.59:.72,0));
   ctx.strokeStyle='#138d84';ctx.beginPath();ctx.moveTo(...at(parent));ctx.lineTo(...a);ctx.lineTo(...b);ctx.stroke();
   ctx.beginPath();ctx.arc(...a,3.5,0,Math.PI*2);ctx.fill();ctx.stroke();
 }
 ctx.restore();
}
const geometry=Object.fromEntries(Object.entries(meshes).map(([k,m])=>[k,meshData(m,textures[m.texture])]));
async function init(){
 if(self!==top)document.querySelector('header').style.display='none';
 let intervals=[];
 const band=new Image();band.src='ninja-band.png';await band.decode();
"""+js[js.index(' const atlas='):js.index('  const f=frame(t)')]+"""
  const f=drawables(rig,stockPose(rig,clip,t),geometry);
  for(const ctx of [left,right])ctx.clearRect(0,0,W,H);
  renderer.paint(f);right.drawImage(off,0,0,W,H);
  const tones={35:1,14:2,20:3};
  const pieces=f.pieces.filter(o=>![11,34].includes(o.part.node)&&(el('cloth').checked||!tones[o.part.node])).map(o=>({...o,tone:tones[o.part.node]||0}));
  renderer.paint({pieces});left.drawImage(off,0,0,W,H);
  if(el('band').checked){
   const h=f.world[30],pos=screen(point(h,(841.5-583-429/2)/100,(1024-262-617-200)/100));
   left.save();left.translate(...pos);left.rotate(-Math.atan2(h[1],h[0]));left.imageSmoothingQuality='high';left.drawImage(band,-72,-34,122,41);left.restore();
  }
  if(el('bones').checked)for(const ctx of [left,right])overlay(ctx,f.world);
"""+js[js.index("  el('timeline').value="):js.index(" for(const id of ['bones'")]+"""
 for(const id of ['band','cloth','bones'])el(id).onchange=draw;
"""+js[js.index(' function tick'):]
js=js.replace("el('pace').textContent","document.body.dataset.pace")
feet=(p/'feet05.js').read_text('utf8')+'\n'
if not sharingan_only and not amaterasu_only:
    Path('outputs/ninja-05.html').write_text(html+'<script>'+base+'const source='+json.dumps(data,separators=(',',':'))+';'+js.replace('function overlay',feet+'function overlay')+'</script>', 'utf8')
from gi05 import build_gi, gi_renderer
if not sharingan_only and not amaterasu_only:
    build_gi(p,html,stock_renderer,data,js,feet)

import base64
def build_spirit(page,code,compact):
    from spartan_art import stage_opponent
    import hashlib,re
    read=lambda name:(p/name).read_text('utf8')
    page=page.split('<nav>')[0].replace('忍者舞装 · 05 号待机','气功舞装 · 元气弹').replace('三重罗生门','元气弹').replace('#ninja/rashomon','#goku/spirit').replace('max=149','max=383')
    page=page[:page.index('<article><a id="full"')]+'''<article><a id="full" target="_blank"><span id="num"></span> · 超音速战士 2</a>
    <img id="ref" style="display:block;background:#508f77;object-fit:contain;width:100%;aspect-ratio:52/37;margin:10px 0"></article>'''+page[page.index('</section>'):]
    page+='''<style>#marks{display:flex;gap:4px}button[aria-pressed=true]{background:#edb37c;color:#161719}nav{gap:7px;font-size:13px}nav button{padding:5px 7px}</style>
    <nav><div id="marks"></div><button id="contact">投出</button><button id="touch">贴地</button><button id="rise">命中</button><button id="peak">爆发</button><button id="wake">余波</button>
    <label><input id="guide" type=checkbox checked>线稿</label><label><input id="bones" type=checkbox>骨骼</label>
    <label><input id="fx" type=checkbox checked>特效</label><label><input type=checkbox id=compare>特效对照</label><label><input type=checkbox id=oblique>斜视</label></nav>
    <style>#duo{display:grid;gap:8px}#duo.pair{grid-template-columns:1fr 1fr}#duo>*{width:100%;min-width:0}#duo video{display:block;width:100%;aspect-ratio:12/5;object-fit:contain;background:#101316}#fxStamp{font-variant-numeric:tabular-nums}nav{flex-wrap:nowrap;white-space:nowrap;overflow:auto}</style>
    <div id="duo"><canvas id="stage" width="1920" height="800"></canvas><div id="prior" hidden><video muted playsinline preload="auto" id="oldFx" data-src="spirit-05-vfx-source.mp4"></video><select id="fxRef" aria-label="特效参考"><option>龙珠Z · 下压与白闪</option><option>上版录像 · 非参考</option><option selected>斗士Z · 巨型元气弹 LV3</option></select> <a id="fxStamp" target="_blank"></a></div></div>
    <style>
    #versions{margin:16px 0;border-top:1px solid #414747;padding-top:10px;font-variant-numeric:tabular-nums}
    #versions header{gap:8px;margin-bottom:8px}#versions header strong{margin-right:auto}
    #versionPair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
    #versionPair figure{margin:0}#versionPair figcaption{display:flex;justify-content:space-between;white-space:nowrap;font-size:13px;margin-bottom:5px}
    #versionPair canvas,#versionPair video{display:block;width:100%;height:auto;aspect-ratio:12/5;margin:0;background:#0e1011}
    #versionPair video{object-fit:contain}#versions small{display:block;margin:6px 0;color:#aec0c0}
    </style>
    <div id="versions">
    <header><strong>实机参考对照</strong><select id="syncMode" aria-label="参考同步方式"><option>按演出阶段对齐</option><option>按原始时间</option></select><a href="dbfz-entire-lv3.mp4" target="_blank">实机原片</a></header>
    <div id="versionPair">
    <figure><figcaption>新版 · 实时舞台<output id="liveTime"></output></figcaption><canvas id="liveCopy" width="1920" height="800"></canvas></figure>
    <figure><figcaption>斗士Z · LV3 实机<output id="legacyTime">载入中</output></figcaption><video muted playsinline preload="auto" id="legacy"></video></figure>
    </div>
    <small id="syncNote"></small></div>
    <small>05_03_PF · 05_Idle_ANIM 接自编骨骼动作。<a href="https://spritedatabase.net/file/17538" target="_blank">Grim 原图集</a> 只提供四个姿势，前送与回待机为补间。<a href="goku-spirit-review.html" target="_blank">旧平涂版</a></small></main>'''
    init=code.split(' let running=true')[0].split('const [art,refs]')[0]
    init=init.replace("querySelectorAll('canvas')","querySelectorAll('article canvas')")
    init=gi_renderer(init[:init.index(' const band=')]+init[init.index(' const atlas='):])
    playback=read('rashomon-player.js').split(' function play(on)')[1].replace("el('study').onchange=","")
    playback=playback.replace("t+=Math.max(0,now-previous)*Number(el('rate').value)/1000;",
                              "t=nextSpiritTime(Math.max(0,now-previous)*Number(el('rate').value)/1000);")
    legs=read('amaterasu.js')
    shared=['const source='+compact(data)+';',js.split('const motion=')[0],feet.replace('bindAnkles05();','bindAnkles05(true);'),legs[legs.index('function kneePin'):legs.index('function ninjaCast')],
           read('clone-pose.js').split('function clonePose')[0], 'const sealMarks={samples:[]};',read('seal-lines.js'),read('spirit-pose.js'),
           read('gi05.js'),stage_opponent(p),read('arena-break.js'),read('tournament.js'),init,read('actor05.js')]
    logic=shared+[read('spirit-study.js'),read('spirit-player.js'),' function play(on)'+playback]
    # Import the maintained arena implementation at build time. The original
    # study remains standalone. Fail loudly if an adapter hook goes stale.
    library=Path('vfx-web/outputs/dragon-vfx')
    def module(name):
        return (library/name).read_text('utf8')+'\n'
    arena=module('spirit.js')
    for src,dst in [
        ('createHoming(launchPoint(scene.casterX,scene.ground))',
         'createHoming(launchPoint(scene.casterX,scene.ground),scene.flight)'),
        ('layout:animeLayout,timeline:animeTimeline,createHoming,',
         '''layout:animeLayout,timeline:animeTimeline,createHoming,
            buildFlight(gl,program){
              // Court debris follows the target. The source's rolling dust
              // trail belongs to a different path in the standalone study.
              const flow=worldFlow(gl,program,true);
              return stage=>flow(stage.clock,stage);
            },'''),
    ]:
        if arena.count(src)!=1: raise ValueError('Spirit API changed: '+src)
        arena=arena.replace(src,dst)
    fx=arena+read('spirit-field.js')+'\n'+read('spirit-burst.js')+'\n'
    import shutil
    shutil.copyfile(library/'spirit-anime-arena.mp4','outputs/spirit-05-vfx-source.mp4')
    for clip in ['dbfz-entire-lv3.mp4','dbz-buu-spirit-phase-comparison.mp4']:
        shutil.copyfile(library/'reference/spirit/clips'/clip,Path('outputs')/clip)
    runtime=stock_renderer.replace('local = matrix(p.p, p.r, p.s)','local = p.sealLocal || matrix(p.p, p.r, p.s)')
    assert 'p.sealLocal' in runtime
    out=Path('outputs/spirit-05.html')
    out.write_text(page+'<script>'+read('three-bundle.js').replace('</script',r'<\/script')+'</script><script>'+fx+runtime+'\n'.join(logic)+'</script>','utf8')
    hub=out.with_name('character-action-preview.html')
    rev=hashlib.sha256(out.read_bytes()).hexdigest()[:12]
    hub.write_text(re.sub(r"spirit-05\.html(?:\?rev=[\da-f]+)?(?=')",out.name+'?rev='+rev,hub.read_text('utf8')),'utf8')
    from wave_build import build_wave
    build_wave(p,page,runtime,shared,hub)
    from kaioken_build import build_kaioken
    build_kaioken(p,page,runtime,shared,hub,library)

def build_clone(page,code,player,compact):
    from spartan_art import stage_opponent
    root=Path('vfx-web/outputs/remaining')
    page=page.replace('忍者舞装 · 05 号待机','影分身').replace('三重罗生门','影分身').replace('#ninja/rashomon','#ninja/clone').replace('max=149','max=161').replace('>按地<','>出烟<').replace('>三门成阵<','>双分身<')
    page=page[:page.index('<article><a id="full"')]+'''<article class="candidate"><a href="https://www.youtube.com/watch?v=oznytmLFpYw&amp;t=79s" target="_blank" rel="noopener">结印参考 · 激斗忍者大战 3</a>
    <div class="ref-player"><iframe id="sealVideo" title="影分身结印实机参考" allowfullscreen referrerpolicy="strict-origin-when-cross-origin" src="https://www.youtube.com/embed/oznytmLFpYw?start=79&amp;end=81&amp;mute=1&amp;playsinline=1&amp;enablejsapi=1"></iframe></div>
    </article>'''+page[page.index('</section>'):]
    page=page.replace('<label><input type=checkbox id=study>原帧姿态线</label>','<button id="formation">侧看站位</button>')
    page=page.replace('<button id=contact>出烟</button>', '<div style="display:flex;gap:5px"><button style="flex:1" id="seal">结印</button><button style="flex:1" id=contact>出烟</button></div>')
    page=page.split('</nav>')[0]+'''<select id="loss" aria-label="分身承伤演示"><option value="0">仅召唤</option><option value="1">承伤 1 点</option><option value="2">承伤 2 点</option></select>
    <select id="arena" aria-label="场景"><option value="court">武道会 · 正对门楼</option><option value="stands">武道会 · 看台近景</option><option value="wide">武道会 · 门楼全景</option><option value="hall">武道会 · 3D 空场近景</option><option value="pit">武道会 · 俯看破坏</option></select></nav>
    <style>.ref-player{aspect-ratio:104/74;margin:10px 0;background:#080a0a;border-radius:4px;overflow:hidden}.ref-player iframe{width:100%;height:100%;border:0}.candidate{overflow:hidden;text-overflow:ellipsis}</style>
    <style>nav{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:5px}nav select,nav button{min-width:0;padding:5px 2px}nav label{justify-content:center}#stage{aspect-ratio:12/5;touch-action:pan-y;cursor:grab}#stage:active{cursor:grabbing}.orbit{display:flex;align-items:center;gap:10px;white-space:nowrap;margin:6px 0;font-size:13px}.orbit input{flex:1;min-width:0;margin:0}.orbit button{padding:3px 10px}.orbit output{min-width:4ch;text-align:right}</style>
    <canvas id=stage width=1920 height=800></canvas>
    <div class="orbit fracture"><button id="shatter">破坏台面</button><input type="range" min="0" max="100" step="1" value="0" aria-label="场地破坏进度"><output style="min-width:5em;font-variant-numeric:tabular-nums">0.00 s</output><button>复原</button></div>
    <div class=orbit><label id=cameraLabel for=yaw>环绕视角</label><input type=range id=yaw min=-180 max=180 step=1 value=0><output id=degrees>0°</output><button id=home>主视角</button><button id=theater>放大舞台</button><button id=saveStage>全幅预览</button></div>
    <small>忍者 05_03_PF · 结印改编后回到 05_Idle_ANIM　/　斯巴达 28_02_PF · 28_Idle_ANIM。右栏实机参考独立播放 1:19–1:21。</small></main>'''
    page=page.replace('</section>','''</section>
    <style>
    .sealbar{display:flex;align-items:center;gap:6px;overflow:auto;white-space:nowrap;font-size:13px}
    .sealbar button,.sealbar select{padding:5px 8px}
    .sealbar #sealKeys{display:flex;gap:4px}
    #sealKeys [aria-pressed=true]{color:#231e19;background:#edb37c;border-color:#edb37c}
    #sealStamp{margin-left:auto;color:#edbb87;font-variant-numeric:tabular-nums}
    #label{display:block;line-height:normal;overflow:hidden;text-overflow:ellipsis}
    </style>
    <div class="sealbar"><select id="guide" aria-label="结印对照"><option value="pair">线稿与舞装</option><option value="raw">原比例线稿</option><option value="target">火柴人线稿</option><option value="rig">舞装</option></select>
    <div id="sealKeys"></div><span id="sealStamp"></span></div>''')
    assert 'id="seal"' in page
    playback=(p/'rashomon-player.js').read_text('utf8')
    code=code.replace('const [art,refs]=await Promise.all([decode(encoded),decode(shots.map(s=>s.image))]);','').replace('const [left,right]','const [left]')
    code=code.replace('let running=true','const [court,opponent]=await Promise.all([makeTournament(),prepareOpponent()]),duration=2.7,landmarks=[.84,1.45];let running=true')
    code+=(p/'clone-player.js').read_text('utf8').replace('/*COSTUME*/',player)+playback[playback.index(" function play(on)"):].replace("el('study').onchange=","")
    constants='const source='+compact(data)+';'
    legs=(p/'amaterasu.js').read_text('utf8')
    knees=legs[legs.index('function kneePin'):legs.index('function ninjaCast')]
    study='const sealMarks='+compact(json.loads((p/'seal-marks.json').read_text('utf8')))+';\n'+(p/'seal-lines.js').read_text('utf8')+'\n'
    code=constants+js.split('const motion=')[0]+feet+knees+study+(p/'clone-pose.js').read_text('utf8')+stage_opponent(p)+(p/'arena-break.js').read_text('utf8')+(p/'tournament.js').read_text('utf8')+code
    lib=(p/'three-bundle.js').read_text('utf8').replace('</script',r'<\/script')
    import hashlib, re
    preview=Path('outputs/ninja-clone.html')
    clone_base=base.replace('local = matrix(p.p, p.r, p.s)','local = p.sealLocal || matrix(p.p, p.r, p.s)')
    assert 'p.sealLocal' in clone_base
    preview.write_text(page+'<script>'+lib+'</script><script>'+(root/'substitution.js').read_text('utf8')+'</script><script>'+clone_base+code+'</script>','utf8')
    # Reload the embedded player when its bundled scene or rig changes.
    hub=preview.with_name('character-action-preview.html')
    if hub.exists():
        rev=hashlib.sha256(preview.read_bytes()).hexdigest()[:12]
        original=hub.read_text('utf8')
        updated=re.sub(r"ninja-clone\.html(?:\?rev=[\da-f]+)?(?=')",preview.name+'?rev='+rev,original)
        if updated!=original:
            hub.write_text(updated,'utf8')

def build_copy(page,code,player,compact):
    root=p/'sharingan-inputs'
    def img(path):
        return 'data:image/'+path.split('.')[-1]+';base64,'+base64.b64encode((root/path).read_bytes()).decode()
    art=dict(stage=img('stage.webp'),eye=img('art/sharingan/cinematic-v2/frame-005.png'),iris=img('art/sharingan/iris.png'))
    ref=json.loads((root/'sharingan-reference/un2/source.json').read_text('utf8'))
    anchors=[(60,0),(66,.25),(70,.40),(72,.48),(78,.68),(89,.95),(92,1.08),(96,1.18),(110,1.46),(118,1.61),(122,1.685),(132,1.89)]
    shots=[]
    for (a,x),(b,y) in zip(anchors,anchors[1:]):
        for n in range(a,b):
            src=ref['frames'][n-1]
            shots.append(dict(local=x+(n-a)*(y-x)/(b-a),frame=n,time=src['time'],image=img('sharingan-reference/'+src['file'])))
    shots.extend(dict(bo=i,local=t,image=img(f'anime-refs/Bo-frame-{i}.webp')) for i,t in enumerate([1.89,2.080,2.145,2.365]))
    guides=json.loads((p/'copy-bo-study.json').read_text('utf-8-sig'))
    page=page.replace('忍者舞装 · 05 号待机','写轮眼').replace('三重罗生门','写轮眼').replace('#ninja/rashomon','#ninja/sharingan').replace('max=149','max=191').replace('>按地<','>开眼<').replace('>三门成阵<','>瞳纹<').replace('原帧姿态线','波 · 姿态线').replace('门阵 V8 · 三次召唤合为一次','121 · 复制当前行动 · 113 波').replace('https://www.bilibili.com/video/BV1NUDmYVE1P/?t=1',ref['sourcePage']).replace('手游原片','开眼原片').replace('</nav>','<button id=shotGo>同步出手</button></nav>')
    material=(p/'sharingan-material.js').read_text('utf8')
    material=material.replace("if(new URLSearchParams(location.search).get('id')!=='121')return;","")
    optical=(p/'sharingan.js').read_text('utf8')
    fx=material+'\n'+(p/'ki-blast-fx.js').read_text('utf8')
    fx+='\nwindow.prepareInsert=images=>{const optical=window.makeSharinganMaterial(images.iris);'+optical[optical.index('  const hidden'):optical.index('  let optical;')]+optical[optical.index('  function eyeView'):optical.index('  window.sharinganFX')]+'window.eyeInsert=activationInsert;};'
    leg=(p/'amaterasu.js').read_text('utf8')
    leg=leg[leg.index('function castGeometry'):leg.index('function ninjaCast')]
    playback=(p/'rashomon-player.js').read_text('utf8')
    code=code.replace('let running=true','window.prepareInsert(art);const boGeometry=castGeometry(geometry),palm=releasePoint(boGeometry),duration=3.2,landmarks=[.68,1.46],referenceAt=t=>t;let running=true')
    code+=(p/'copy-player.js').read_text('utf8').replace('/*COSTUME*/',player)+playback[playback.index(" el('full').onclick"):]
    constants='const source='+compact(data)+',encoded='+compact(art)+',shots='+compact(shots)+',guides='+compact(guides)+';'
    code=constants+js.split('const motion=')[0]+feet+leg+(p/'copy-bo.js').read_text('utf8')+code
    Path('outputs/ninja-sharingan.html').write_text(page+'<script>'+fx+'</script><script>'+base+code+'</script>','utf8')

def build_substitution(page,code,player,compact):
    root=Path('vfx-web/outputs/remaining')
    def image(path):
        return 'data:image/'+path.split('.')[-1]+';base64,'+base64.b64encode((root/path).read_bytes()).decode()
    art={k:image(k+'.webp') for k in ['stage','idle','attack']}
    art.update({'112':image('anime-refs/112-strip.png'),'fx-hit':image('warrior-refs/fx-hit.webp'),'sub-log':image('art/sub-log.webp')})
    shots=[dict(frame=i,local=i/30,image=image(f'substitution-reference/mobile-{i:02d}.webp')) for i in range(22)]
    page=page.replace('忍者舞装 · 05 号待机','替身术').replace('三重罗生门','替身术').replace('#ninja/rashomon','#ninja/substitution').replace('max=149','max=131').replace('>按地<','>替身受击<').replace('>三门成阵<','>原位恢复<').replace('<label><input type=checkbox id=study>原帧姿态线</label>','').replace('门阵 V8 · 三次召唤合为一次','110 · 05_Idle_ANIM · 原包待机循环').replace('BV1NUDmYVE1P/?t=1','BV1NE411f7LX/?t=247.5')
    page=page.replace('</small>','　/　<a target="_blank" href="https://tenor.com/view/kawarimi-no-jutsu-gif-25730219">白烟参考</a></small>')
    # Reuse the preview project's 110 scene, retaining only its dependencies.
    anime=(root/'anime.js').read_text('utf8')
    # Import the shared effect drawing helpers only. The duel owns the
    # skill's timing and positions (110 is evasion without a side change).
    helpers=anime[anime.index('  const clamp ='):anime.index('    if(id==="110"){')]
    fx=(root/'substitution.js').read_text('utf8')+'\n'+helpers+(p/'substitution-scene.js').read_text('utf8')
    playback=(p/'rashomon-player.js').read_text('utf8').replace("el('study').onchange=","")
    code=code.replace('let running=true','const duration=2.2,landmarks=[.95,1.55],referenceAt=t=>Math.max(0,t-.336);let running=true').replace(' function draw(){',' const strips=art;\n'+fx+'\n function draw(){')
    code+=(p/'substitution-player.js').read_text('utf8').replace('/*COSTUME*/',player)+playback[playback.index(" el('full').onclick"):]
    constants='const source='+compact(data)+',encoded='+compact(art)+',shots='+compact(shots)+';'
    code=constants+js.split('const motion=')[0]+feet+code
    Path('outputs/ninja-substitution.html').write_text(page+'<script>'+base+code+'</script>','utf8')


def build_summon(eye=False):
    v8=Path('vfx-web/outputs/rashomon-v8.html').read_text('utf8')
    def load(name):
        return json.JSONDecoder().raw_decode(v8.split('const '+name+' = ',1)[1])[0]
    def compact(obj):
        return json.dumps(obj,separators=(',',':'),ensure_ascii=False)
    fx=v8.split('<script>const WIDTH = 960;',1)[1].split('</script>')[0]
    fx='const WIDTH = 960;'+fx.replace('if (actorVisible) actor(ctx, images, t, redrawn);','if(actorVisible) settings.drawCaster(ctx);')
    art={k:v for k,v in load('encoded').items() if k.startswith(('gate-v7-','puff-','project-dust','stage-tournament-classic-perspective'))}
    shots=load('selected')
    guides=json.loads((p/'rashomon-study.json').read_text('utf8'))
    assert [s['frame'] for s in shots[:15]]==list(range(36,51))
    page=html.split('<nav>')[0].replace('05_03 · 原装<span id="motionName"></span>','<a id="full" target="_blank">手游原帧</a>　<span id="shot"></span>').replace('max=59','max=149').replace('#ninja/costume','#ninja/rashomon').replace('忍者舞装 · 待机','三重罗生门')
    page+="""
    <style>
    article{white-space:nowrap;font-variant-numeric:tabular-nums}
    @media(max-width:550px){
      article{font-size:12px}#shot{display:block}#label{display:block;line-height:2.9}
      nav{display:grid;grid-template-columns:1fr 1fr;gap:4px;font-size:12px}
      nav button{padding:4px}
    }
    </style>
    <nav><label><input type=checkbox id=bones>骨骼叠图</label><label><input type=checkbox id=study>原帧姿态线</label>
    <button id=contact>按地</button><button id=rise>三门成阵</button></nav>
    <canvas id=stage width=960 height=400></canvas>
    <small>05_03_PF · 自制骨骼动作　/　门阵 V8 · 三次召唤合为一次　/　<a href="https://www.bilibili.com/video/BV1NUDmYVE1P/?t=1" target="_blank">手游原片</a></small>
    </main>"""
    code=js[js.index('function overlay'):js.index('  const f=drawables')]
    code=code.replace("querySelectorAll('canvas')","querySelectorAll('article canvas')").replace(' let running=true',' const [art,refs]=await Promise.all([decode(encoded),decode(shots.map(s=>s.image))]);let running=true')
    player=js[js.index('  const tones='):js.index("  if(el('bones')")].replace("el('cloth').checked","true").replace("if(el('band').checked)","")
    if not eye:
        build_substitution(page,code,player,compact)
        build_copy(page,code,player,compact)
        build_clone(page,code,player,compact)
        build_spirit(page,code,compact)
    if eye:
        import base64,subprocess
        root=Path('vfx-web/outputs')
        refs=root/'amaterasu/reference'
        info=next(v for v in json.loads((refs/'sources.json').read_text('utf8')) if v['id']=='cast')
        # Read each original GIF exposure at source resolution with no resampling.
        raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(refs/'cast.gif'),'-fps_mode','passthrough','-c:v','png','-f','image2pipe','-'])
        end=b'IEND\xaeB`\x82'
        frames=raw.split(end)[:-1]
        assert len(frames)==len(info['frameDurationsMs'])
        shots=[]
        clock=0
        for i,(frame,ms) in enumerate(zip(frames,info['frameDurationsMs'])):
            shots.append(dict(frame=i,local=clock/1000,image='data:image/png;base64,'+base64.b64encode(frame+end).decode()))
            clock+=ms
        guides=json.loads((p/'amaterasu-study.json').read_text('utf8'))
        actors=json.JSONDecoder().raw_decode((root/'dragon-vfx/data.js').read_text('utf8').split('=',1)[1])[0]['actors']
        art={k:actors[k] for k in ['stage','target-idle','target-hurt']}
        art['eye']='data:image/png;base64,'+base64.b64encode((p/'eye-input.png').read_bytes()).decode()
        fx='\n'.join((root/(k+'.js')).read_text('utf8') for k in ['dragon-vfx/kame-source-meshes','dragon-vfx/kame-volume','dragon-vfx/arena-stage','amaterasu/model','amaterasu/volume-noise','amaterasu/effect-volume'])
        page=page.replace('三重罗生门','天照').replace('#ninja/rashomon','#ninja/amaterasu').replace('max=149','max=299').replace('>按地<','>抬手<').replace('>三门成阵<','>黑炎起燃<').replace('门阵 V8 · 三次召唤合为一次','天照 111 · 目标处黑炎').replace('https://www.bilibili.com/video/BV1NUDmYVE1P/?t=1',info['source'])
        page=page.replace('</nav>', '<button id=compare12>原帧 #12</button><label><input id=whole type=checkbox checked>全幅参考</label></nav>')
        fire=(root/'amaterasu/effect.js').read_text('utf8')
        def inject(token, replacement):
            nonlocal fire
            assert fire.count(token)==1,token
            fire=fire.replace(token,replacement)
        inject('function build(gl,program,sample,targetAt)', 'function build(gl,program,sample,targetAt,useColumn)')
        inject('t=>controller.track.at(t)),true)', 't=>controller.track.at(t),controller.useColumn),true)')
        inject('const blank=gl.createVertexArray(),programs=[volume,', (p/'black-column.js').read_text('utf8')+'\nconst blank=gl.createVertexArray(),programs=[column,volume,')
        inject('use(volume,stage,s);', 'if(useColumn()){gl.disable(gl.CULL_FACE);use(column,stage,s);gl.drawArraysInstanced(gl.TRIANGLES,0,6,8);}else{use(volume,stage,s);')
        inject('28*12*6,48);','28*12*6,48);}')
        inject('use(slash,stage,s);','if(!useColumn())use(slash,stage,s);if(!useColumn())')
        fx+='\n'+fire+'\n'+(p/'eye-field.js').read_text('utf8')+'\nwindow.eyeField=eyeField;'
        page=page.replace('天照 111 · 目标处黑炎','天照 111 · 手游短按版与原贴身版').replace('>黑炎起燃<','>爆燃<').replace('>原帧 #12<','>眼纹 #12<')
        page=page.replace('</nav>', '''</nav><nav><select aria-label="天照版本" id="take"><option value="mobile">手游短按版</option><option value="prior">旧版 · 贴身黑炎</option></select><button id="burn">持续黑炎</button><button id="save">保存全幅</button></nav><style>nav{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px}nav :is(button,select){min-width:0;font-size:13px;padding:5px}nav label{font-size:13px}@media(max-width:420px){nav{grid-template-columns:repeat(2,minmax(0,1fr))}}</style>''')
        page=page.replace('<option value="mobile">手游短按版','<option value="rev">天照重制版</option><option value="mobile">上版 · 手游短按').replace('手游短按版与原贴身版','短按 · 骨骼与实时特效').replace('<button id="save">','<button id="fade">收束 #41</button><button id="save">')
        page=page.replace('</main>','<style>nav+nav{grid-template-columns:1.5fr 1fr 1fr 1fr} @media(max-width:480px){nav+nav{grid-template-columns:1fr 1fr}}</style></main>')
        page=page.replace('<option value="rev">天照重制版','<option value="v3">天照重制版 V3</option><option value="v2">重制版 V2</option><option value="rev">重制版 V1')
        page=page.replace('<button id=contact>抬手</button>', '<label><input type=checkbox id=plan checked>姿态线稿</label><button id=contact>抬手</button>').replace('nav+nav{grid-template-columns:1.5fr','nav:first-of-type{grid-template-columns:repeat(4,minmax(0,1fr))}nav+nav{grid-template-columns:1.5fr')
        page=page.replace('<option value="v3">天照重制版 V3','<option value="v7">黑炎柱 V7</option><option value="v6">双膝定向 V6</option><option value="v5">重心转移 V5</option><option value="v4">独立脚踝 V4</option><option value="v3">重制版 V3').replace('05_03_PF · 自制骨骼动作','05_03_PF + 双脚踝 · 自制骨骼动作')
        code=code.replace('let running=true','const effect=await makeFire(art);let running=true')
    skill='amaterasu' if eye else 'rashomon'
    playback=(p/'rashomon-player.js').read_text('utf8')
    if eye:
        playback=(p/'amaterasu-player.js').read_text('utf8')+playback[playback.index(" el('full').onclick"):]
    config='const duration=5,landmarks=[.46,1.19],referenceAt=sourceTime;' if eye else 'const duration=2.5,landmarks=[.211,.667],referenceAt=t=>t;'
    code=code.replace('let running=true',config+'let running=true')
    code+="""
  const f=drawables(rig,CAST(t),geometry);
  left.clearRect(0,0,W,H);
    """.replace('CAST(t)',"(['rev','v2','v3','v4','v5','v6','v7'].includes(el('take').value)?ninjaCast(t,el('take').value!=='rev',['v3','v4','v5','v6','v7'].includes(el('take').value),['v4','v5','v6','v7'].includes(el('take').value),['v5','v6','v7'].includes(el('take').value),['v6','v7'].includes(el('take').value)):eyeCast(el('take').value==='prior'?t:poseTime(t)))" if eye else 'summon(t)')+player+playback
    if eye:
        code=code.replace('async function init(){',"const v6Geometry=castGeometry(geometry);\nasync function init(){").replace(',geometry);\n  left.clearRect',",['v6','v7'].includes(el('take').value)?v6Geometry:geometry);\n  left.clearRect")
    constants='const source='+compact(data)+',encoded='+compact(art)+',shots='+compact(shots)+',guides='+compact(guides)+';'
    code=constants+js.split('const motion=')[0]+(p/'feet05.js').read_text('utf8')+'\n'+(p/(skill+'.js')).read_text('utf8')+code
    result=page+'<script>(()=>{'+fx+'})();</script><script>'+base+code+'</script>'
    Path('outputs/ninja-'+skill+'.html').write_text(result,'utf8')

def build_sharingan_only():
    def compact(obj):
        return json.dumps(obj,separators=(',',':'),ensure_ascii=False)
    page=html.split('<nav>')[0].replace('05_03 · 原装<span id="motionName"></span>','<a id="full" target="_blank">手游原帧</a>　<span id="shot"></span>').replace('max=59','max=149').replace('#ninja/costume','#ninja/rashomon').replace('忍者舞装 · 待机','三重罗生门')
    page+="""
    <style>
    article{white-space:nowrap;font-variant-numeric:tabular-nums}
    @media(max-width:550px){
      article{font-size:12px}#shot{display:block}#label{display:block;line-height:2.9}
      nav{display:grid;grid-template-columns:1fr 1fr;gap:4px;font-size:12px}
      nav button{padding:4px}
    }
    </style>
    <nav><label><input type=checkbox id=bones>骨骼叠图</label><label><input type=checkbox id=study>原帧姿态线</label>
    <button id=contact>按地</button><button id=rise>三门成阵</button></nav>
    <canvas id=stage width=960 height=400></canvas>
    <small>05_03_PF · 自制骨骼动作　/　门阵 V8 · 三次召唤合为一次　/　<a href="https://www.bilibili.com/video/BV1NUDmYVE1P/?t=1" target="_blank">手游原片</a></small>
    </main>"""
    code=js[js.index('function overlay'):js.index('  const f=drawables')]
    code=code.replace("querySelectorAll('canvas')","querySelectorAll('article canvas')").replace(' let running=true',' const [art,refs]=await Promise.all([decode(encoded),decode(shots.map(s=>s.image))]);let running=true')
    player=js[js.index('  const tones='):js.index("  if(el('bones')")].replace("el('cloth').checked","true").replace("if(el('band').checked)","")
    build_copy(page,code,player,compact)

if amaterasu_only:
    build_summon(True)
elif sharingan_only:
    build_sharingan_only()
else:
    if (p/'rashomon-player.js').exists():build_summon()
    if (p/'amaterasu-player.js').exists():build_summon(True)


