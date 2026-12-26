"""Reuse the authored 042 poses and export its original independent gear layers."""
import ast,copy,hashlib,json,runpy,shutil
from web_pose_adapter import Adapter,ROOT,POINTS
SOURCE=ROOT/'tools/animation/vfx-web/work/remaining/draw_stickman.py'
OUT=ROOT/'assets/presentation/fx/spartan-power-web';OUT.mkdir(parents=True,exist_ok=True)
tree=ast.parse(SOURCE.read_text('utf8'))
function=next(n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name=='draw_pose')
branches=[n for n in ast.walk(function) if isinstance(n,ast.If) and ast.unparse(n.test)=='name.startswith(\'awakened\')']
assert len(branches)==2
helmet_branch=next(n for n in branches if '#cd9637' in ast.unparse(n))
spear_branch=next(n for n in branches if n is not helmet_branch)
prefix=function.body[:next(i for i,n in enumerate(function.body) if isinstance(n,ast.If))]
env=runpy.run_path(str(SOURCE))
def layer(branch,name):
 fn=copy.deepcopy(function)
 body=[n for n in branch.body if not (isinstance(n,ast.If) and ast.unparse(n.test)=='not study')]
 fn.body=copy.deepcopy(prefix)+ast.parse('x,y=head').body+copy.deepcopy(body)+[copy.deepcopy(function.body[-1])]
 exec(compile(ast.fix_missing_locations(ast.Module(body=[fn],type_ignores=[])),str(SOURCE),'exec'),env)
 image=env['draw_pose'](name);box=image.getbbox();assert box
 return image.crop(box),list(box)
images={}
head,box=layer(helmet_branch,'awakened-idle');head.save(OUT/'helmet.png');images['helmet']={'box':box,'sourceHead':POINTS['awakened-idle'][0]}
assert head.width<100 and head.height<120,'Helmet extraction selected another source branch'
for cel in ['awakened-idle','awakened-ward','awakened-strike']:
 image,box=layer(spear_branch,cel);image.save(OUT/(cel+'-spear.png'));images[cel]={'box':box,'farHand':POINTS[cel][4]}
 assert max(image.size)>200,'Spear extraction selected another source branch'
def cel(t):
 if t<=.42:return 'idle'
 if t<1.05:return 'seal'
 if t<1.5:return 'awakened-ward'
 return 'awakened-strike' if 1.9<t<2.4 else 'awakened-idle'
cels=[cel(i/60) for i in range(241)]
head_attach={}
for outfit in ['spartan','ninja']:
 adapter=Adapter(outfit)
 adapter.save(ROOT/f'assets/rigs/{outfit}_spartan_power.json',cels,'remaining/warrior.js 042 original held poses and original gear')
 head_attach[outfit]={'local':adapter.face_contact(0,0)[:2].tolist(),'left':adapter.face_contact(-1,0)[:2].tolist(),'right':adapter.face_contact(1,0)[:2].tolist(),'sourceFaceWidth':50,'scale':adapter.scale,'bone':adapter.head}
p=ROOT/'tools/animation/vfx-web/outputs/remaining/warrior-refs/fx-aura.webp';shutil.copyfile(p,OUT/p.name)
(OUT/'source.json').write_text(json.dumps({'id':'042','duration':4,'sourceCels':cels,'posePoints':{k:POINTS[k] for k in set(cels)},'images':images,'headAttach':head_attach,'source':SOURCE.relative_to(ROOT).as_posix(),'sha256':hashlib.sha256(SOURCE.read_bytes()).hexdigest(),'scope':'Execute only the original authored helmet and spear branches, not a whole-body sprite. Target original rig and white face remain; permanent gear follows actual Spartan buff.'}),'utf8')
print('SPARTAN_POWER_SOURCE_OK two original rigs; original standalone helmet/spear commands and source aura')
