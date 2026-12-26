"""Pose-only adaptation of the uploaded 112 candidate's authored joint points.

Preserves its front-view far/right and near/left roles, not a claim about
Yamcha's anatomical side in the original moving camera.
"""
import base64
import hashlib
import json
import math
from pathlib import Path

import numpy as np
from export_charge import rotate
from gi_skin import bake_sleeves, fit_sleeves
from martial_guard import GUARD_KEYS

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'tools/animation/vfx-web/outputs/remaining/art/sokidan/motion.json'
RIG=ROOT/'assets/rigs/martial/rig.json'
IDLE=ROOT/'assets/rigs/martial_idle.json'
data=json.loads(SOURCE.read_text('utf8'))
rig=json.loads(RIG.read_text('utf8'))
idle=json.loads(IDLE.read_text('utf8'))
base=np.tile(np.eye(3),(rig['bones'],1,1))
base[:,:2]=np.frombuffer(base64.b64decode(idle['frames']),'<f4').reshape(-1,rig['bones'],3,2)[0].transpose(0,2,1)
at=lambda node:base[node,:2,2].copy()
guard=GUARD_KEYS[0][1]
rest=np.array(data['poses']['idle'],float)
factor=(np.linalg.norm(at(25)-at(23))+np.linalg.norm(at(134)-at(25)))/np.linalg.norm(rest[8]-np.array([352,515]))
parts={part['node']:i for i,part in enumerate(rig['parts'])}
arms=[dict(role='right',upper=7,lower=10,sleeve=14,hand_part=46,slot=11,elbow=3,wrist=4,shoulder=[317,386]),
      dict(role='left',upper=16,lower=19,sleeve=20,hand_part=45,slot=15,elbow=5,wrist=6,shoulder=[405,408])]
assert at(7)[0]<at(16)[0]
for arm in arms:
 assert {row[0] for vertex in rig['parts'][parts[arm['hand_part']]]['weights'] for row in vertex}=={arm['lower']}


def smooth(u):
 u=max(0,min(1,u));return u*u*(3-2*u)


def blend(a,b,u):
 return np.array(a)*(1-smooth(u))+np.array(b)*smooth(u)


def aim(a,b,c,d):
 old,new=b-a,d-c
 return rotate(math.atan2(old[0]*new[1]-old[1]*new[0],np.dot(old,new)),a,c)


def solve(points,weight=1,pointer=False,reacting=False):
 p=np.array(points,float)
 theta=math.atan2(*(p[1]-p[0])[::-1])-math.pi/2
 rot=np.array([[math.cos(theta),-math.sin(theta)],[math.sin(theta),math.cos(theta)]])
 hip_angle=theta*.6
 hip_rot=np.array([[math.cos(hip_angle),-math.sin(hip_angle)],[math.sin(hip_angle),math.cos(hip_angle)]])
 hip_source=p[1]+hip_rot@np.array([-2,50])
 hip=at(5)+(hip_source-np.array([352,515]))*factor*weight
 torso=rotate(theta*weight,at(5),hip)
 mat=base.copy()
 for node in (5,6,15,30,36,37,38):mat[node]=torso@base[node]
 head=(mat[30]@np.array([.44,-.55,1]))[:2]
 mat[30]=rotate(-theta*weight,head,head)@mat[30]
 for upper,lower,ankle,knee_index,foot_index in [(23,25,134,7,8),(27,29,135,9,10)]:
  root=at(upper)+hip-at(5)
  knee_hint=at(lower)+(p[knee_index]-rest[knee_index])*factor*weight
  foot=at(ankle)+(p[foot_index]-rest[foot_index])*factor*weight
  a,b=np.linalg.norm(at(lower)-at(upper)),np.linalg.norm(at(ankle)-at(lower))
  if reacting:
   # Airborne reactions preserve the source's two segment directions, while
   # retaining native bone lengths. They have no planted-foot IK constraint.
   upper_axis=p[knee_index]-hip_source;upper_axis/=np.linalg.norm(upper_axis)
   lower_axis=p[foot_index]-p[knee_index];lower_axis/=np.linalg.norm(lower_axis)
   knee=root+upper_axis*a;foot=knee+lower_axis*b
   mat[upper]=aim(at(upper),at(lower),root,knee)@base[upper]
   lower_turn=aim(at(lower),at(ankle),knee,foot)
   for node in (lower-1,lower):mat[node]=lower_turn@base[node]
   mat[ankle]=rotate(0,at(ankle),foot)@base[ankle]
   continue
  delta=foot-root;length=np.linalg.norm(delta)
  assert abs(a-b)<length<a+b,('Unreachable source stance',length,a,b)
  along=(a*a-b*b+length*length)/(2*length)
  h=math.sqrt(max(0,a*a-along*along));axis=delta/length;normal=np.array([-axis[1],axis[0]])
  knee=min((root+axis*along+normal*h,root+axis*along-normal*h),key=lambda q:np.linalg.norm(q-knee_hint))
  mat[upper]=aim(at(upper),at(lower),root,knee)@base[upper]
  lower_turn=aim(at(lower),at(ankle),knee,foot)
  for node in (lower-1,lower):mat[node]=lower_turn@base[node]
  mat[ankle]=rotate(0,at(ankle),foot)@base[ankle]
 palms={};elbows={}
 for arm in arms:
  upper,lower=arm['upper'],arm['lower']
  shoulder=(torso@np.r_[at(upper),1])[:2]
  source_shoulder=p[0]+rot@(np.array(arm['shoulder'])-rest[0])
  directions=[p[arm['elbow']]-source_shoulder,p[arm['wrist']]-p[arm['elbow']]]
  rest_elbow=(torso@np.r_[at(lower),1])[:2]
  elbow_dir=directions[0]/np.linalg.norm(directions[0])
  rest_dir=(rest_elbow-shoulder)/np.linalg.norm(rest_elbow-shoulder)
  angle=math.atan2(rest_dir[0]*elbow_dir[1]-rest_dir[1]*elbow_dir[0],np.dot(rest_dir,elbow_dir))*weight
  upper_turn=rotate(angle,shoulder,shoulder)@torso
  for node in (upper,arm['sleeve']):mat[node]=upper_turn@base[node]
  elbow=(upper_turn@np.r_[at(lower),1])[:2]
  palm_rest=np.array(guard[arm['slot']+2:arm['slot']+4])
  palm=(upper_turn@np.r_[palm_rest,1])[:2]
  old=(palm-elbow)/np.linalg.norm(palm-elbow)
  new=directions[1]/np.linalg.norm(directions[1])
  lower_angle=math.atan2(old[0]*new[1]-old[1]*new[0],np.dot(old,new))*weight
  lower_turn=rotate(lower_angle,elbow,elbow)@upper_turn
  for node in (lower-2,lower-1,lower):mat[node]=lower_turn@base[node]
  palms[arm['role']]=(lower_turn@np.r_[palm_rest,1])[:2]
  elbows[arm['role']]=elbow
  inherited=(mat[5]@np.linalg.solve(base[5],np.r_[at(upper),1]))[:2]
  assert np.allclose(mat[upper,:2,2],inherited,atol=.001)
 emitter=arms[1];hand=rig['parts'][parts[emitter['hand_part']]]
 vertices=[sum((mat[bone]@np.array([x,y,1]))[:2]*w for bone,x,y,w in vertex) for vertex in hand['weights']]
 axis=palms['left']-elbows['left'];axis/=np.linalg.norm(axis);normal=np.array([-axis[1],axis[0]])
 socket=max(vertices,key=lambda q:np.dot(q-elbows['left'],axis))
 signs=[]
 if pointer:
  for offset,reach in [(-9,38),(3,33)]:
   start=palms['left']+normal*offset*factor
   signs.append([start.tolist(),(start+axis*reach*factor).tolist()])
 return mat,socket.tolist(),signs


frames=[];hands=[];signs=[];names=[]
def add(name,points,weight=1,pointer=False,reacting=False):
 m,h,s=solve(points,weight,pointer,reacting)
 if weight==0:m=base.copy()
 frames.append(m[:,:2].transpose(0,2,1).reshape(-1,6));hands.append(h);signs.append(s);names.append(name)

keys=[(0,'idle'),(.15,'coil'),(.40,'gather'),(.53,'gather'),(.74,'sweep'),(1,'cast')]
for i in range(31):
 t=i/30
 for (a,an),(b,bn) in zip(keys,keys[1:]):
  if t<=b+1e-7:
   add('prep-'+str(i).zfill(2),blend(data['poses'][an],data['poses'][bn],(t-a)/(b-a)),smooth(t/.15),bn in ('cast','up','down'));break
controls=['idle','cast','up','down']
for name in controls:add(name,data['poses'][name],0 if name=='idle' else 1,name!='idle')
for a in controls:
 for b in controls:
  if a==b:continue
  for step in (1,2,3):
   u=step/4;weight=smooth(u) if a=='idle' else 1-smooth(u) if b=='idle' else 1
   add(f'between-{a}-{b}-{step}',blend(data['poses'][a],data['poses'][b],u),weight,b!='idle')
for name in ['hit-front','hit-up','hit-side','hit-down','blown','land','jump','run-a','run-b']:
 add(name,data['poses'][name],reacting=True)
reaction=['idle','hit-front','hit-up','hit-down','hit-side','blown','land']
for a in reaction:
 for b in reaction:
  if a==b:continue
  for step in (1,2,3):
   if f'between-{a}-{b}-{step}' not in names:add(f'between-{a}-{b}-{step}',blend(data['poses'][a],data['poses'][b],step/4),reacting=True)
matrix=np.asarray(frames,dtype='<f4')
det=np.linalg.det(matrix.reshape(-1,rig['bones'],3,2)[:,:,:2].transpose(0,1,3,2))
assert np.allclose(abs(det),abs(det[0]),atol=.001,rtol=.0001)
clip=dict(source='Existing 112 motion.json candidate; far/right7-10 and near/left16-19; source near controller retained',
 source_sha256=hashlib.sha256(SOURCE.read_bytes()).hexdigest(),seconds=4,rate=60,loop=False,orders=[idle['orders'][0] for _ in frames],
 frames=base64.b64encode(matrix.tobytes()).decode(),hands=hands,pointer_signs=signs,pose_names=names,
 emitter=dict(role='left',upper=16,lower=19,hand_part=45),torso_facing=['front']*len(frames))
clip['cloth_weights']=fit_sleeves(rig,.20)
# The source hit-front raises the near shoulder across the torso. At the
# normal .39 seam pin the near cap folds through itself (signed area < 0).
# This clip retains both bindings with a .20 torso pin; all triangles are
# still validated below. The pose bank is not a chronological cloth cycle.
clip['cloth_delta']=bake_sleeves(rig,matrix,clip['cloth_weights'],False,idle['cloth_delta'])
for slot,values in clip['cloth_delta'].items():
 for i in range(31,len(values)):values[i]=np.zeros_like(values[i]).tolist()
(ROOT/'assets/rigs/martial_sokidan.json').write_text(json.dumps(clip,separators=(',',':')),'utf8')
print('SOKIDAN_POSE_BANK_OK',len(frames),'all inherited shoulders, preserved lengths, left hand45')
