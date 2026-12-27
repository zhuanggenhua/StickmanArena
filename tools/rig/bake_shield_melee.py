"""021/023 share the original held windup/run/shield-impact cel schedule."""
import hashlib,json,shutil
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/shield-melee-web';OUT.mkdir(parents=True,exist_ok=True)
ART=ROOT/'tools/animation/vfx-web/outputs/remaining/art'
def ramp(t,a,b):
 u=max(0,min(1,(t-a)/(b-a)));return u*u*(3-2*u)
def cel(t):
 if not .30<t<2.48:return 'idle'
 if t<1:return 'windup'
 dash=ramp(t,1,1.54)*(1-ramp(t,2.05,2.65))
 return ('run-a' if int(t*12)%2 else 'run-b') if dash<.93 else 'shield-impact'
cels=[cel(i/60) for i in range(241)]
for outfit in ['spartan','ninja']:
 Adapter(outfit).save(ROOT/f'assets/rigs/{outfit}_shield_melee.json',cels,'remaining/warrior.js original 021/023 held cels')
sources={}
for name in ['charge','dust','slash','hit','parry']:
 p=ART.parent/'warrior-refs'/('fx-'+name+'.webp');shutil.copyfile(p,OUT/p.name)
 sources[p.relative_to(ROOT).as_posix()]=hashlib.sha256(p.read_bytes()).hexdigest()
for p in [ART/'poses.json',ART.parent/'warrior.js',ART/'shield.webp']:
 sources[p.relative_to(ROOT).as_posix()]=hashlib.sha256(p.read_bytes()).hexdigest()
(OUT/'source.json').write_text(json.dumps({'ids':['021','023'],'duration':4,'rate':60,'posePoints':{k:POINTS[k] for k in sorted(set(cels))},'sourceCels':cels,'sources':sources,'contact':1.54,'charge':[.42,.63],'dust':[1,.57],'slash':[1.51,.32],'impact':[1.54,.46],'scope':'Original webpage candidate; actual target geometry determines approach; no added damage events'}),'utf8')
print('SHIELD_MELEE_SOURCE_OK two native topologies; 241 source-held poses each')
