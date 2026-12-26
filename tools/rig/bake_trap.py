"""032 source seal/recover held poses and original floor hatch."""
import hashlib,json,shutil
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/trap-web';OUT.mkdir(parents=True,exist_ok=True)
cels=['seal' if .30<i/60<.8 else 'dig-recover' if .8<=i/60<2.48 else 'idle' for i in range(241)]
for outfit in ['spartan','ninja']:
 Adapter(outfit).save(ROOT/f'assets/rigs/{outfit}_trap.json',cels,'remaining/warrior.js 032 original held cels')
sources={}
for name in ['floor-trap','fx-charge','fx-dust','fx-hit']:
 p=ROOT/f'tools/animation/vfx-web/outputs/remaining/warrior-refs/{name}.webp'
 shutil.copyfile(p,OUT/p.name);sources[p.relative_to(ROOT).as_posix()]=hashlib.sha256(p.read_bytes()).hexdigest()
for rel in ['tools/animation/vfx-web/outputs/remaining/warrior.js','tools/animation/vfx-web/outputs/remaining/art/poses.json']:
 sources[rel]=hashlib.sha256((ROOT/rel).read_bytes()).hexdigest()
(OUT/'source.json').write_text(json.dumps({'id':'032','duration':4,'sourceCels':cels,'posePoints':{k:POINTS[k] for k in set(cels)},'sources':sources,'trapX':84,'hingeX':-56,'width':112,'scope':'Original hatch placement and true ground-melee trigger. The equipment round invents neither an incoming attacker nor energy.'}),'utf8')
print('TRAP_SOURCE_OK two rigs, original hatch/charge/dust/hit, true trigger only')
