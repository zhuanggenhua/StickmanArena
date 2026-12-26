"""011: source-held digging poses and original shovel/floor/dust pixels."""
import hashlib, json, shutil
from web_pose_adapter import Adapter, ROOT, POINTS

ART = ROOT / 'tools/animation/vfx-web/outputs/remaining/art'
REFS = ART.parent / 'warrior-refs'
OUT = ROOT / 'assets/presentation/fx/dig-web'
OUT.mkdir(parents=True, exist_ok=True)
cels = ['dig' if t > .30 and t < 1.7 else 'dig-recover' if 1.7 <= t < 2.48 else 'idle' for t in [i / 60 for i in range(241)]]
for outfit in ['spartan', 'ninja']:
    Adapter(outfit).save(ROOT / f'assets/rigs/{outfit}_dig.json', cels, 'remaining/warrior.js 011 original held poses and art/poses.json')
sources = {}
for src in [ART/'dig.webp', ART/'dig-recover.webp', REFS/'floor-pit.webp', REFS/'fx-dust.webp']:
    shutil.copyfile(src, OUT/src.name)
    sources[src.relative_to(ROOT).as_posix()] = hashlib.sha256(src.read_bytes()).hexdigest()
for src in [ART/'poses.json', ART.parent/'warrior.js']:
    sources[src.relative_to(ROOT).as_posix()] = hashlib.sha256(src.read_bytes()).hexdigest()
(OUT/'source.json').write_text(json.dumps({'id':'011','duration':4,'rate':60,'sources':sources,'posePoints':{k:POINTS[k] for k in set(cels)},'dust':{'count':25,'columns':8,'rows':4,'cell':[176,80],'origin':[88,60]},'scope':'Original candidate poses, shovel, pit, two dust bursts; no invented enemy attack'}), 'utf8')
print('DIG_SOURCE_OK both native topologies; 241 original held samples each')
