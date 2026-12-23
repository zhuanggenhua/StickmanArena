"""Bake whole-body in-between drawings; never transform or splice source limbs."""
import json
from pathlib import Path
from draw_stickman import POSES,draw_pose,ART

def blend(a,b,u):
    u=u*u*(3-2*u)
    return [(x+(p-x)*u,y+(q-y)*u) for (x,y),(p,q) in zip(a,b)]

def cel(name,points,style):
    original=POSES[style]
    POSES[style]=points
    draw_pose(style).save(ART/(name+".webp"),lossless=True,exact=True)
    POSES[style]=original

keys=[(0,"ki-idle"),(.15,"ki-coil"),(.40,"ki-gather"),(.53,"ki-gather"),(.74,"ki-sweep"),(1,"ki-cast")]
register=[]
for i in range(31):
    t=i/30
    for j in range(1,len(keys)):
        if t<=keys[j][0]+1e-7:
            a,an=keys[j-1];b,bn=keys[j];p=blend(POSES[an],POSES[bn],(t-a)/(b-a));break
    cel(f"ki-prep-{i:02}",p,bn)
    register.append(dict(time=t,wrist=p[6]))

names=["ki-cast","ki-guide-up","ki-guide-down","ki-idle","ki-hit-front","ki-hit-up","ki-hit-down","ki-hit-side","ki-blown","dodge"]
for a in names:
    for b in names:
        if a==b:continue
        # Control transitions, hit-direction transitions, and landing recovery.
        allowed=(a in names[:3] and b in names[:4]) or (a in names[3:9] and b in names[4:9]) or (a=="ki-blown" and b=="dodge") or (a=="dodge" and b=="ki-idle")
        if not allowed:continue
        for i in range(1,4):cel(f"ki-between-{a}-{b}-{i}",blend(POSES[a],POSES[b],i/4),b)
(ART/"ki-prep.json").write_text(json.dumps(register,indent=2),encoding="utf-8")
