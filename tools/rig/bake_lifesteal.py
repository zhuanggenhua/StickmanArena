"""022 original held source poses; recovery is driven by actual later hits."""
import hashlib,json,shutil
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/lifesteal-web';OUT.mkdir(parents=True,exist_ok=True)
def ramp(t,a,b):
 u=max(0,min(1,(t-a)/(b-a)));return u*u*(3-2*u)
def cel(t):
 if not .30<t<2.48:return 'idle'
 if t<1:return 'windup'
 dash=ramp(t,1,1.54)*(1-ramp(t,2.05,2.65))
 return ('run-a' if int(t*12)%2 else 'run-b') if dash<.93 else 'strike'
cels=[cel(i/60) for i in range(241)]
for outfit in ['spartan','ninja']:
 Adapter(outfit).save(ROOT/f'assets/rigs/{outfit}_lifesteal.json',cels,'remaining/warrior.js 022 original held cels; buff round has no attack event')
sources={}
for name in ['aura','dust','slash']:
 p=ROOT/f'tools/animation/vfx-web/outputs/remaining/warrior-refs/fx-{name}.webp'
 shutil.copyfile(p,OUT/p.name);sources[p.relative_to(ROOT).as_posix()]=hashlib.sha256(p.read_bytes()).hexdigest()
for rel in ['tools/animation/vfx-web/outputs/remaining/warrior.js','tools/animation/vfx-web/outputs/remaining/art/poses.json']:
 sources[rel]=hashlib.sha256((ROOT/rel).read_bytes()).hexdigest()
(OUT/'source.json').write_text(json.dumps({'id':'022','duration':4,'sourceCels':cels,'posePoints':{k:POINTS[k] for k in set(cels)},'sources':sources,'scope':'Original self windup/approach/strike/return flourish and aura. No fictional hit, recoil or recovery in the equipment round; original hearts follow actual later melee recovery.'}),'utf8')
print('LIFESTEAL_SOURCE_OK both original rigs; original poses and three layers')
