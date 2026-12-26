"""Original common 000 held sword poses; existing costume attacks stay available."""
import hashlib,json,shutil
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/common-sword-web';OUT.mkdir(parents=True,exist_ok=True)
def ramp(t,a,b):
 u=max(0,min(1,(t-a)/(b-a)));return u*u*(3-2*u)
def cel(t):
 if not .45<t<2.18:return 'sword-idle'
 dash=ramp(t,.55,1.16)*(1-ramp(t,1.62,2.18))
 if t<.65:return 'sword-ready'
 if dash<.97:return 'sword-run-a' if int(t*14)%2 else 'sword-run-b'
 return 'sword-ready' if t<1.31 else 'sword-strike'
cels=[cel(i/60) for i in range(241)]
for outfit in ['spartan','ninja']:
 Adapter(outfit).save(ROOT/f'assets/rigs/{outfit}_common_sword.json',cels,'remaining/common.js 000 original held cels and actual blade points')
sources={}
for name in sorted(set(cels)):
 p=ROOT/f'tools/animation/vfx-web/outputs/remaining/art/{name}.webp';shutil.copyfile(p,OUT/p.name);sources[p.relative_to(ROOT).as_posix()]=hashlib.sha256(p.read_bytes()).hexdigest()
for name in ['slash','hit','ward']:
 p=ROOT/f'tools/animation/vfx-web/outputs/remaining/warrior-refs/fx-{name}.webp';shutil.copyfile(p,OUT/p.name);sources[p.relative_to(ROOT).as_posix()]=hashlib.sha256(p.read_bytes()).hexdigest()
for rel in ['tools/animation/vfx-web/outputs/remaining/common.js','tools/animation/vfx-web/outputs/remaining/art/poses.json','tools/animation/vfx-web/work/remaining/draw_stickman.py']:
 sources[rel]=hashlib.sha256((ROOT/rel).read_bytes()).hexdigest()
(OUT/'source.json').write_text(json.dumps({'id':'000','duration':4,'sourceCels':cels,'posePoints':{k:POINTS[k] for k in set(cels)},'sources':sources,'contact':1.34,'scope':'Additional original webpage sword candidate; original class-specific basic attacks remain available. Actual blade tip and actual target geometry own contact; no added rule damage.'}),'utf8')
print('COMMON_SWORD_SOURCE_OK both original rigs, five held source cels, original blade/guard/impact pixels')
