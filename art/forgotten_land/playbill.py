"""Paper theatre. Run with Blender 4.4 in background. -- draft for half-size proof."""
from pathlib import Path
import math,json,sys
root=Path(__file__).resolve().parent
stations={
'start':[200,597,['gate'],'起点','扉页','剧本只剩半卷。沿着墨痕，先去通过渡口。'],
'gate':[443,556,['town','shark'],'杂兵','渡口','北岸能先买补给，南岸要先挑战舞装。'],
'town':[637,345,['lighthouse'],'商人','帆布市集','退场的商人将整座铺子缝在了帆布上。'],
'lighthouse':[965,291,['headland'],'遭遇','旧灯塔','守塔人说，海上还有一艘找不到回程的船。'],
'headland':[1207,386,['join'],'杂兵','礁岸','守住礁岸的杂兵挡住了下坡的路。'],
'shark':[752,749,['rescue','join'],'舞装','巨浪下','直走去港口，或者沿滩涂绕行，寻找过去的落败者。'],
'rescue':[1129,803,['join'],'遭遇','搁浅处','上一场演出的落败者正在岸上修整残帆。'],
'join':[1438,580,['end'],'杂兵','归港','两岸在港口相接，穿过守卫就到了剧场。'],
'end':[1682,514,[],'守关舞装','落日剧场','港口熄灯前的最后一场对决。']}
bends={
'startgate':(96,0,-100,27),'gatetown':(100,-55,-130,41),'townlighthouse':(120,-31,-136,-35),
'lighthouseheadland':(116,36,-137,-10),'headlandjoin':(170,18,-28,-117),
'gateshark':(144,44,-210,-60),'sharkjoin':(311,-166,-233,25),
'sharkrescue':(170,32,-161,30),'rescuejoin':(185,-45,-86,153),'joinend':(114,-17,-110,10)}
paths={}
for key,place in stations.items():
    edges={}
    for dest in place[2]:
        x,y=place[:2];u,v=stations[dest][:2];a,b,c,d=bends[key+dest]
        P=[]
        for i in range(29):
            t=i/28;s=1-t
            P.append([round(s**3*x+3*s*s*t*(x+a)+3*s*t*t*(u+c)+t**3*u,1),
                      round(s**3*y+3*s*s*t*(y+b)+3*s*t*t*(v+d)+t**3*v,1)])
        assert all(q[0]>p[0] for p,q in zip(P,P[1:]))
        paths[key+dest]=P
        edges[dest]=P[1:-1]
    place.append(edges)
if 'check' in sys.argv:
    sys.path.insert(0,str(Path.home()/'.codex/skills/game-scene-building/scripts'))
    from shapely.geometry import box,LineString
    from region_check import Region,Link
    r=Region(box(90,140,1830,915))
    n=r.network('stage',[Link(k,tuple(tuple(xy) for xy in pts),15,'stage') for k,pts in paths.items()],seeds=[(200,597)],ends=[(200,597),(1682,514)])
    for key,p in stations.items():r.need(n.connects(tuple(p[:2])),'unreachable',key)
    for k,p in paths.items():
        for j,q in paths.items():
            if k!=j:assert not LineString(p).crosses(LineString(q)),(k,j)
    r.require()
    print('OK',len(stations),len(paths))
    sys.exit()

source=(root/'studio.py').read_text(encoding='utf-8-sig').split("include('world')")[0]
exec(compile(source,'studio.py','exec'),globals())
for old in (main,route,detail):bpy.data.objects.remove(old,do_unlink=True)
S.name='遗忘之地 / 掌中剧场'
S.camera=cam=camera('The atlas',(0,-18,24),(0,0,0),54)
cam.data.type='ORTHO';cam.data.ortho_scale=19.2
sunkey=next(o for o in S.objects if o.type=='LIGHT')
sunkey.data.energy=.96
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.105,.114,.169,1)
def lamp(x,y,z,e,w,col):
    d=bpy.data.lights.new('Lantern',type='AREA')
    d.energy=e;d.size=w;d.color=col
    l=obj('Lantern',d);l.location=(x,y,z)
lamp(1,-3,9,1040,2.3,(1,.78,.53))
lamp(5,-4,6,294,4,(1,.61,.37))
lamp(-6,4,6,210,2,(.65,.76,1))
S.view_settings.exposure=.05
def paper(name,col):return stone(name,col,fog=False,grain=.25)
ink=paper('Indigo',(.015,.034,.06))
ocean=paper('Ocean',(.018,.156,.196))
tide=paper('Tide',(.066,.344,.372))
pale=paper('Foam',(.307,.641,.573))
copper=paper('Sepia',(.362,.124,.052))
ochre=paper('Amber',(.746,.39,.123))
red=paper('Vermilion',(.616,.052,.027))
velvet=paper('Binding',(.108,.011,.018))
page=paper('Cotton',(.779,.58,.336))
cream=paper('Ivory',(.95,.827,.581))
glint=glow('Light through vellum',(1,.49,.123),4.3)
gilt=stone('Gilt edge',(.84,.486,.125),.37,.36,False,0)
def PT(x,y,z=0):return ((x-960)/100,(540-y)/80,z/100)
def rect(x,y,z,w,h,t,m):box(*PT(x,y,z),w/100,h/80,t/100,m)
def flat(pts,z,m,t=2):
    prism([PT(x,y)[:2] for x,y in reversed(pts)],(z-t)/100,z/100,m)
def stroke(pts,z,width,m):
    points=[]
    for i,(x,y) in enumerate(pts):
        u,v=pts[min(i+1,len(pts)-1)];a,b=pts[max(i-1,0)]
        ang=atan2(v-b,u-a)
        points.extend([PT(x+j*width*sin(ang)*.5,y-j*width*cos(ang)*.5,z) for j in (-1,1)])
    add(points,[(i,i+2,i+3,i+1) for i in range(0,len(points)-2,2)],m)
def cut(x,y,z,pts,mat,d=3):
    # Thick folded stock, upright across the linen ground.
    vv=[PT(x+u,y+j,z+v) for j in (0,d) for u,v in pts]
    n=len(pts)
    add(vv,[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],mat)
def disc(x,y,z,r,m,n=34):pole(PT(x,y,z),PT(x,y,z+2),r/100,m,n=n)
group('01 · Bookbinding')
rect(960,540,-96,3000,2100,20,ink)
rect(960,535,-58,1854,896,22,velvet)
for side in (-1,1):
    for i in range(8):rect(960+side*(440-i*.52),536,-45+i*6,893-i*1.4,835-i*2,5.92,[copper,page,ochre,cream][i%4])
    rect(960+side*441,536,-1.5,879,806,3,page)
    for edge in (0,8):
        l=960+side*19;r=960+side*(857-edge)
        stroke([(l,153+edge),(r,153+edge),(r,912-edge),(l,912-edge)],1.1,1 if edge else 3,copper)
for x,w,m in [(960,16,copper),(960,7,ink),(951,2,gilt),(969,2,gilt)]:
    rect(x,535,0,w,807,1.5,m)
flat([(1520,871),(1571,871),(1611,1060),(1578,1037),(1556,1070)],-12,red,4)
for side in (-1,1):
    for y in (138,931):
        x=960+side*881;dy=1 if y==138 else -1
        flat([(x,y),(x-side*111,y),(x-side*44,y+dy*19),(x,y+dy*85)],4,gilt)
        disc(x-14*side,y+dy*13,4,6,ink,8)
        disc(x-14*side,y+dy*13,6,3,glint,8)
done('Cloth cover and gilded signatures',.009)
group('02 · The sea on the page')
def lake(x,y,w,h):
    for i,mat in enumerate([ochre,cream,tide,ocean,ink]):
        pts=[]
        for t in range(86):
            a=t*tau/86
            r=1+.041*sin(5*a)+.06*sin(3*a)-.07*i
            pts.append((x+r*w*cos(a)+23*sin(a*2),y+r*h*sin(a)))
        flat(pts,i*3+3,mat,3)
lake(919,498,293,95)
for x,y,s in [(326,754,95),(1629,725,117),(1136,197,39)]:
    for dy in range(3):stroke([(x+i*s/15,y+dy*10+5*sin(i*.53)) for i in range(-15+dy*2,16-dy*2)],2,3,ocean)
for i in range(170):
    x=R(142,1784);y=R(194,861)
    if ((x-915)/303)**2+((y-501)/118)**2<1:continue
    r=R(1,4)
    flat([(x,y-r),(x+r*.6,y),(x,y+r),(x-r*.6,y)],1.7,gilt,1)
for P in paths.values():
    stroke(P,2.5,22,cream);stroke(P,3,15,ink);stroke(P,3.35,5,gilt)
    for i in (6,13,21):
        x,y=P[i];disc(x,y,3.4,5.7,ink,4);disc(x,y,5.5,3.4,cream,4)
for x,y,*_ in stations.values():
    for i,(r,m) in enumerate([(24,cream),(20,ink),(12,gilt),(6,red)]):disc(x,y,3.7+i*2.1,r,m,8)
done('Salt lake, coastal paths and gilt flecks')
group('03 · Painted flats')
def fir(x,y,h,m):
    pts=[(-.04,0),(-.04,.17),(-.29,.17),(-.126,.47),(-.218,.47),(-.078,.73),(-.16,.73),(0,1)]
    pts=pts+[(-a,b) for a,b in reversed(pts[:-1])]
    cut(x,y,0,[(a*h,b*h) for a,b in pts],m)
    cut(x,y+3.1,0,[(0,0),(h*.03,.15*h),(0,h*.87)],gilt,1)
for x,y,w,h in [(255,318,166,271),(367,300,180,334),(1301,287,194,255),(1450,305,182,374),(1545,289,178,213),(759,230,128,158)]:
    cut(x,y,0,[(-w,0),(-.73*w,.21*h),(-.51*w,.26*h),(-.23*w,.74*h),(-.14*w,.68*h),(0,h),(.45*w,.33*h),(.63*w,.39*h),(w,0)],ocean,5)
    cut(x,y+5.2,0,[(0,0),(0,h),(.45*w,.33*h),(.63*w,.39*h),(w,0)],ink)
    cut(x,y+8.3,0,[(-.27*w,.62*h),(-.14*w,.68*h),(0,h),(.255*w,.62*h),(.08*w,.68*h),(.04*w,.57*h),(-.077*w,.72*h)],cream)
for x,y,k,n in [(244,364,130,16),(1455,358,139,12),(710,255,77,6),(396,780,64,7),(1547,826,89,7),(1252,516,32,3),(1713,290,77,3)]:
    for i in range(n):fir(x+R(-k,k),y+R(-23,15),R(50,147),pick([ink,ocean,tide]))
done('The painted mountains')
group('04 · The lost ship')
for j in range(3):
    for i in range(7):
        x=750+51*i+R(-9,9);h=R(21,48)
        cut(x,477+j*32,15,[(-42,0),(43,0),(24,h*.65),(2,h),(-19,h*.82),(4,h*.78),(-1,.44*h)],pick([tide,ocean,pale]))
cut(916,516,17,[(-163,75),(-104,7),(76,3),(145,94),(84,63),(-70,53)],ink,8)
cut(916,525,17,[(-163,75),(-104,7),(-26,0),(1,50)],ochre)
cut(916,529,17,[(-159,75),(1,50),(-16,108)],cream)
cut(916,526,17,[(-25,0),(72,1),(145,94)],red)
cut(916,529,17,[(-25,0),(-13,46),(145,94)],copper)
rect(904,494,159,4,4,261,gilt)
cut(902,494,88,[(-6,0),(-6,188),(-41,146),(-74,83),(-119,16),(-46,39)],cream)
cut(902,498,88,[(-6,0),(-6,188),(-41,146),(-54,39)],page)
cut(912,497,86,[(0,0),(0,172),(93,26),(42,35)],red)
cut(912,500,86,[(0,172),(93,26),(57,38)],copper)
cut(904,495,274,[(0,0),(51,-3),(39,8),(75,14),(0,24)],red)
done('An origami ship')

group('05 · Painted sets')
def pennant(x,y,h,w,m):
    rect(x,y,h/2,4,4,h,gilt)
    cut(x,y,h,[(0,0),(w,-10),(.72*w,-27),(w,-43),(0,-35)],m)
pennant(189,564,151,57,red)
for x,y in [(406,502),(1192,353),(1481,530)]:
    for i in range(-1,2):
        h=[104,136,67][i+1]
        rect(x+i*23,y,h/2,9,8,h,ink)
        cut(x+i*23,y,h,[(-13,0),(0,36),(13,0)],gilt)
    pennant(x+42,y-2,134,49,copper)
for i in range(-3,4):
    x=626+18*i
    rect(x,282,41,16,45,82,ocean)
    m=red if i%2 else cream
    pole(PT(x,246,142),PT(x,308,92),.114,m,n=10)
    rect(x,307,82,18,6,24,m)
rect(626,303,29,143,22,56,copper)
for i in range(27):orb(PT(R(568,682),R(295,309),59),.064,pick([red,ochre,gilt]),1,8)
x,y=954,247
pole(PT(x,y,0),PT(x,y,157),.43,cream,.265,8)
for z,r in [(36,.41),(101,.36),(156,.46)]:
    pole(PT(x,y,z),PT(x,y,z+16),r,red,r-.02,8)
pole(PT(x,y,172),PT(x,y,213),.246,glint,n=8)
pole(PT(x,y,213),PT(x,y,267),.46,ink,0.01,8)
for i in range(4):
    t=i*pi/2
    rect(x+27*cos(t),y+21*sin(t),192,4,4,42,ink)
x,y=745,689
cut(x,y,0,[(-79,0),(-39,112),(-45,139),(-31,151),(0,82),(43,183),(51,146),(26,93),(82,0)],red)
cut(x,y+4,0,[(-82,0),(-36,82),(-40,33),(-13,56),(-9,0)],ink)
cut(x,y+6,0,[(19,0),(42,97),(51,59),(91,0)],copper)
pennant(1125,762,91,82,ocean)
cut(1127,749,3,[(-90,53),(-53,3),(0,2),(12,31),(55,2),(96,42),(0,21)],copper)
cut(1127,753,3,[(-86,50),(-53,3),(15,11)],cream)
for i in range(8):rect(R(1042,1203),R(755,770),5,23,6,10,ochre)
done('The coastline and its inhabitants',.006)
group('06 · The last theatre')
x,y=1677,456
def fan(r,z,m):
    cut(x,y+z,0,[(r*cos(t*pi/48),r*1.45*sin(t*pi/48)) for t in range(49)],m,4)
for j,(r,m) in enumerate([(150,velvet),(144,gilt),(136,red),(129,ink),(90,ochre),(82,glint)]):fan(r,j*5,m)
for i in range(21):
    a=(i+.5)*pi/21
    cut(x,y+34,0,[(r*cos(t),r*1.45*sin(t)) for t,r in [(a-.021,94),(a,130),(a+.021,94)]],gilt)
for side in (-1,1):
    for i in range(3):
        a=x+side*(112+19*i)
        h=[111,179,141][i]
        rect(a,y+32,h/2,19,18,h,velvet if i%2 else red)
        pole(PT(a,y+32,h),PT(a,y+32,h+54),.137,gilt,.005,5)
        rect(a,y+32,h,26,24,9,gilt)
done('The sunset proscenium',.005)
(root/'preview/playbill.js').write_text('const playbill = '+json.dumps(stations,ensure_ascii=False,separators=(',',':'))+';\n',encoding='utf8')
for a in bpy.context.screen.areas:
    if a.type=='VIEW_3D':
        a.spaces.active.region_3d.view_perspective='CAMERA'
        a.spaces.active.overlay.show_overlays=False
        a.spaces.active.shading.color_type='MATERIAL'
p=bpy.context.preferences.addons['cycles'].preferences
if any(d.type=='OPTIX' for d in p.get_devices_for_type('OPTIX')):
    p.compute_device_type='OPTIX'
    for d in p.devices:d.use=d.type=='OPTIX'
    S.cycles.device='GPU'
draft='draft' in sys.argv
S.cycles.samples=4 if draft else 20
S.render.resolution_percentage=52 if draft else 100
S.render.filepath='//preview/Playbill.png'
if not draft:
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'Playbill.blend'),compress=True)
S.render.filepath=str(root/'preview/Playbill.png')
bpy.ops.render.render(write_still=True)
