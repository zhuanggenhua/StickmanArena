"""010 source held cels, bottle pixels, original shield and ward atlas."""
import hashlib,json,shutil
from pathlib import Path
from web_pose_adapter import Adapter,ROOT,POINTS

OUT=ROOT/'assets/presentation/fx/potion'
ART=ROOT/'tools/animation/vfx-web/outputs/remaining/art'
OUT.mkdir(parents=True,exist_ok=True)

def cel(t):
    if .6<=t<2.06:
        return 'potion-ready' if t<.8 else 'potion-lift' if t<.96 else 'potion-sip' if t<1.24 else 'potion-sip-low' if t<1.52 else 'potion-lift-empty' if t<1.68 else 'potion-ready-empty' if t<1.88 else 'potion-stow'
    return 'guard' if t>.42 else 'idle'

cels=[cel(tick/60) for tick in range(241)]
for outfit in ['spartan','ninja']:
    adapter=Adapter(outfit)
    adapter.save(ROOT/f'assets/rigs/{outfit}_potion.json',cels,'current remaining/warrior.js 010 and original art/poses.json')
    print('POTION_POSE_OK',outfit,'241 held samples; original bone lengths, actual hand meshes, bottle neck/face contact')
sources={}
for name in sorted(set(cels)):
    if name.startswith('potion') and name!='potion-stow':
        path=ART/(name+'.webp');shutil.copyfile(path,OUT/path.name);sources[path.relative_to(ROOT).as_posix()]=hashlib.sha256(path.read_bytes()).hexdigest()
for src,name in [(ART/'shield.webp','shield.webp'),(ART.parent/'warrior-refs/fx-ward.webp','ward.webp')]:
    shutil.copyfile(src,OUT/name);sources[src.relative_to(ROOT).as_posix()]=hashlib.sha256(src.read_bytes()).hexdigest()
for relative in ['tools/animation/vfx-web/outputs/remaining/warrior.js','tools/animation/vfx-web/outputs/remaining/moves.js','tools/animation/vfx-web/outputs/remaining/art/poses.json','tools/animation/vfx-web/work/remaining/draw_stickman.py']:
    sources[relative]=hashlib.sha256((ROOT/relative).read_bytes()).hexdigest()
data={'id':'010','duration':4,'rate':60,'sources':sources,'sourceCels':cels,'posePoints':{k:POINTS[k] for k in sorted(set(cels))},'ward':{'count':34,'columns':8,'rows':5,'origin':[40,64],'cell':[148,104]},'gain':1.16,'scope':'Existing webpage candidate; original held source poses and bottle/ward/shield pixels; target mesh limb lengths and face contact constrained'}
(OUT/'source.json').write_text(json.dumps(data,separators=(',',':')),'utf8')
