"""Railway chapter, original oblique horizontal route. Run Blender 4.4 -b --factory-startup -P rail.py."""
from pathlib import Path
import json
from bpy_extras.object_utils import world_to_camera_view
home=Path(__file__).resolve().parent
src=(home/'studio.py').read_text(encoding='utf-8-sig').split("include('world')")[0]
exec(compile(src,'studio.py','exec'),globals())
random.seed(380)
for o in (main,detail,route):bpy.data.objects.remove(o,do_unlink=True)
S.name='旧城车站'
cam=camera('Station | 黄昏',(0,-101,78),(0,0,0),82)
S.camera=cam
S.view_settings.exposure=-.1
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.54,.48,.42,1)
for ob in S.objects:
    if ob.type=='LIGHT':
        ob.rotation_euler=V((-8,4,-9)).to_track_quat('-Z','Y').to_euler()
        ob.data.color=(1,.78,.515);ob.data.energy=7.8
def paint(name,rgb):
    return stone(name,tuple(int(rgb[k:k+2],16)/255 for k in [0,2,4]),fog=False,grain=.6)
sand=paint('沙城','b09062')
buff=paint('车站砖','aa6940')
och=paint('陶砖','924027')
tar=paint('煤','161517')
verd=paint('旧铜','164843')
metal=paint('机车钢','282324')
ebony=paint('深棕','371e14')
ballast=paint('道床','55402d')
paper=paint('漆皮','f7cd80')
seedling=paint('绿叶','475520')
lime=paint('黄绿','9a8e2d')
saffron=paint('枫叶','d34807')
glazing=paint('玻璃','09161d')
amber=glow('灯笼',(1,.46,.094),3)
cream=glow('旧车灯',(1,.68,.25),6)
haze=glow('尘雾',(1.25,.97,.69))
xlim=38
def slab(x,y,z,u,v,m,t=.22): box(x,y,z-t*.5,u,v,t,m)
group('00  /  Canyon')
slab(0,0,-13,240,240,haze)
done('Dusty light')
# Two terraces form one continuous station yard. The lower headshunt crosses the washout.
def bluff(poly,z):
    prism(poly,-12.8,z-.7,ballast)
    prism(poly,z-.7,z-.31,buff)
    prism(poly,z-.31,z,sand)
    for (x,y),(X,Y) in zip(poly,poly[1:]+poly[:1]):
        n=ceil(hypot(X-x,Y-y)/.64)
        for i in range(n):
            u=i/n
            box(x+(X-x)*u,y+(Y-y)*u,R(-6.7,-5.1),R(.51,1.2),R(.51,1.1),R(7.8,9.2),pick([buff,och,ballast]))
bluff([(-39,-9),(-21,-9),(-17,-11),(-7,-12.5),(-2,-11.9),(1,-6),(6,-4.3),(13,-7.3),(21,-5.2),(37,-6),(37,23),(12,26),(-8,29),(-34,30)],-.2)
bluff([(-33,-21),(-23,-15),(-15,-17),(-1,-19),(14,-16),(25,-12),(36,-13),(36,-25),(-40,-25)],-2)
done('Split escarpment')
group('12  /  Track')
stops={
'start':(-22.4,-.5,['pilot'],'起点','旧城西口','最后一班车早已驶离。向右走到道岔，能看清两边的去处。'),
'pilot':(-15.4,-.5,['bazaar','shed'],'杂兵','道岔','站台上的商人先于舞装出现。低处的旧线能绕开巡守。'),
'bazaar':(-7.7,8.45,['duel'],'商人','行李寄存处','一名落败的人形靠着行李箱摆摊。接下来要迎战一位舞装。'),
'shed':(-6.1,-8.7,['rest','watch'],'遭遇','旧候车亭','候车亭前可以抄近道去钟楼，也可以从外侧绕到旧铁桥。'),
'duel':(5.4,8.7,['rest'],'舞装','上行月台','空旷的站台上只剩一位等待对手的舞装。'),
'watch':(4.1,-11.3,['rest'],'杂兵','旧铁桥','巡守还在检查一张早就作废的车票。'),
'rest':(14.15,.45,['end'],'遭遇','钟楼下','两条线在这里会合。守门的人形给了你一次歇脚的机会。'),
'end':(22.45,.45,[],'守关舞装','东隧道','隧道尽头的舞装守着通往下一幕的出口。')}
curves={
('pilot','bazaar'):[(-13.2,.75),(-11.4,6.75)],
('pilot','shed'):[(-12.4,-1.65),(-12.8,-8)],
('bazaar','duel'):[(-3,8.65),(.7,8.7)],
('duel','rest'):[(11.25,8.6),(10.6,1.18)],
('shed','rest'):[(4.2,-8.15),(7.3,-.82)],
('shed','watch'):[(-1,-8.97),(.2,-11.3)],
('watch','rest'):[(14.1,-11.15),(11.3,-1.54)]}
def spline(a,b):
    p,q=V(stops[a][:2]),V(stops[b][:2])
    if (a,b) not in curves:return [p,q]
    l,r=map(V,curves[a,b])
    return [p*(1-t)**3+3*l*t*(1-t)**2+3*r*t*t*(1-t)+q*t**3 for t in [i/24 for i in range(25)]]
def track(points):
    total=0; next_tie=0
    for p,q in zip(points,points[1:]):
        d=q-p; h=d.length
        a=atan2(d.y,d.x)
        reset(tr(*p)@rot(0,0,a))
        slab(h/2,0,-.085,h+.04,2.38,ballast,.31)
        slab(h/2,0,-.39,h+.045,2.08,metal,.25)
        for j in (-1,1):
            box(h/2,.677*j,.075,h+.025,.105,.132,tar)
            box(h/2,.677*j,.147,h+.025,.094,.025,paper)
            if p.x>-2.5 and p.y<-6.15:
                box(h/2,1.07*j,-.46,h+.12,.13,.52,och)
        while next_tie<total+h:
            box(next_tie-total,0,-.024,.26,1.925,.14,pick([ebony,metal]))
            next_tie+=.52
        total+=h
        done('Rail',0)
links={}
for key,stop in stops.items():
    for dest in stop[2]:
        points=spline(key,dest)
        links[key,dest]=points
        track(points)
track([V((-34,-.5)),V(stops['start'][:2])])
track([V(stops['end'][:2]),V((36,.45))])
for x,y in [(-1,-9.69),(4.1,-11.3),(9.64,-8.53),(2,-6.9),(7,-4.3)]:
    box(x,y,-6.3,1.1,1.96,11.64,ballast)
    box(x,y,-.88,1.56,2.72,.53,och)
    for j in (-1,1):pole((x,y,-4),(x+2*j,y,-.7),.115,och,n=5)
done('Iron trestles',.03)
group('22  /  Sundown')
def house(x,y,w,d,h,face,z=-.17,roof=verd):
    reset(tr(x,y,z))
    box(0,0,h*.5,w,d,h,face)
    slab(0,0,h+.23,w+.44,d+.49,paper)
    slab(0,0,h+.56,w+.34,d+.36,roof,.32)
    for j in (-1,1):
        box(j*(w/2-.12),-d*.5,h*.5,.29,.23,h,sand)
    l=max(2,round(w/1.65))
    for i in range(l):
        X=((i+.5)/l-.5)*w
        for b in range(max(1,int(h/2.54))):
            Z=h-1.34-2.53*b
            box(X,-d*.5-.02,Z,.85,.12,1.36,pick([glazing,glazing,glazing,amber]))
            box(X,-d*.5-.106,Z-.67,1,.22,.106,paper)
            box(X,-d*.5-.12,Z,.06,.08,1.38,ebony)
    done('Brickwork',.027)
for i in range(20):
    house(-39+i*4.27,R(21,28),R(3.2,4.2),R(4,6),R(4,10),pick([sand,buff,C,och]))
for x,y,w,d,h,m in [(-25,12,8,8,5,och),(-17.8,14,5.8,7,8,buff),(-12,16.6,4.4,4.5,3.46,sand),(9.6,16.5,7.4,5.5,3.47,och),(19,14.5,9,6,4.61,buff),(27,16.5,6,7.4,6.1,och),(-22,-16,7,4,5.1,buff),(-13,-18.5,8,6,4.25,och),(22,-15.4,8,5,4.26,buff)]:
    house(x,y,w,d,h,m,0 if y>0 else -3)
# Wedges of fallen masonry and shadow in the abandoned yard
for j in range(220):
    x=R(-27,27);y=R(-8,18)
    if min((V((x,y))-p).length for path in links.values() for p in path)<1.42:continue
    chip(x,y,-.152,R(.045,.31),pick([och,buff,ballast]))
done('Discarded masonry')
def tree(x,y,h,z=-.2):
    pole((x,y,z),(x,y,z+h*.73),h*.069,ebony,.09)
    m=pick([lime,seedling,saffron])
    for i in range(21):
        a=R(0,tau);r=h*R(0,.29)
        orb((x+r*cos(a),y+r*sin(a),z+h*R(.59,.98)),R(.12,.245)*h,m if i%4 else pick([m,lime]),1.07,8)
for x,y,h in [(-26,5,5),(-22,6.2,3.7),(-18,5,2.8),(-14.7,10,4.6),(11.8,11.6,3.93),(21,8.3,4.32),(-18,-6,3.24),(-20,-6.5,2.61),(16,-4.7,3.71),(18,-4.5,2.71),(9,2,2.5),(-7.7,-4,1.84),(-13,-10.32,2.71)]:
    tree(x,y,h)
done('Golden foliage')
# Ticket office roof, goods platform
slab(-1.08,14.93,.36,18.5,8.6,buff,.6)
slab(-1.08,14.93,.47,18.56,8.7,paper,.12)
for i in range(6):
    x=-9.1+3.21*i
    for y in (12.45,16.35):
        box(x,y,2.39,.19,.19,4.27,verd)
        for j in (-1,1):pole((x,y,3.2),(x+j*.99,y,4.32),.065,verd)
        box(x,y,.75,.48,.46,.65,metal)
        if i%2==0:orb((x+.5,y,3.67),.195,cream)
for i in range(31):
    x=-9.76+i*.59
    for j in (-1,1):
        mat=verd if (i//2)%2 else paper
        box(0,0,0,.591,3.09,.14,mat,tr(x,14.6+j*1.49,4.73)@rot(-j*.245,0,0))
    box(x,11.57,4.27,.6,.12,.35,mat)
for x,y in [(-8,11.5),(-5.59,11.7),(-7,12.14),(-4.55,12),(4.92,11.68),(6.17,12.09)]:
    box(x,y,1.16,.91,.92,1.35,ebony)
    box(x,y,1.25,.98,.97,.16,och)
done('Striped canopy',.019)
# Clock tower
house(15.9,8.1,4.25,4.07,7.93,buff)
reset(tr(15.9,8.1))
box(0,0,9.53,3.72,3.76,2.24,och)
slab(0,0,10.92,4.33,4.68,verd,.36)
pole((0,0,10.95),(0,0,13.8),2.99,verd,.3,4)
pole((0,0,13.85),(0,0,15),.087,metal)
orb((0,0,14.5),.26,M)
pole((0,-1.88,9),(0,-2.39,9),1.48,metal,n=32)
pole((0,-2.38,9),(0,-2.44,9),1.32,paper,n=32)
for k in range(12):
    t=k*tau/12
    pole((cos(t)*1.02,-2.49,9+sin(t)*1.02),(cos(t)*1.23,-2.49,9+sin(t)*1.23),.047,metal)
for x,z in [(.89,.52),(-.46,.6)]:pole((0,-2.5,9),(x,-2.5,9+z),.07,ebony)
done('Clock',.028)
# Waiting bench and signal lantern. Two leaves of fallen roof frame the old stop.
reset(tr(-6.14,-6.25,-.16))
for j in [-1,1]:
    box(j*1.37,0,1.37,.114,.15,2.8,verd)
    box(j*1.22,0,.39,.24,.53,.77,verd)
for i in range(3):
    box(0,.16,.82+.21*i,2.83,.16,.178,ebony)
    box(0,-.23*i,.76,2.83,.213,.143,buff)
for i in range(9): box((i-4)*.409,0,2.72,.41,1.52,.163,verd if i<7 else M)
box(0,-.73,2.58,3.73,.122,.193,ebony)
orb((1.33,-.5,2.24),.189,cream)
done('Waiting room',.023)
for x,y in [(-16,1.23),(-20.5,-2.4),(7.2,10.4),(20,2.42),(-24,1.4)]:
    pole((x,y,-.22),(x,y,2.4),.078,tar)
    pole((x,y,2.4),(x,y,2.6),.24,verd)
    orb((x,y,2.74),.242,cream)
    pole((x,y,2.89),(x,y,3.13),.31,tar,.038,8)
done('Iron lanterns')
# Abandoned tram on a short, severed turntable
group('32  /  The last tram')
reset(tr(-.86,.43,0)@rot(0,0,-.22))
for j in (-1,1):
    box(-.36,.77*j,.03,13,.093,.2,metal)
    for x in (-3.08,3.08):
        pole((x,.65*j,.55),(x,1.23*j,.55),.54,tar,n=20)
        pole((x,1.24*j,.55),(x,1.27*j,.55),.28,M,n=16)
box(0,0,.87,10.04,2.75,.51,metal)
box(0,0,1.68,9.8,2.69,1.24,red)
box(0,0,2.37,9.88,2.81,.14,paper)
box(0,0,3.2,9.78,2.67,1.58,paper)
for j in (-1,1):
    for i in range(10):
        x=(i-4.5)*.945
        box(x,1.36*j,3.18,.806,.103,1.19,glazing)
        box(x,1.436*j,3.52,.806,.041,.041,ebony)
    for x in (-4.12,4.12):
        box(x,1.36*j,1.72,1.03,.092,1.15,red2)
        box(x,1.48*j,1.08,1.16,.34,.16,ebony)
    for y in (-.58,.58):box(4.89*j,y,3.21,.11,.97,1.19,glazing)
    pole((4.91*j,0,1.89),(5.12*j,0,1.89),.314,M,n=16)
    orb((5.127*j,0,1.89),.236,cream)
    box(0,j*1.372,1.35,9.6,.051,.044,M)
    box(0,j*1.405,2.91,1.09,.17,.78,och)
    orb((0,j*1.5,2.91),.25,M,n=8)
for y,z,w in [(0,4.03,2.995),(0,4.19,2.64),(0,4.35,2.02)]:box(0,y,z,10.11,w,.2,metal)
for i in range(8):box(-3.8+i*.24,0,4.5,.13,1.59,.118,ballast)
for y in (-.41,.41):
    for x in (-.04,1.79):
        pole((.83,y,4.45),(x,y,5.24),.052,metal)
        pole((x,y,5.24),(.76,y,6.06),.052,metal)
pole((.76,-.99,6.06),(.76,.99,6.06),.078,ebony)
done('Scarlet interurban',.045)
# Tunnel arch runs in the oblique end wall
reset(tr(25.55,.58,-.2)@rot(0,0,-1.0))
for side in (-1,1):
    box(3.32*side,0,2.25,1.7,2.1,4.5,och)
    box(3.32*side,-1.06,4.2,1.93,.56,.28,sand)
    box(3.32*side,-1.34,3.64,.35,.44,.68,cream)
for i in range(17):
    p=[]
    for y in [-1.17,1]:
        for a,r in [(i,2.49),(i,4.07),(i+.98,4.07),(i+.98,2.49)]:
            p.append((r*cos(a*pi/17),y,4.39+r*sin(a*pi/17)))
    add(p,[(0,1,2,3),(7,6,5,4)]+[(a,a+4,(a+1)%4+4,(a+1)%4) for a in range(4)],buff if i%2 else sand)
box(0,.9,2.22,5.36,.28,4.49,amber)
pole((0,.75,4.39),(0,.98,4.39),2.55,amber,n=28)
done('Arch',.061)
include('post')
bpy.context.view_layer.update()
def pixels(point):
    u,v,d=world_to_camera_view(S,cam,V((point[0],point[1],.155)))
    return [round(u*1920,1),round((1-v)*1080,1)]
data={}
for k,p in stops.items():
    xy=pixels(p);assert 120<xy[0]<1800 and 120<xy[1]<960,xy
    data[k]=xy+list(p[2:])+[{t:[pixels(v) for v in links[k,t][3:-1:3]] for t in p[2] if (k,t) in curves}]
print('RAIL',len(data),'stops',flush=True)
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
S.cycles.samples=4 if draft else 14
S.render.resolution_percentage=55 if draft else 100
if not draft:
    bpy.context.preferences.filepaths.save_version=0
    S.render.filepath='//preview/Rail.png'
    bpy.ops.wm.save_as_mainfile(filepath=str(home/'Rail.blend'),compress=True)
    (home/'preview'/'rail.js').write_text('const rail = '+json.dumps(data,ensure_ascii=False)+';\n',encoding='utf-8')
S.render.filepath=str(home/('RailDraft.png' if draft else 'preview/Rail.png'))
bpy.ops.render.render(write_still=True)
