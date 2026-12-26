"""Build an independent route study from the studio set. Run with Blender 4.4 in background."""
from pathlib import Path
import json
from bpy_extras.object_utils import world_to_camera_view

# Reuse the project's material, geometry and set definitions without invoking the
# stage/character build, the timeline setup or the studio's save and render step.
folder=Path(__file__).resolve().parent
source,sep,_=(folder/'studio.py').read_text(encoding='utf-8-sig').partition("include('walk')")
assert sep and "include('world')" in source
exec(compile(source,'studio.py','exec'),globals())
include('post')
# This camera looks down the entire span. Keep the last playable bridges
# legible while retaining the deep fog under the supports.
for mat in bpy.data.materials:
    if not mat.use_nodes:continue
    for nd in mat.node_tree.nodes:
        if nd.type=='MAP_RANGE' and nd.inputs[2].default_value==89:
            nd.inputs[2].default_value=144
for c in list(S.collection.children):
    if c.name[:2] in ('10','20','30'):
        for o in list(c.objects): bpy.data.objects.remove(o,do_unlink=True)
        bpy.data.collections.remove(c)
G=main.users_collection[0]
for old in (main,detail,route):bpy.data.objects.remove(old,do_unlink=True)
S.name='遗忘之地  /  英雄之旅 · 路线构图'
cam=camera('04   The journey | 前路',(0,-32,32),(0,16,0),37.68)
S.camera=cam
S.view_settings.exposure=0.02
random.seed(637)
# x, y, height, platform radius, forward links
stops={"start":[0,0,0,3.85,["west","east"]],
       "west":[-8.8,6.9,0.2,2.8,["market","wander"]],
       "east":[7.5,6,0,2.85,["wander","rival"]],
       "market":[-13.3,14.8,0.6,2.75,["crossing"]],
       "wander":[-1.5,13.7,0,2.55,["crossing"]],
       "rival":[11.5,14.7,0.93,2.95,["refuge"]],
       "crossing":[-5.4,22.3,0.7,3.1,["trial","ruins"]],
       "refuge":[14.3,23.2,0.76,2.8,["ruins"]],
       "trial":[-10.6,31.2,1.35,3,["end"]],
       "ruins":[5.35,30.8,1.16,3,["end"]],
       "end":[-0.72,40,1.8,3.85,[]]}
group('12  |  Fragments of past performances')
for j in range(40):
    x=R(-45,45)
    y=R(44,68)
    spire(x,y,R(-3,9) if abs(x)>7 else R(-6,0),R(1.5,4.5),R(-.31,.28))
for side in (-1,1):
    for j in range(19):
        spire(side*R(21,36),R(4,42),R(-8,5),R(1.25,4.4),R(-.23,.23))
    for j in range(9):
        spire(side*R(13,23),R(26,46),R(-9,-1),R(.96,3.6),R(-.42,.42))
    for j in range(85):
        size=R(.05,.52) if j%8 else R(.5,1.1)
        chip(side*R(14,23),R(-3,44),R(-10,4),size,pick([B,C,F,W]))
done('Ruins at the edge of the mist')
viaduct(-36,26,-4,6.3,4,.12,1.16)
viaduct(19,12,-4.5,6.9,3,-.13,1.52)
viaduct(-39,44,1.5,8,4,-.09,1.32)
viaduct(8,44,0,8,4,.16,1.41)
done('Abandoned passages')
group('20  |  Heroes')
for j,(x,y,z,k,a) in enumerate([(-17.9,5.6,-2.7,1.21,.93),(19.7,6.1,-2.1,1.12,-.72),(-18.7,25,-2,.87,.84),(19.8,30,-2.3,.81,-.84),(-7.6,41,-1,.7,.58),(7.7,42,-1,.7,-.64)]):
    hero(j+1,x,y,z,k,a)

group('30  |  Bridges')
def bridge(label,p,q):
    x,y,z,r=p[:4]; X,Y,Z,r2=q[:4]
    a=atan2(Y-y,X-x);length=hypot(Y-y,X-x)
    start=r*.82;end=length-r2*.82
    n=max(5,round((end-start)/.56)); step=(end-start)/n
    w=2.16
    reset(tr(x,y,z-.09)@rot(0,0,a))
    for i in range(n):
        u=start+(i+.5)*step
        h=(Z-z)*i/(n-1)
        box(u,0,h-.15,step-.009,w,.3,pick([C,W,C]))
        box(u,0,h-.49,step,w-.2,.45,B)
        box(u,0,h-.78,step,w+.04,.17,D)
        for side in [-1,1]:
            box(u,side*(w*.5-.092),h+.036,step-.01,.204,.087,W)
            box(u,side*(w*.5-.245),h+.011,step-.012,.046,.016,M)
            if i in (1,n-2) or (i==n//2 and n>12):
                box(u,side*(w*.5-.105),h+.19,.265,.27,.48,B)
                box(u,side*(w*.5-.105),h+.45,.32,.32,.066,W)
                box(u,side*(w*.5-.105),h+.509,.22,.22,.068,M)
    rad=(length-r*.79-r2*.79)/2
    arch((start+end)*.5,0,(Z-z)*.5-1.32-rad,rad,.46,1.72,C,1,18)
    done(label,.018)
for key,p in stops.items():
    for dest in p[4]:
        bridge(key+'  to  '+dest,p,stops[dest])
bridge('Arrival',[0,-11,-1,2],stops['start'])

group('40  |  Stages')
def platform(key,p):
    x,y,z,r=p[:4]
    reset(tr(x,y,z))
    for width,alt,depth,mat in [(.73,-1.4,20,D),(.8,-1.36,.53,C),(.89,-1.04,.39,B),(.98,-.86,.27,W),(.94,-.42,.49,D),(.99,-.38,.13,M),(1,-.19,.21,C),(.95,0,.2,W),(.79,.024,.055,B),(.755,.037,.05,M),(.73,.051,.043,C)]:
        pole((0,0,alt-depth),(0,0,alt),width*r,mat,n=12)
    for i in range(12):
        m=rot(0,0,i*tau/12+pi/12)
        box(.706*r,0,-9,.12*r,.49,15.5,B,m)
        box(.706*r,0,-3.5,.135*r,.16,3.4,C,m)
        box(.84*r,0,.025,.26,.078,.047,M,m)
    for j in range(21):
        t=R(0,tau);k=r*R(.76,.98)
        chip(k*cos(t),k*sin(t),.06,R(.024,.105),pick([W,D,C]))
    done('Stage  /  '+key,.022)
for k,v in stops.items():platform(k,v)

group('45  |  The threshold')
x,y,z,r,_=stops['end']
reset(tr(x,y+1.26,z))
gate=glow('Curtain of light',(1,.512,.105),6.12)
arch(0,0,2.1,1.36,.57,1.05,W,1,18)
arch(0,-.51,2.1,1.28,.076,.12,M,1,24)
arch(0,0,2.1,1.19,.08,.18,gate,1,24)
for side in (-1,1):
    for dx,w,h,ma in [(1.65,.62,2.17,W),(2.11,.33,3.93,B),(2.51,.23,2.8,C),(1.25,.08,2.14,gate)]:
        box(side*dx,0,h*.5,w,.83,h,ma)
    for h in (.26,1.92,2.11):box(side*1.86,0,h,1.4,1.22,.124,M)
    pole((side*2.11,0,3.94),(side*2.11,0,4.65),.22,M,.02,4)
for i in range(38):
    dx=R(-1,1);ht=R(.46,3.13-.73*dx*dx)
    box(dx,.11,ht*.5,R(.015,.076),.04,ht,gate if i%3 else W)
done('The luminous arch',.018)
group('46  |  Encounters')
rust=stone('Faded ochre',(.76,.266,.052))
teal=stone('Deep teal',(.02,.134,.156))
def banner(x,y,h,ma):
    pole((x,y,.026),(x,y,h+.18),.046,B,n=8)
    pole((x,y,h+.17),(x,y,h+.51),.096,M,.007,6)
    pole((x-.55,y,h),(x+.55,y,h),.046,M,n=8)
    for i in range(6):
        v=[]
        for a in (i,i+1):
            for b in (-1,1):
                v.append((x+.425*b+.093*sin(a*.76),y-.08*sin(a*.94)-a*.042,h-.25*a+.07*b*sin(.86*a)))
        add(v,[(0,1,3,2)],ma if i!=4 else M)
def props(key,kind):
    x,y,z,r,_=stops[key];reset(tr(x,y,z))
    if kind=='shop':
        for side in (-1,1):
            pole((side*1.37,1,.04),(side*1.37,1,2.07),.073,D,n=8)
            pole((side*1.37,-.1,.04),(side*1.37,-.1,1.56),.058,B,n=8)
            box(side*1.43,-.07,1.31,.23,.17,.29,gold)
        for j in range(9):
            X=(j-4)*.347
            box(X,.87,1.86,.347,2.22,.107,teal if j%2==0 else W, tr(0,.87,1.86)@rot(.33,0,0)@tr(0,-.87,-1.86))
            box(X,-.17,1.34,.345,.09,.33,teal if j%2==0 else W)
        box(0,-.23,.416,2.54,.58,.7,D)
        box(0,-.23,.8,2.67,.64,.085,M)
        for i in range(12):orb((R(-1.1,1.1),-.27,.91),.122,pick([W,rust,gold]),1,8)
    elif kind=='fight':
        for side in (-1,1):
            banner(side*1.43,.48,2.29,red if key in ('rival','trial') else rust)
            box(side*1.43,.48,.19,.6,.57,.35,D)
    else:
        for j in range(3):
            u=(j-1)*.8
            h=[.8,1.54,1.11][j]
            box(u,1.09,h/2,.57,.62,h,D)
            box(u,1.09,h,.62,.65,.08,M)
            box(u,.749,h*.53,.073,.05,h*.71,gold)
        for j in range(28):
            orb((R(-1.54,1.54),R(.25,1.6),R(.41,2.27)),R(.014,.054),gold,1,6)
    done('Encounter  /  '+key,.018)
for k in ('market','refuge'):props(k,'shop')
for k in ('west','east','crossing','rival','trial'):props(k,'fight')
for k in ('wander','ruins'):props(k,'story')
bpy.context.view_layer.update()
data={}
for k,p in stops.items():
    x,y,z,_,links=p
    u,v,d=world_to_camera_view(S,cam,V((x,y,z+.075)))
    data[k]=[round(u*1920,2),round((1-v)*1080,2),links]
print('MAP',json.dumps(data),flush=True)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.shading.color_type='MATERIAL'
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(dev.type=='OPTIX' for dev in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for dev in prefs.devices:dev.use=dev.type=='OPTIX'
    S.cycles.device='GPU'
draft='draft' in sys.argv
S.cycles.samples=4 if draft else 18
S.render.resolution_percentage=55 if draft else 100
if not draft:
    bpy.context.preferences.filepaths.save_version=0
    S.render.filepath='//preview/Journey.png'
    bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Journey.blend'),compress=True)
    (folder/'preview'/'stages.js').write_text('const stages = '+json.dumps(data,ensure_ascii=False,indent=None).replace('], "','],\n  "')+';\n',encoding='utf-8')
S.render.filepath=str(folder/('RouteStudy.png' if draft else 'preview/Journey.png'))
bpy.ops.render.render(write_still=True)
if not draft:
    G.hide_render=True
    S.render.filepath=str(folder/'preview'/'Veiled.png')
    bpy.ops.render.render(write_still=True)
