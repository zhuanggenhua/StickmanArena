"""012 source poses and shared bow pixels. bake_wall.py owns wallbow poses."""
import hashlib,json,shutil
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/crossbow-web'
ART=ROOT/'tools/animation/vfx-web/outputs/remaining/art'
OUT.mkdir(parents=True,exist_ok=True)

def cel(t):
    return 'crossbow-load' if .30<t<1.05 else 'crossbow' if 1.05<=t<1.2 else 'crossbow-empty' if 1.2<=t<2.48 else 'idle'

cels=[cel(tick/60) for tick in range(241)]
for outfit in ['spartan','ninja']:
    path=ROOT/f'assets/rigs/{outfit}_crossbow.json'
    clip=Adapter(outfit).save(path,cels,'current remaining/warrior.js 012 original held cels')
    scale=clip['source_scale']
    clip['muzzles']=[[hand[0]+(334-POINTS[name][6][0])*scale,hand[1]+(191-POINTS[name][6][1])*scale] for name,hand in zip(cels,clip['hands'])]
    path.write_text(json.dumps(clip,separators=(',',':')),'utf8')
    print('CROSSBOW_POSE_OK',outfit,'241 held frames, rigid two-hand grip, native bone lengths and original muzzle')
sources={}
for name in ['crossbow-load','crossbow','crossbow-empty','crossbow-down','crossbow-down-empty']:
    path=ART/(name+'.webp');shutil.copyfile(path,OUT/path.name);sources[path.relative_to(ROOT).as_posix()]=hashlib.sha256(path.read_bytes()).hexdigest()
for name in ['fx-hit.webp','fx-parry.webp','fx-dust.webp','palisade.webp']:
    path=ART.parent/'warrior-refs'/name;shutil.copyfile(path,OUT/name);sources[path.relative_to(ROOT).as_posix()]=hashlib.sha256(path.read_bytes()).hexdigest()
for path in [ART/'poses.json',ART.parent/'warrior.js']:
    sources[path.relative_to(ROOT).as_posix()]=hashlib.sha256(path.read_bytes()).hexdigest()
(OUT/'source.json').write_text(json.dumps({'ids':['012','041'],'sources':sources,'duration':4,'rate':60,'speed':1800,'wallSpeed':1900,'release':1.2,'wallRelease':1.88,'posePoints':{k:v for k,v in POINTS.items() if k.startswith('crossbow') or k in ['idle','dig']}}),'utf8')
