"""One set of costume layers for the 28 preview and the duel stage."""
from pathlib import Path

def layers():
    old=Path('outputs/spartan-rig-preview.html').read_text(encoding='utf8')
    art=old[old.index('function spearArt(ctx)'):old.index('function gripArt(ctx)')]
    art=art[:art.index('function helmetArt')]+art[art.index('function shieldArt'):]
    art=art.replace('ctx.translate(-55,0)','ctx.translate(1,0)').replace('#822b2a','#aa2028')
    start=old.index('function drawingTools(ctx)')
    return old[start:old.index('async function start()',start)]+art

def stage_opponent(folder):
    costume=(folder/'costume.js').read_text('utf8')
    rig=(folder/'rig28.json').read_text('utf8')
    dressing=costume[costume.index('const {rig,tracks'):costume.index('function overlay')]
    dressing=dressing.replace("if(el('helmet').checked)at(", "at(")
    return (folder/'opponent.js').read_text('utf8').replace(
        '/* RIG28 */','const source='+rig+';\n'+layers()+dressing)
