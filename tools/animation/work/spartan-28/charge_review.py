"""Build from Godot timeline captures, independent pose studies and local sources."""
import base64,json,os,shutil
from pathlib import Path
import numpy as np
here=Path(__file__).resolve().parent
out=here.parents[1]/'outputs/charge-godot'
repo=Path('E:/zhanggenhua/temp/project/xubodang')
raw=repo.parent/'xubodang-vfx-web/outputs/remaining'
source=here.parent/'stickman-gallery/spartan-actions/sons-shield-frames/fhd/charged-spear'
tmp=Path(os.environ['TEMP'])/'xu-costume-1216a'
for name in ['lines',*range(5)]:
 if (tmp/f'{name}.png').exists():shutil.copyfile(tmp/f'{name}.png',out/f'{name}.png')
for p in (raw/'charge-reference').glob('zero-*.webp'):shutil.copyfile(p,out/p.name)
for p in (raw/'source-effects').glob('charge-*.webp'):shutil.copyfile(p,out/p.name)
for i in range(1395,1420):assert (source/f'{i}.png').exists()
tracks={}
for r in ['spartan','ninja','martial']:
 sp=r=='spartan'
 def read(p):return json.loads((repo/'assets/rigs'/p).read_text(encoding='utf8'))
 d=read(r+'_charge.json')
 n=len(d['orders'])
 f=np.frombuffer(base64.b64decode(d['frames']),'<f4').reshape(n,-1,6)
 rig=read(('spartan' if sp else 'martial')+'/rig.json')
 rest=np.frombuffer(base64.b64decode(rig['motions']['Idle']['frames']),'<f4').reshape(-1,f.shape[1],6)[0]
 def pt(i,x=0,y=0):return f[:,i,4:]+x*f[:,i,:2]+y*f[:,i,2:4]
 def hand(j):
  i=10+j*9
  if sp:return pt(141+j)
  if r=='ninja':return pt(i,2.24)
  local=np.linalg.solve(rest[i,:4].reshape(2,2).T,np.array([[-31,-83],[49,-98]][j])-rest[i,4:])
  return pt(i,*local)
 pts=[pt(5 if sp else 30),pt(4 if sp else 5)]
 for j in range(2):
  pts.extend([pt(25+6*j if sp else 7+9*j),pt(28+6*j if sp else 10+9*j),hand(j)])
 for j in range(2):
  pts.extend([pt(37+5*j if sp else 23+4*j),pt(39+5*j if sp else 25+4*j),pt(138-j if sp else 134+j)])
 if sp:pts.extend([pt(136,-96),pt(136,201),pt(143),pt(143,40)])
 tracks[r]=np.stack(pts,axis=1).round(2).tolist()
 assert all((out/('sp-shield' if sp else '')/('r%d-%03d.webp'%(1 if r=='ninja' else 3,i))).exists() for i in range(n))
# Reviewed actor ROI, before the attack flash. Do not merge the lifted foot.
poses=[[1395,1395],[1396,1397],[1398,1398],[1399,1400],[1401,1402],[1403,1403],[1404,1405],[1406,1406]]
tpl=(here/'charge_review.html').read_text(encoding='utf-8-sig')
script='const spPoses='+json.dumps(poses)+';const tracks='+json.dumps(tracks)+';const sealMarks='+(here/'seal-marks.json').read_text(encoding='utf8')+';\n'+(here/'seal-lines.js').read_text(encoding='utf8').split('// Outside')[0]
(out/'index.html').write_text(tpl.replace('/*DATA*/',script),encoding='utf8')

