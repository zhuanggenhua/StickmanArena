"""Whole-frame drawings of Sokidan, calibrated to the approved 720px master.

Identity contours are traced from the user's own master, not raster body parts.
Every output is a complete drawing. No image limbs are cut, stretched or pasted.
This module is specific to 112; the other moves and their artwork are untouched.
"""
from pathlib import Path
import argparse
import json
import math
import tempfile
import cv2
import numpy as np
from PIL import Image, ImageDraw

HERE=Path(__file__).resolve().parent
MASTER=HERE.parent/'goku-v4/delivery/assets/goku_ssj_v4/body/normal-idle.png'
OUT=HERE/'art/sokidan'
S=2
BLACK='#070707'
BLUE='#173085'
ORANGE='#fc7c00'
BLAST_PALM=[(-9,17),(8,20),(25,4),(27,-11),(22,-15),(13,-6),(13,-37),(8,-42),(3,-40),(0,-21),(-2,-47),(-8,-50),(-13,-44),(-8,-18),(-19,-38),(-25,-39),(-29,-33),(-16,-6),(-26,-19),(-32,-18),(-34,-12),(-22,9),(-13,14)]
# shoulder centre, waist, head, far elbow/wrist, near elbow/wrist,
# far knee/ankle, near knee/ankle. Fixed ground is 718.
IDLE=[(354,382),(354,465),(392,315),(272,439),(307,487),(410,453),(480,426),(250,585),(210,665),(465,578),(500,665)]
POSES={
 'idle':IDLE,
 'coil':[(350,398),(354,481),(391,329),(325,435),(382,364),(435,403),(405,340),(242,601),(210,665),(473,593),(500,665)],
 'gather':[(352,389),(354,470),(391,320),(324,427),(382,387),(467,343),(506,265),(248,590),(210,665),(467,584),(500,665)],
 'sweep':[(359,398),(359,476),(401,331),(324,442),(391,408),(436,454),(493,477),(246,596),(210,665),(471,586),(500,665)],
 'cast':[(384,428),(368,507),(425,360),(340,469),(389,433),(470,433),(546,418),(243,612),(210,665),(489,592),(500,665)],
 'up':[(361,408),(358,490),(399,340),(322,454),(380,414),(452,368),(500,292),(241,608),(210,665),(479,594),(500,665)],
 'down':[(392,450),(371,520),(430,384),(346,481),(393,451),(478,476),(527,529),(241,622),(210,665),(494,610),(500,665)],
 'hit-front':[(327,392),(353,473),(363,323),(296,403),(273,366),(399,444),(443,421),(257,594),(214,666),(470,573),(508,651)],
 'hit-up':[(326,375),(385,459),(356,308),(298,408),(272,377),(385,408),(423,380),(413,542),(377,617),(488,488),(526,546)],
 'hit-down':[(365,438),(368,496),(402,371),(313,472),(282,445),(440,462),(483,490),(307,591),(273,649),(458,591),(501,640)],
 'hit-side':[(387,399),(360,476),(425,333),(327,398),(288,363),(440,422),(471,395),(261,590),(214,666),(475,572),(517,651)],
 'blown':[(325,408),(411,470),(348,341),(294,468),(250,493),(386,366),(421,331),(414,552),(465,610),(497,528),(579,495)],
 'land':[(357,470),(340,531),(390,407),(314,504),(290,552),(421,492),(478,518),(250,610),(210,665),(465,614),(500,665)],
 'jump':[(354,382),(354,465),(392,315),(280,426),(317,468),(418,435),(470,403),(274,551),(315,612),(462,533),(516,607)],
 'run-a':[(378,406),(348,480),(418,337),(302,449),(258,410),(447,436),(503,400),(250,531),(176,606),(452,563),(532,635)],
 'run-b':[(378,406),(348,480),(418,337),(319,424),(284,386),(437,458),(483,493),(287,592),(211,557),(454,570),(488,665)],
}

def contours(mask,minimum=15):
 cs,_=cv2.findContours(mask.astype('uint8'),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
 return [cv2.approxPolyDP(c,.65,True).reshape(-1,2).tolist() for c in cs if cv2.contourArea(c)>minimum]

def identity():
 a=np.array(Image.open(MASTER).convert('RGBA'))
 opaque=a[:,:,3]>100
 roi=np.zeros((720,720),np.uint8)
 cv2.fillPoly(roi,[np.array([(255,150),(570,150),(570,340),(429,371),(380,350),(346,339),(255,339)])],1)
 head=contours(opaque&(a[:,:,:3].max(2)<90)&roi.astype(bool),100)
 eye=contours(opaque&(a[:,:,:3].min(2)>160)&(np.indices((720,720))[0]<340),20)
 orange=contours(opaque&(a[:,:,0]>180)&(a[:,:,1]>45)&(a[:,:,1]<200)&(a[:,:,2]<80))
 blue=contours(opaque&(a[:,:,2]>70)&(a[:,:,0]<70)&(a[:,:,1]<90))
 waist=[p for p in blue if 440<np.mean(p,axis=0)[1]<480 and 320<np.mean(p,axis=0)[0]<400]
 yy,xx=np.indices((720,720))
 boots=[contours(opaque&(yy>=678)&(xx<300),60),contours(opaque&(yy>=678)&(xx>450),60)]
 bands=[[p for p in blue if np.mean(p,axis=0)[1]>640 and (np.mean(p,axis=0)[0]<300 if side==0 else np.mean(p,axis=0)[0]>450)]for side in range(2)]
 fists=[contours(opaque&(a[:,:,:3].max(2)<90)&(xx>=284)&(xx<=336)&(yy>=466)&(yy<=511),50),contours(opaque&(a[:,:,:3].max(2)<90)&(xx>=458)&(xx<=503)&(yy>=397)&(yy<=450),50)]
 return dict(head=head,eye=eye,orange=orange,waist=waist,boots=boots,bands=bands,fists=fists)

IDENTITY=identity()

def blend(a,b,u):
 u=max(0,min(1,u));u=u*u*(3-2*u)
 return [(x+(p-x)*u,y+(q-y)*u) for (x,y),(p,q) in zip(a,b)]

def draw(points,kind='idle',study=False,view=None):
 view=view or {}
 sh,wa,head,fe,fw,ne,nw,fk,fa,nk,na=[np.array(v,dtype=float) for v in points]
 im=Image.new('RGBA',(720*S,720*S));d=ImageDraw.Draw(im)
 def poly(p,color):d.polygon([(round(x*S),round(y*S)) for x,y in p],fill=color)
 def ellipse(p,rx,ry,col):
  x,y=p;d.ellipse(((x-rx)*S,(y-ry)*S,(x+rx)*S,(y+ry)*S),fill=col)
 def stroke(p,w,col):
  d.line([(round(x*S),round(y*S))for x,y in p],fill=col,width=round(w*S),joint='curve')
  for v in p:ellipse(v,w/2,w/2,col)
 trunk=math.atan2(wa[1]-sh[1],wa[0]-sh[0])-math.pi/2
 def turn(v,angle):
  return np.array([v[0]*math.cos(angle)-v[1]*math.sin(angle),v[0]*math.sin(angle)+v[1]*math.cos(angle)])
 def torso(p):
  v=np.array(p,dtype=float)-np.array(IDLE[0]);v[0]*=view.get('chestWidth',1)
  return sh+turn(v,trunk)
 def hipmap(p):
  v=np.array(p,dtype=float)-np.array(IDLE[1]);v[0]*=view.get('hipWidth',1)
  return wa+turn(v,trunk*view.get('hipLean',.6))
 far=torso((317,386));near=torso((405,408));hip=hipmap((352,515))
 if 'farShoulder' in view:far=np.array(view['farShoulder'],dtype=float)
 if 'nearShoulder' in view:near=np.array(view['nearShoulder'],dtype=float)
 if study:
  for p in IDENTITY['head']:poly([head+np.array(v)-np.array(IDLE[2]) for v in p],'#54727a88')
  for chain,col in [([head,sh,wa,hip],'#51c9de'),([far,fe,fw],'#b293f3'),([near,ne,nw],'#efb54f'),([hip,fk,fa],'#b293f3'),([hip,nk,na],'#efb54f')]:
   if kind=='blast-ready' and chain[0] is far:
    for a,b in zip(chain,chain[1:]):
     for u in np.arange(0,1,.14):stroke([a+(b-a)*u,a+(b-a)*min(1,u+.075)],4,col)
   else:stroke(chain,4,col)
  for p in points:ellipse(p,7,7,'#f9ffff')
  if kind.startswith('blast-'):
   stroke([far,near],3,'#f7c463')
   stroke([hipmap((326,515)),hipmap((379,515))],3,'#51c9de')
   for elbow,wrist,side in [(fe,fw,0),(ne,nw,1)]:
    v=wrist-elbow;v=v/max(.001,np.linalg.norm(v));n=np.array([-v[1],v[0]])
    if side==1 and view.get('open',float(kind in ('blast-ready','blast-fire','blast-follow')))>0:
     op=view.get('open',1);poly([wrist+v*(a*(.55+.45*op))+n*(b*(.25+.75*op)+5*(1-op)) for a,b in BLAST_PALM],BLACK)
    else:
     original=np.array(IDLE[4 if side==0 else 6]);original_elbow=np.array(IDLE[3 if side==0 else 5])
     angle=math.atan2(v[1],v[0])-math.atan2(*(original-original_elbow)[::-1])
     for p in IDENTITY['fists'][side]:poly([wrist+turn(np.array(q)-original,angle)for q in p],BLACK)
   if kind=='blast-ready':
    for a in [0,math.pi/2]:stroke([nw+np.array([math.cos(a),math.sin(a)])*12,nw-np.array([math.cos(a),math.sin(a)])*12],2,'#fff1a8')
   for side,ankle in enumerate([fa,na]):
    ang=view.get('rearPitch' if side==0 else 'frontPitch',0)
    original=np.array(IDLE[8 if side==0 else 10])
    for p in IDENTITY['boots'][side]:
     q=[ankle+turn(np.array(v)-original,ang) for v in p];stroke(q+[q[0]],2,'#f9ffff')
  stroke([(145,718),(580,718)],1,'#778b93')
  return im.resize((720,720),Image.Resampling.LANCZOS)
 # Variable-section whole limb contours; rounded joint volume, no rod limbs.
 def limb(a,b,c,radii):
  a,b,c=np.array(a),np.array(b),np.array(c)
  centres=[];rs=[]
  # Continuous tangent through the authored knee/elbow prevents a split contour.
  for u in np.linspace(0,1,53):
   if u<.5:
    t=u*2;p0=a-(b-a)*.5;p1=a;p2=b;p3=c
    r=radii[0]*(1-t)+radii[1]*t
   else:
    t=(u-.5)*2;p0=a;p1=b;p2=c;p3=c+(c-b)*.5
    r=radii[1]*(1-t)+radii[2]*t+math.sin(math.pi*t)*3
   centres.append(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t*t*t));rs.append(r)
  left=[];right=[]
  for i,(p,r) in enumerate(zip(centres,rs)):
   v=centres[min(i+1,len(centres)-1)]-centres[max(0,i-1)];n=np.array([-v[1],v[0]])/max(.001,np.linalg.norm(v))
   left.append(p+n*r);right.append(p-n*r)
  poly(left+right[::-1],BLACK)
  for p,r in zip([a,b,c],radii):ellipse(p,r,r,BLACK)
 def hand(elbow,wrist,pointer=False,side=1):
  v=wrist-elbow;v=v/max(.001,np.linalg.norm(v));n=np.array([-v[1],v[0]])
  # Broad rounded fist transitions into the narrow wrist under its blue cuff.
  op=view.get('open',float(kind in ('blast-ready','blast-fire','blast-follow')))
  if side==1 and op>0:
   poly([wrist+v*(a*(.55+.45*op))+n*(b*(.25+.75*op)+5*(1-op)) for a,b in BLAST_PALM],BLACK)
  else:
   original=np.array(IDLE[4 if side==0 else 6]);original_elbow=np.array(IDLE[3 if side==0 else 5])
   angle=math.atan2(v[1],v[0])-math.atan2(*(original-original_elbow)[::-1])
   for p in IDENTITY['fists'][side]:poly([wrist+turn(np.array(q)-original,angle)for q in p],BLACK)
  if pointer:
   for offset,reach in [(-9,38),(3,33)]:stroke([wrist+n*offset,wrist+n*offset+v*reach],7,BLACK)
  cuff=wrist-v*23
  poly([cuff-v*9+n*20,cuff+v*9+n*20,cuff+v*10-n*20,cuff-v*10-n*20],BLUE)
 def foot(knee,ankle,side):
  v=ankle-knee;angle=max(-.45,min(.45,math.atan2(v[1],v[0])-math.pi/2))
  if 'rearPitch' in view:angle=view['rearPitch' if side==0 else 'frontPitch']
  elif kind in ('idle','coil','gather','sweep','cast','up','down','land') or kind.startswith('blast-'):angle=0
  original=np.array(IDLE[8 if side==0 else 10])
  stroke([ankle,ankle+turn(np.array((0,19)),angle)],38,BLACK)
  # Same rounded toe, sole and ankle-band contours as the approved master.
  for p in IDENTITY['boots'][side]:poly([ankle+turn(np.array(q)-original,angle)for q in p],BLACK)
  for p in IDENTITY['bands'][side]:poly([ankle+turn(np.array(q)-original,angle)for q in p],BLUE)
 # Rear leg/arm, body and near arm are painted in that order.
 limb(hip+(-15,0),fk,fa,[30,24,23]);foot(fk,fa,0)
 limb(far,fe,fw,[24,23,17]);hand(fe,fw,side=0)
 limb(hip+(15,0),nk,na,[34,25,23]);foot(nk,na,1)
 stroke([torso((357,362)),head+(-14,24)],28,BLACK)
 body=[(290,372),(303,355),(327,345),(352,351),(383,368),(417,395),(402,425),(379,463),(391,490),(417,516),(380,539),(351,535),(313,539),(280,520),(309,486),(321,456),(321,421),(301,400)]
 poly([torso(v) if v[1]<456 else hipmap(v) for v in body],BLACK)
 # Original lapel, flaps and double blue waist contours are directly redrawn.
 for p in IDENTITY['orange']:
  fn=torso if np.mean(p,axis=0)[1]<455 else hipmap
  poly([fn(v) for v in p],ORANGE)
 back=view.get('back',0)
 if back>0:
  panel=[(306,380),(327,356),(350,359),(390,380),(399,417),(376,459),(327,456),(318,419)]
  poly([torso((354+(x-354)*back,y)) for x,y in panel],ORANGE)
 for p in IDENTITY['waist']:poly([hipmap(v) for v in p],BLUE)
 angle=max(-.18,min(.18,trunk*.35))
 for p in IDENTITY['head']:poly([head+turn(np.array(v)-np.array(IDLE[2]),angle)for v in p],BLACK)
 for p in IDENTITY['eye']:poly([head+turn(np.array(v)-np.array(IDLE[2]),angle)for v in p],'#f5f4ec')
 limb(near,ne,nw,[24,21,17]);hand(ne,nw,kind in ('cast','up','down'))
 return im.resize((720,720),Image.Resampling.LANCZOS)

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--studies',action='store_true');ap.add_argument('--keys',action='store_true');args=ap.parse_args()
 if args.studies:
  dest=Path(tempfile.gettempdir())/'sokidan-master-motion/studies';dest.mkdir(parents=True,exist_ok=True)
  mapping={'coil':4,'gather':10,'sweep':20,'cast':33,'up':41,'down':60,'hit-up':41,'blown':73}
  for name,n in mapping.items():
   ref=Image.open(HERE/f'tracking-reference/game-{n:02}.webp').convert('RGBA')
   pair=Image.new('RGBA',(1360,720),'#687b85');pair.alpha_composite(ref,(0,180));pair.alpha_composite(draw(POSES[name],name,True),(640,0));pair.convert('RGB').save(dest/f'{name}.jpg')
  print(dest);return
 OUT.mkdir(exist_ok=True)
 for name,points in POSES.items():draw(points,name).save(OUT/f'{name}.webp',lossless=True,exact=True)
 if args.keys:return
 keys=[(0,'idle'),(.15,'coil'),(.40,'gather'),(.53,'gather'),(.74,'sweep'),(1,'cast')]
 prep=[]
 for i in range(31):
  t=i/30
  for j in range(1,len(keys)):
   if t<=keys[j][0]+1e-7:
    a,an=keys[j-1];b,bn=keys[j];p=blend(POSES[an],POSES[bn],(t-a)/(b-a));break
  draw(p,bn).save(OUT/f'prep-{i:02}.webp',lossless=True,exact=True)
  prep.append(dict(time=t,wrist=p[6]))
 control=['cast','up','down'];victims=['idle','hit-front','hit-up','hit-down','hit-side','blown']
 names=control+victims+['land']
 transitions=[]
 for a in names:
  for b in names:
   if a==b:continue
   if not(a in control and b in control+['idle'] or a in victims and b in victims[1:] or a=='blown' and b=='land' or a=='land' and b=='idle'):continue
   transitions.append([a,b])
   for i in range(1,4):draw(blend(POSES[a],POSES[b],i/4),b).save(OUT/f'between-{a}-{b}-{i}.webp',lossless=True,exact=True)
 (OUT/'motion.json').write_text(json.dumps(dict(canvas=[720,720],anchor=[360,718],master=str(MASTER.relative_to(HERE.parent)),method='Complete vector-contour redraws of the approved master; no raster limb edits, no runtime skeleton',prep=prep,transitions=transitions,poses=POSES),ensure_ascii=False,indent=2),encoding='utf-8')

if __name__=='__main__':main()
