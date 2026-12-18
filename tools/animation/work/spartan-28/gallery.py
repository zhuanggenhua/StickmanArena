import tarfile,pathlib,re,collections,base64
p=next(pathlib.Path('E:/zhanggenhua/temp/换皮测试/2D Stickmans - 90 Animated Characters').glob('*90*unitypackage'))
names={};data={};pr={}
with tarfile.open(p) as t:
 for m in t:
  g,_,k=m.name.partition('/')
  if k=='pathname':names[g]=t.extractfile(m).read().decode().splitlines()[0]
  if k=='asset' and m.size<2000000:
   b=t.extractfile(m).read()
   if b.startswith(b'%YAML'):data[g]=b
  if k=='preview.png':pr[g]=t.extractfile(m).read()
pf={n.split('/')[-1][:5]:g for g,n in names.items() if n.endswith('_PF.prefab')}

import sys,json
from pathlib import Path
sys.path.insert(0,'../e-zhanggenhua-temp-2/work/ruby/stickmans-pack-trial')
import read_pack as r
r.FAMILY=Path('work/stickman-gallery/spartan-rig/source')
import inspect
r.names=names
exec(inspect.getsource(r.prefab).replace("mesh = assets.mesh(renderer['m_Sprite'])","""if renderer['m_Sprite']['guid'] not in assets.paths:
                    print(names.get(renderer['m_Sprite']['guid']))
                    for child in data['m_Children']: add(child['fileID'],node_index,path)
                    return
                mesh = assets.mesh(renderer['m_Sprite'])""").replace("assert all(bone_ids) and len(bone_ids)==len(assets.meshes[mesh]['bones']), (path,mesh,bone_ids)", """if not all(bone_ids) or len(bone_ids)!=len(assets.meshes[mesh]['bones']):
                    print(path, 'unbound',len(bone_ids))
                    bone_ids=[]
                    assets.meshes[mesh+'-static']=dict(assets.meshes[mesh],weights=[],bones=[])
                    mesh+='-static'"""),r.__dict__)
a=r.Assets()
class F:
 def __init__(self,g):self.g=g;self.stem=Path(names[g]).stem
 def read_text(self,encoding):
    # Unity stores GameObject names as strings even when YAML 1.1 infers octal.
    raw=data[self.g].decode(encoding).replace('\r','')
    return re.sub(r'(?m)^( +(?:m_Name|path): )([0-9_]+) *$',lambda m:m[1]+json.dumps(m[2]),raw)
rigs={n:r.prefab(F(g),a) for n,g in sorted(pf.items())}
clips={Path(n).name[:2]:r.clip(F(g)) for g,n in names.items() if re.search(r'/\d\d_Idle_ANIM.anim$',n)}
print(len(rigs),len(clips),len(a.textures))

here=Path(__file__).parent
doc=rigs['05_03']
motion05={'idle':clips['05']}
for g,n in names.items():
    if Path(n).stem in ('05_Walk_ANIM','05_Running_ANIM') and n.endswith('.anim'):
        motion05['walk' if '_Walk_' in n else 'run']=r.clip(F(g))
assert set(motion05)=={'idle','walk','run'}
for track in motion05.values():
    missing=set(track['channels'])-{node['path'] for node in doc['nodes']}
    print(track['name'],track['length'],track['fps'],len(track['channels']),missing)
    assert not missing
(here/'motion05.json').write_text(json.dumps(motion05,separators=(',',':')),'utf8')
hit28=r.clip(F(next(g for g,n in names.items() if n.endswith('/28_Hit_ANIM.anim'))))
assert set(hit28['channels']) <= {n['path'] for n in rigs['28_02']['nodes']}
(here/'hit28.json').write_text(json.dumps(hit28,separators=(',',':')),'utf8')
for path in clips['05']['channels']:
    assert any(node['path']==path for node in doc['nodes']),path
base=(here/'source.html').read_text('utf8').split('<script>')[1].split('const source=')[0].replace('const viewScale = 68;', 'let viewScale = 68;')
source=(here/'source.html').read_text('utf8').split('const source=')[1].splitlines()[0].rstrip(';')
legacy=json.loads(source)
assert len(legacy['rig']['nodes'])==len(rigs['28_02']['nodes'])
legacy['rig']=rigs['28_02']
legacy['tracks']['Idle']=clips['28']
(here/'rig28.json').write_text(json.dumps(legacy,separators=(',',':')),'utf8')
from gallery_index import emit
emit(here,base,json.dumps(dict(rigs=rigs,clips=clips,textures=a.textures,meshes=a.meshes),separators=(',',':')))
