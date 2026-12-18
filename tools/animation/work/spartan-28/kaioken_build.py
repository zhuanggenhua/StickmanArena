"""Publish the 130 preview with the same 05 rig, 28 opponent and archived Kaioken renderer."""
import hashlib
import re
import shutil
from pathlib import Path


def build_kaioken(folder, page, runtime, shared, hub, library):
    read = lambda name: (folder/name).read_text('utf8')
    archive = library.parent/'anime-trio/kaioken'
    for clip in ('game-on','game-hold'):
        shutil.copyfile(archive/'reference'/(clip+'.mp4'),hub.parent/('kaioken-'+clip+'.mp4'))
    # The archive caches a static sprite per texture. Only adapt the cache
    # for this player's moving alpha. Never write to the source library.
    source = (archive/'effect.js').read_text('utf8')
    static = '}else gl.bindTexture(gl.TEXTURE_2D,poses.get(art));'
    if source.count(static)!=1:
        raise ValueError('Recheck Kaioken pose texture cache')
    fx = source.replace(static, '''}else{
        gl.bindTexture(gl.TEXTURE_2D,poses.get(art));
        gl.texSubImage2D(gl.TEXTURE_2D,0,0,0,gl.RGBA,gl.UNSIGNED_BYTE,art);
        gl.generateMipmap(gl.TEXTURE_2D);
      }''')
    page=page.split('<nav>')[0].replace('元气弹','界王拳').replace('#goku/spirit','#goku/kaioken').replace('max=383','max=287')
    page=page[:page.index('<article><a id="full"')]+'''<article><a target="_blank" id="full"><span id="num">载入实机参考</span></a>
    <canvas width="1040" height="740"></canvas></article>'''+page[page.index('</section>'):]
    page+=read('kaioken-ui.html')
    logic=[(library/'kame-volume.js').read_text('utf8'),fx,*shared,
           read('kaioken-study.js'),read('kaioken-field.js'),read('kaioken-player.js')]
    out=hub.parent/'kaioken-05.html'
    out.write_text(page+'<script>'+read('three-bundle.js').replace('</script',r'<\/script')+'</script><script>'+runtime+'\n'.join(logic)+'</script>','utf8')
    rev=hashlib.sha256(out.read_bytes()).hexdigest()[:12]
    text,n=re.subn(r"kaioken-05\.html(?:\?rev=[0-9a-f]+)?(?=')",out.name+'?rev='+rev,hub.read_text('utf8'))
    if n!=1:
        raise ValueError('Check the 130 preview slot')
    hub.write_text(text,'utf8')
