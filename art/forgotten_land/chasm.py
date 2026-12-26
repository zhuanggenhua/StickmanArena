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
            nd.inputs[2].default_value=120
for c in list(S.collection.children):
    if c.name[:2] in ('10','20','30'):
        for o in list(c.objects): bpy.data.objects.remove(o,do_unlink=True)
        bpy.data.collections.remove(c)
G=main.users_collection[0]
for old in (main,detail,route):bpy.data.objects.remove(old,do_unlink=True)
S.name='遗忘之地  /  英雄之旅 · 路线构图'
from chasm_layout import points,edges
cam=camera('横向  /  断剑峡',(0,-64,45),(0,0,0),50)
cam.data.type='ORTHO';cam.data.ortho_scale=50
S.camera=cam
S.view_settings.exposure=-.14
sun((-8,-4,14),.78,.41,(.59,.76,1.0))
S.name='英雄之旅  /  断剑峡'
random.seed(412)
# Recessed sections of the valley retain only their broad silhouettes.
group('10  |  Hollow valley')
for i in range(41):
    spire(R(-35,35),R(23,43),R(-11,3),R(1,5),R(-.3,.3))
viaduct(-32,23,-7,9,3,.13,1.4)
viaduct(9,27,-8,10,3,-.08,1.3)
for a in range(36):
    chip(R(0.3,8.8),R(-21,18),R(-11,-2),R(.085,.56),F)
done('Faded causeway')
group('15  |  Memory')
hero(1,21.4,6,-.03,1.12,-.68)
# Carved cliff profiles, interrupted buttresses and scattered ochre grass.
earth=stone('Lichen',(.137,.195,.185))
ivy=stone('Cedar',(.026,.116,.095))
sage=stone('Pale cedar',(.129,.238,.194))
slate=stone('Serpentinite',(.059,.115,.131))
ochre=stone('Ochre',(.65,.209,.025))
silk=stone('Brocade',(.62,.029,.013))
brown=stone('Timber',(.18,.079,.031))
brass=stone('Bronze',(.82,.49,.12),.28,.64)
blue=stone('Deep sheen',(.031,.123,.189),.35,.32)
lightsteel=stone('Sharpened silver',(.648,.771,.78),.34,.42)
amber=glow('Gold enamel',(1,.52,.065),2.35)
group('20  |  The broken city')
left=[(-32,-27),(-17,-22),(-15,-14),(-8,-11),(-4.6,-10.85),(-2.6,-8.9),(-1.6,-5.75),(-2.1,-3.54),(-.4,-1.9),(.16,2.26),(-2.41,4.59),(-2.05,7.35),(-5.3,11),(-9.7,10.5),(-15.2,12.2),(-20,8),(-31,13)]
right=[(8.9,2.37),(9,-1.3),(10.45,-3.1),(9.37,-6.51),(13,-8.6),(15.46,-8.42),(18,-12.9),(23,-13.3),(32,-24),(32,14),(21.2,12.6),(17,10.9),(13.7,9.95),(11.1,7.51),(11.2,5.6)]
for outline in [left,right]:
    prism(outline,-18,-.18,slate)
    prism(outline,-.25,-.04,earth)
    for i,(x,y) in enumerate(outline):
        dx,dy=outline[(i+1)%len(outline)];n=ceil(hypot(dx-x,dy-y)/.77)
        for t in range(n):
            u=x+(dx-x)*t/n;v=y+(dy-y)*t/n
            w=R(.48,1.05);z=R(-2.8,.06)
            pole((u,v,-19),(u,v,z),w*1.34,pick([B,D,F,slate]),w,6)
            if t%3==0:box(u,v,z-1.45,.91,1.26,.39,C)
done('Faults and escarpments',.025)
# Road stones follow the actual polylines. Avoid placing vegetation on routes.
roads=list(edges())
def gap(x,y):
    best=100
    for _,__,line in roads:
        for (a,b),(c,d) in zip(line,line[1:]):
            u=c-a;v=d-b;t=max(0,min(1,((x-a)*u+(y-b)*v)/(u*u+v*v)))
            best=min(best,hypot(x-a-u*t,y-b-v*t))
    return best
def inside(x,y,r):
    return sum(1 for (a,b),(c,d) in zip(r,r[1:]+r[:1]) if ((b>y)!=(d>y)) and x<a+(y-b)*(c-a)/(d-b))%2
for i in range(1270):
    x,y=R(-26,26),R(-17,13)
    if not(inside(x,y,left) or inside(x,y,right)) or gap(x,y)<1.42 or (abs(x-20)<3.57 and abs(y+.6)<2.94) or hypot(x+8,y+6.76)<2.89:continue
    w=R(.23,1.41)
    if i%5==0:
        chip(x,y,.042,w*.66,pick([C,F,D,slate]))
    else:
        box(0,0,0,w,w*R(.47,.92),.19,pick([D,B,earth,earth,slate]),tr(x,y,R(-.12,-.036))@rot(0,0,R(-.12,.12)))
    if i%3==0:
        for j in range(11):
            s=R(-.2,.21);u=x+R(-.29,.29);v=y+R(-.29,.29)
            add([(u-.041,v,.012),(u+.05,v,.012),(u+s,v-.09,R(.25,.73))],[(0,1,2)],pick([sage,earth,ochre,M]))
done('Fractured slate and meadow',.013)

group('30  |  Stone roads')
def pavement(seq):
    # Join the paving along the bisector at each bend.
    verts=[]
    for (x,y),(X,Y) in zip(seq,seq[1:]):
        n=max(1,round(hypot(X-x,Y-y)/.7))
        for j in range(n):verts.append(V((x+(X-x)*j/n,y+(Y-y)*j/n)))
    verts.append(V(seq[-1]))
    directions=[(b-a).normalized() for a,b in zip(verts,verts[1:])]
    normals=[]
    for j in range(len(verts)):
        u=directions[max(0,j-1)];v=directions[min(j,len(directions)-1)]
        t=(u+v).normalized()
        normals.append(V((-t.y,t.x))/max(t.dot(u),.7))
    for j,(p,q) in enumerate(zip(verts,verts[1:])):
        def course(inner,outer,z,ma):
            a,b=normals[j],normals[j+1]
            prism([p+inner*a,q+inner*b,q+outer*b,p+outer*a],-.145,z,ma)
        course(-1.16,1.16,.048,B)
        split=R(-.29,.34)
        course(-.97,split-.012,.115,pick([C,C,W]))
        course(split+.012,.97,.115,pick([C,C,W]))
        for s in (-1,1):
            course(1.1*s-.1,1.1*s+.1,.133,pick([C,W,W]))
            course(.91*s-.019,.91*s+.019,.144,M)
    done('Paving',.012)
for a,b,line in roads:
    if a!='hilt':pavement(line)
pavement([(-30,-1.2),(-21,-1.2)])
for k,(x,y,_,typ,*_) in points.items():
    if k=='duel':
        pole((x,y,0),(x,y,.141),2.56,B,n=24)
        for r,h,ma in [(2.38,.152,M),(2.27,.162,C),(1.6,.167,D),(1.53,.176,C)]:pole((x,y,.129),(x,y,h),r,ma,n=24)
    elif k=='end':
        for w,h,ma in [(5.85,.16,D),(5.57,.25,M),(5.36,.31,W),(5,.34,D),(4.83,.366,C)]:
            box(x,y,h*.5,w,w*.77,h,ma)
        for a in range(4):
            for j in (0,1):
                box(0,0,0,.09,.61,.046,M,tr(x,y,.373)@rot(0,0,pi*.5*a+pi*.25)@tr(.26*j,1.09+.23*j,0))
        for i in [-1,1]:
            xx=x+2.38*i
            box(xx,y+1.53,.87,.46,.46,1.2,B)
            box(xx,y+1.53,1.42,.48,.48,.13,M)
            orb((xx,y+1.53,1.67),.18,amber,1.23,8)
    elif k not in ('post','hilt'):
        pole((x,y,.05),(x,y,.155),1.32,C,n=8)
done('Stage marks',.018)
# A single sword, snapped off across the ravine. Raised cutting edges,
# a midnight fuller and a swept bronze guard lead the eye to the east bank.
group('35  |  The sword bridge')
reset(tr(0,.68,.17))
prism([(-1,-1.62),(8.73,-1.62),(12.66,0),(8.73,1.62),(-1,1.62)],-.64,0,lightsteel)
prism([(-1,-1.21),(8.84,-1.21),(12.29,0),(8.84,1.21),(-1,1.21)],-.08,.08,blue)
prism([(-1,-.37),(9,-.37),(10.88,0),(9,.37),(-1,.37)],.074,.114,B)
for side in (-1,1):
    box(4.11,side*.47,.12,9.56,.09,.044,brass)
    pts=[(-1.56,.0),(-.03,.0),(-.47,3.13),(.48,4.55),(-1.06,4.07),(-1.91,2.26)]
    prism([(a,b*side) for a,b in pts][::side],-.36,.26,brass)
    prism([(a,.9*b*side) for a,b in [(-1.38,.5),(-.36,.6),(-.7,3),(-.15,4.3),(-1.34,3.3)]][::side],.26,.33,slate)
for xx in [1.1,4.35,7.6]:
    prism([(xx-.48,0),(xx,-.25),(xx+.48,0),(xx,.25)],.124,.17,amber)
box(-3.23,0,.032,4.52,.94,.32,brown)
for j in range(10):box(-5.21+j*.38,0,.16,.093,.99,.13,brass)
for sz,h,ma in [(1.51,.34,brass),(1.2,.405,slate),(.82,.46,M),(.64,.48,blue)]:
    pole((-.97,0,.24),(-.97,0,h),sz,ma,n=8)
pole((-5.77,0,-.03),(-5.77,0,.36),.76,M,n=6)
done('Giant fallen blade',.041)
group('40  |  The hill market')
reset(tr(-10.5,9.16,.04)@rot(0,0,-.24))
for x in (-2.14,2.14):
    pole((x,0,0),(x,0,2.73),.11,brown)
    pole((x,1.8,0),(x,1.8,2.76),.11,brown)
for i in range(11):
    x=-2.42+i*.44
    for j in range(6):
        bend=lambda y: 2.12+.82*sin((y+.52)*pi/3.4)
        y=-.56+j*.49
        add([(u,v,bend(v)) for u,v in [(x,y),(x+.44,y),(x+.44,y+.49),(x,y+.49)]],[(0,1,2,3)],silk if i%3 else W)
    box(x+.22,-.57,1.98,.442,.056,.31,silk if i%3 else W)
box(0,.23,.58,4,.84,1.1,brown)
for j in range(18):orb((R(-1.98,1.98),R(.08,.59),1.28),R(.12,.23),pick([W,brass,ochre]),1,8)
for j in [-1,1]:orb((j*1.94,-.42,1.39),.21,amber,1.43)
done('Travelling vendor',.025)

group('42  |  Ruined colonnade')
def column(x,y,h,w):
    reset(tr(x,y,.01))
    box(0,0,.16,2.28*w,2.28*w,.34,C)
    pole((0,0,.34),(0,0,.55),w,W,n=12)
    pole((0,0,.55),(0,0,h),w*.83,C,w*.67,12)
    for a in (.58,h-.21):pole((0,0,a),(0,0,a+.14),w*.86,M,n=12)
    if h>=3.6:box(0,0,h,2*w,2*w,.39,W)
    done('Weathered pillar',.029)
for p in [(-24,3,3.9,1.24),(-20.83,3,2,.83),(-19.62,6.77,5.2,.85),(-7.3,8.7,1.68,.9),(-5.02,8.7,3.2,.77),(-4.6,5.53,1.21,.58),(-3.4,5.2,2.27,.83),(11.38,-4.28,2.46,.74),(14.51,-5.02,1.31,.77),(20.58,-6.96,2.5,1.01),(-12,-10.9,1.68,.73)]:
    column(*p)
for x,y,a,h in [(-9.78,-5.42,-.4,3.22),(-6.36,-5.14,.3,2.19),(-16.06,-3.28,.78,1.49)]:
    reset(tr(x,y,0)@rot(0,0,a))
    pole((0,0,0),(0,0,h),.065,D)
    for j in range(8):
        t=j/8
        q=lambda k: (1.93*k,.24*sin(9*k),h-.38*k+.12*sin(6*k))
        v=q(t);w=q(t+.125)
        add([v,w,(w[0],w[1],w[2]-.84+.39*t),(v[0],v[1],v[2]-.87+.39*t)],[(0,1,2,3)],silk)
    done('Torn standard')
reset(tr(15.48,6.76,0)@rot(0,0,.24))
for j,h in enumerate([1.52,3.38,1.3]):
    box(j-1,0,h/2,.88,.62,h,D)
    box(j-1,-.327,h*.56,.085,.04,.65*h,amber)
    box(j-1,0,h,.9,.65,.1,M)
done('Nameless tomb',.026)
group('47  |  Copper leaves')
def tree(x,y,z,t):
    reset(tr(x,y,z)@scale(t))
    pole((0,0,-.19),(.25,.18,2.42),.25,brown,.126,8)
    for i in range(7):
        a=i*tau/7;ex=1.28*cos(a);ey=1.28*sin(a);ez=R(2.64,3.75)
        pole((.14,.12,1.4),(ex,ey,ez),.114,brown,.048,6)
        for j in range(5):
            orb((ex+R(-.67,.67),ey+R(-.47,.47),ez+R(-.49,.51)),R(.58,1.22),pick([ochre,silk,ochre,rustleaf]),.6,7)
    done('Burnished tree')
rustleaf=stone('Fallen leaves',(.89,.406,.038))
for x,y,t in [(-24.25,6.3,1.29),(-15.92,8.88,.77),(-3,6.89,.53),(12.81,-6.48,.79),(23.8,2.21,1.15),(-24,-9.4,1.05)]:
    tree(x,y,0,t)
    for j in range(106):
        u=x+R(-3,3);v=y+R(-3,3)
        if inside(u,v,left) or inside(u,v,right):chip(u,v,.159,R(.025,.107),pick([silk,ochre,rustleaf]))
    done('Loose leaves')
for _ in range(113):
    chip(R(-2.4,10.64),R(-11,15),R(-4,2),R(.012,.059),pick([frost,gold]))
done('Motes')
bpy.context.view_layer.update()
def project(q):
    u,v,_=world_to_camera_view(S,cam,V((q[0],q[1],.17)))
    return [round(u*1920,2),round((1-v)*1080,2)]
data={k:project(p)+p[2:6]+[{link:[project(q) for q in pts] for link,pts in p[6].items()}] for k,p in points.items()}
for o in S.objects:
    if o.type=='MESH':
        assert not o.data.validate(),o.name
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
S.cycles.samples=4 if draft else 24
S.render.resolution_percentage=55 if draft else 100
if not draft:
    bpy.context.preferences.filepaths.save_version=0
    S.render.filepath='//preview/Chasm.png'
    bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Chasm.blend'),compress=True)
    (folder/'preview'/'chasm.js').write_text('const chasm = '+json.dumps(data,ensure_ascii=False)+';\n',encoding='utf-8')
S.render.filepath=str(folder/('ChasmDraft.png' if draft else 'preview/Chasm.png'))
bpy.ops.render.render(write_still=True)
