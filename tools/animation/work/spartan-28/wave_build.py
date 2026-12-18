import hashlib, re, base64, shutil
from pathlib import Path

def build_wave(folder,page,runtime,shared,hub):
    read=lambda name:(folder/name).read_text('utf8')
    # Preserve the 37 original gameplay frames, not the generated take.
    old=(hub.parent/'goku-flat-idle-preview.html').read_text('utf8')
    raw=re.search(r'id="dbfz-gameplay-video"[^>]*base64,([^"]+)',old)[1]
    (hub.parent/'dbfz-236s.mp4').write_bytes(base64.b64decode(raw))
    page=page[:page.index('<nav>')].replace('元气弹','龟波气功').replace('#goku/spirit','#goku/kamehameha').replace('max=383','max=267')
    page=page[:page.index('<article><a id="full"')]+'''<article><a href="dbfz-236s.mp4" target="_blank" id="num">实机动作</a>
    <canvas width="1040" height="740"></canvas></article>'''+page[page.index('</section>'):]
    page+=read('wave-ui.html')
    library=Path('E:/zhanggenhua/temp/project/xubodang-vfx-web/outputs/dragon-vfx')
    local=hub.parent/'dragon-vfx/local/kame'
    shutil.copytree(library/'local/kame/side-meshes',local/'side-meshes',dirs_exist_ok=True)
    shutil.copyfile(library/'local/kame/kame-source-arena.mp4',local/'kame-source-arena.mp4')
    fx='\n'.join((library/name).read_text('utf8') for name in ('kame-volume.js','kame-source-meshes.js'))
    logic=[fx]+shared+['const hit28='+read('hit28.json')+';',read('wave-study.js'),read('wave-field.js'),read('wave-player.js')]
    out=hub.parent/'wave-05.html'
    out.write_text(page+'<script>'+read('three-bundle.js').replace('</script',r'<\/script')+'</script><script>'+runtime+'\n'.join(logic)+'</script>','utf8')
    rev=hashlib.sha256(out.read_bytes()).hexdigest()[:12]
    entry="kamehameha: { name: '龟波气功', pages: ['wave-05.html?rev="+rev+"'], player: 'gokuIdle', note: '气功舞装 · 原版商业特效 · 下方同步对照 236S 动作。' },"
    text,n=re.subn(r"kamehameha: \{ name: '龟波气功', pages: \['(?:goku-flat-idle-preview|wave-05)\.html[^\n]+",entry,hub.read_text('utf8'))
    if n!=1:raise ValueError('Missing or duplicate 236S player')
    hub.write_text(text,'utf8')
