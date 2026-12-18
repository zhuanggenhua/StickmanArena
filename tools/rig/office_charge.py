"""Run with the OfficeTower project root as argument. Its assets are read-only.
Retarget the current martial charge, using the original break joints and mesh weights.
"""
import yaml,re,numpy as np
from pathlib import Path
import sys,base64,json
out=Path(__file__).resolve().parents[2]/'assets/rigs'
src=Path(sys.argv[1])/'Assets'
mesh=src/Path('MonoBehaviour/Meshs')
def parse(p):return yaml.load(p.read_text('utf8').split('\n',3)[3],Loader=yaml.CSafeLoader)
names={p.read_text().split('guid: ')[1][:32]:p.with_suffix('') for p in mesh.glob('*.asset.meta')}
def fid(x):return x['fileID']
def prefab(name):
 chunks=re.split('--- !u!\\d+ &(-?\\d+)\\n',(src/Path('Prefab/'+name+'.prefab')).read_text('utf8'))
 data={int(i):yaml.load(t,Loader=yaml.CSafeLoader)for i,t in zip(chunks[1::2],chunks[2::2]) if t.startswith(('Transform:', 'GameObject:', 'MeshFilter:', 'SkinnedMeshRenderer:', 'MeshRenderer:', 'Animator:', 'ConfigurableJoint:'))}
 return {i:next(iter(o.values())) for i,o in data.items()}, {k:[i for i,o in data.items() if k in o] for k in set(next(iter(v))for v in data.values())}
a,ids=prefab('StickManHero Kungfu Variant')
def name(i):return a[fid(a[i]['m_GameObject'])]['m_Name'] if i else '-'
def chain(i):return chain(fid(a[i]['m_Father']))+'/'+name(i) if i else ''
from scipy.spatial.transform import Rotation as R
def vec(x):return list(x.values())
data=[]
for i in ids['SkinnedMeshRenderer']:
 x=a[i];m=parse(names[x['m_Mesh']['guid']])['Mesh']
 v=m['m_VertexData'];n=v['m_VertexCount'];b=bytes.fromhex(v['_typelessdata'])
 pts=np.frombuffer(b,'<f4',n*10).reshape(n,-1)[:,:3]
 idx=np.frombuffer(bytes.fromhex(m['m_IndexBuffer']),'<u2').reshape(-1,3)
 sz=v['m_Channels'][-1]['dimension'];skin=np.frombuffer(b[-8*sz*n:],'<f4').reshape(n,sz*2)
 w=skin[:,:sz];bones=skin[:,sz:].copy().view('<i4')
 bind=np.array([vec(z) for z in m['m_BindPose']]).reshape(-1,4,4)
 assert np.allclose(w.sum(1),1)
 data.append((name(i),pts,np.frombuffer(b,'<f4',n*10).reshape(n,-1)[:,3:6],idx,w,bones,bind,[fid(z) for z in x['m_Bones']]))


from math import sin,cos,atan2
root=next(i for i in ids['Transform'] if name(i)=='Waist')
nodes={root}
for key,*_,js in data:
 if key in ['StickTie','LabcoatSkirt']:continue
 for j in js:
  while j!=root:
   nodes.add(j)
   j=fid(a[j]['m_Father'])
nodes.add(next(i for i in ids['Transform'] if name(i)=='Head' and 'Stickmesh' in chain(i)))
nodes=sorted(nodes,key=lambda i:(chain(i).count('/'),name(i)))
keys=list(map(name,nodes))
parents=[-1 if i==root else nodes.index(fid(a[i]['m_Father'])) for i in nodes]
loc=np.array([vec(a[i]['m_LocalPosition']) for i in nodes])
def matrix(m):return m[:3].T.flatten().round(7).tolist()
def binary(arr,fmt):return base64.b64encode(arr.astype(fmt).tobytes()).decode()
parts=[]
for key,p,n,f,w,b,m,js in data:
 if key in ['StickTie','LabcoatSkirt']:continue
 assert np.allclose(np.linalg.norm(n,axis=1),1,atol=.02)
 w=np.pad(w,((0,0),(0,4-w.shape[1])))
 b=np.pad(b,((0,0),(0,4-b.shape[1])))
 if key.startswith("Labcoat"):continue
 col=np.zeros(len(p),dtype=int)
 parts.append(dict(label=key,vertices=binary(p,'<f4'),normals=binary(n,'<f4'),indices=binary(f,'<i4'),
   weights=binary(w,'<f4'),bones=binary(b,'<i4'),colors=col.tolist(),bind=[matrix(u) for u in m],joints=[nodes.index(i) for i in js]))
from office_gi import tailor
def add_garment(label,p,n,f,weights,colour):
 js=list(dict.fromkeys(j for row in weights for j in row))
 bind=np.tile(np.eye(4),(len(js),1,1))
 w=np.zeros((len(p),4))
 b=np.zeros_like(w,dtype=int)
 for i,row in enumerate(weights):
  for k,(key,value) in enumerate(row.items()):
   b[i,k]=js.index(key)
   w[i,k]=value
 for i,j in enumerate(js):
  if j.endswith(' Leg') and len(js)>1:bind[i,1,3]=-.34
 assert np.allclose(w.sum(1),1)
 parts.append(dict(label=label,vertices=binary(p,'<f4'),normals=binary(n,'<f4'),indices=binary(f,'<i4'),
  weights=binary(w,'<f4'),bones=binary(b,'<i4'),colors=[colour]*len(p),bind=[matrix(u) for u in bind],joints=[keys.index(j) for j in js]))
tailor(add_garment)
half=parse(src/'Resources/meshes/SphereHalf.asset')['Mesh']
v=half['m_VertexData']
raw=np.frombuffer(bytes.fromhex(v['_typelessdata']),'<f4').reshape(v['m_VertexCount'],12)
for node in ids['Transform']:
 if name(node) not in ('Top Half','Bottom Half'):continue
 p,n=raw[:,:3].copy(),raw[:,3:6].copy()
 f=np.frombuffer(bytes.fromhex(half['m_IndexBuffer']),'<u2').reshape(-1,3)
 cur=node
 while name(cur)!='Head':
  r=R.from_quat(vec(a[cur]['m_LocalRotation']))
  p=r.apply(p*vec(a[cur]['m_LocalScale']))+vec(a[cur]['m_LocalPosition'])
  n=r.apply(n)
  cur=fid(a[cur]['m_Father'])
 print(name(node),p.min(0),p.max(0))
 add_garment(name(node),p,n,f,[{'Head':1}]*len(p),0)


def read(fn):return json.loads((out/fn).read_text('utf8'))
def decode(blob):return np.frombuffer(base64.b64decode(blob),'<f4').reshape(-1,136,3,2)
frames=decode(read('martial_charge.json')['frames'])
rest=decode(read('martial/rig.json')['motions']['Idle']['frames'])[0]
def unit(v):return v/np.linalg.norm(v)
def aim(v):
 # Keep the mesh cross-section stable even in the vertical pose.
 y=unit(v);x=unit(np.cross(y,[0,0,1]))
 return np.stack([x,y,np.cross(x,y)],axis=1)
def pose(t,f):
 # Existing 2D elbow, hand and leg projections. Depth separates the crossing wrists.
 def xy(j):return f[j,2].astype(float)*[-1,-1]
 def delta(v):return v*np.array([-1.,-1.])
 def smooth(x):
  u=np.clip(x,0,1)
  return u*u*(3-2*u)
 raised=smooth(t/5)*smooth((16-t)/3)
 hold=smooth((t-13)/3)*smooth((63-t)/10)
 bend=xy(5)[1]
 h=.601+raised*.171+hold*(-.111+(bend-62)*.009)
 hip=np.array([0.,h,0.])
 glob={};pos={};local=[]
 lean=-np.radians(5*(1-raised))
 chest=R.from_euler('yz',[-.34*(1-raised),-lean]).as_matrix()
 angles={'Waist':np.eye(3),'Spine1':chest,'Head':R.from_euler('yx',[-.4,.19*(1-raised)]).as_matrix()}
 for j,(side,sign) in enumerate([('Right',1),('Left',-1)]):
  upper=7+9*j;fore=upper+3
  palm=[[-31,-83],[49,-98]][j]
  grip=np.linalg.solve(rest[fore,:2].T,palm-rest[fore,2])
  v=xy(fore)-xy(upper);q=delta(grip@f[fore,:2])
  # In front of the round head, with one wrist passing over the other.
  v[0]*=1-.30*raised
  q[0]*=1-.23*raised
  angles[side+' Shoulder']=aim([*v,8+raised*24])
  angles[side+' Arm']=aim([*q,13+raised*(3+sign*11)])
  knee=xy(25+j*4);foot=xy(134+j)
  # Two-link IK. Plant the rounded leg end while the pelvis sinks.
  toe=np.array([foot[0]*.0065,.083,-sign*.072*(1-raised)])
  thigh=hip+[.05*sign,-.051,0]
  line=toe-thigh;d=np.linalg.norm(line)
  assert .01<d<.671, (t,d)
  u=unit(line);pole=np.array([sign*(.76-raised*.64),.0,.65])
  along=(.34**2-.33**2+d*d)/(2*d)
  k=thigh+u*along+unit(pole-u*(pole@u))*np.sqrt(.34**2-along**2)
  angles[side+' Thigh']=aim(k-thigh)
  angles[side+' Leg']=aim(toe-k)
  angles['Foot_End_1' if j==0 else 'Foot_End']=R.from_euler('y',sign*.87-.16).as_matrix()
 for j,key in enumerate(keys):
  pr=parents[j];base=glob[pr] if pr>=0 else np.eye(3)
  glob[j]=angles.get(key,base)
  pos[j]=pos[pr]+base@loc[j] if pr>=0 else hip
  local.append(R.from_matrix(base.T@glob[j]).as_quat())
 return np.r_[hip,np.ravel(local)]
poses=np.array([pose(i,f) for i,f in enumerate(frames)])
assert np.allclose(poses[0],poses[-1])
(out/'office_charge.json').write_text(json.dumps(dict(names=keys,parents=parents,local=loc.tolist(),parts=parts,poses=binary(poses,'<f4')),separators=(',',':')))
print(keys,len(poses))

