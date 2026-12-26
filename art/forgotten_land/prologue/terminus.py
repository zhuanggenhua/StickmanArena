"""末班车站 · Blender 4.4 -b --factory-startup -P terminus.py"""
from pathlib import Path
here=Path(__file__).resolve().parent
original=here.parent/'fracture'
station=(original/'station.py').read_text('utf-8-sig')
platform=(original/'station_route.py').read_text('utf-8-sig')
def excerpt(code,a,b):
    return code[code.index(a):code.index(b,code.index(a))]
def reuse(a,b,changes=()):
    code=excerpt(platform,a,b)
    for src,dst in changes:code=code.replace(src,dst)
    exec(code,globals())

# 保留原版车厢、电话亭、时钟、行李与站台模块。铁路线退到双层天桥下。
exec(station[:station.index("group('12  |")],globals())
exec(excerpt(station,'def bulb','clock=fragment'),globals())
for old in (cam,mini):bpy.data.objects.remove(old,do_unlink=True)
exec((here/'portal_projection.py').read_text('utf8'),globals())
setup('末班车站 · 高架换乘',27,35)
reuse('S.view_settings.exposure=', 'S.render.resolution_x=')
reuse('def lamp','group(\'10  |')
random.seed(7219)
S.view_settings.exposure=.34
sun((3,-4,6),1.64,.29,(.45,.72,1))
def deep(o):
    o.visible_shadow=False
    o.visible_glossy=False
    o.visible_diffuse=False

group('01 · 蓝调天际线')
sky=glow('Blue hour',(.059,.151,.245))
box(0,128,-65,241,190,.05,sky)
deep(done('City mist'))
for distance,base_y,magnitude,c in [(-49,126,.8,(.035,.107,.21)),(-39,212,1,(.011,.047,.103)),(-32,376,1.18,(.003,.019,.046))]:
    stonework=glow('Silhouette',c)
    flicker=[glow('Window',t) for t in [(.115,.312,.466),(.079,.216,.264),(.571,.271,.063),(.723,.481,.223),(.047,.113,.248)]]
    start=-218
    while start<W+250:
        w=R(2.4,6.8)*magnitude
        h=R(-210,141)
        a,b,z=P(start,base_y+h,distance+R(-1,1))
        box(a,b,z-25,w,w*.84,50,stonework)
        box(a,b,z+.31,w*.61,w*.61,.78,stonework)
        if R(0,1)>.63:
            box(a-.8,b,z+.77,.09,.13,4.81,stonework)
            box(a-.8,b,z+3.1,.108,.128,.124,rose)
        for j in range(35):
            if j%6==1:continue
            for i in range(int(w/.69)-1):
                if R(0,1)>.37:continue
                box(a-w*.5+.54+i*.69,b-w*.42-.03,z-.73-j*.754,.277,.032,.238,pick(flicker))
        start+=k*(w+R(.09,1.4))
    deep(done('Night shift · %d'%distance))

# 错层轨道分成三段，向后退让出两座天桥的轮廓。
group('02 · 电气铁道')
def elevated(l,r,v,z,signal=False):
    x0,y,_=P(l,v,z)
    x1=P(r,v,z).x
    track(x0,x1,y,z)
    count=ceil((x1-x0)/5.7)
    box((x0+x1)*.5,y-2.15,z-.94,x1-x0,.15,.54,metal)
    for j in range(count+1):
        x=x0+(x1-x0)*j/count
        box(x,y,z-10,.47,3.8,18.7,navy)
        box(x,y-2.12,z-1.22,.83,.37,.34,zinc)
        for side in (-1,1):
            pole((x,y-1.74,z-4.11),(x+side*2.21,y-1.74,z-1.02),.112,metal)
        if j%2==0:
            box(x,y+1.81,z+3.11,.192,.2,7.09,metal)
            box(x,y+.17,z+6.36,.16,4.1,.11,zinc)
            pole((x,y+1.77,z+4.88),(x,y-.16,z+6.36),.058,metal)
            if j:
                for dy in [.32,1.27]:
                    wire((previous,y+dy,z+6.31),(x,y+dy,z+6.31),.61,.036,navy)
            previous=x
        if signal and j%3==2:
            box(x,y-1.94,z+1.86,.17,.19,3.85,metal)
            box(x,y-1.95,z+3.54,.66,.42,1.54,navy)
            for i in range(3):
                pole((x,y-2.1,z+3.94-i*.41),(x,y-2.24,z+3.94-i*.41),.139,rose if i==0 else void,n=10)
    done('Suspended permanent way')
elevated(-280,1336,375,-12,True)
elevated(2280,3974,440,-9)
elevated(4910,7120,297,-9)
elevated(-250,7142,1013,-11.3)
for u in (2539,2968,3382):
    a,b,z=P(u,410,-9.22)
    box(a,b,z+2.2,11.75,3.64,4.2,navy)
    box(a,b-1.83,z+2.04,11.75,.09,.23,orange)
    for j in range(10):
        box(a-5.24+j*1.16,b-1.86,z+2.99,.86,.1,1.18,pick([window,brass,window]))
    box(a,b,z+4.38,11.92,3.74,.29,metal)
    box(a,b,z+4.65,11.92,2.76,.18,zinc)
    for j in (-1,1):pole((a+j*4.3,b,z+.49),(a+j*4.3,b-1.93,z+.49),.56,metal,n=16)
done('Train in the mist',.04)

group('03 · 水光站台与高架天桥')
def node_at(path,x,side=0):
    y=y_at(path,x)
    z=(600-y)*.009
    return P(x,y+side,z)
def band(path,x1,x2,s0,s1,top,h,m):
    v=[offset(node_at(path,x,t),q) for q in (top,top-h) for x,t in [(x1,s0),(x2,s0),(x2,s1),(x1,s1)]]
    add(v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m)

for index,path in enumerate(paths):
    upper=index in [1,4]
    radius=68 if upper else 75 if index in (2,5) else 95
    for (l,_),(r,_) in zip(path,path[1:]):
        length=r-l
        band(path,l,r,-radius,radius,-.09,.67,navy)
        n=max(1,round(length/(28 if upper else 49)))
        for j in range(n):
            x1=l+j*length/n;x2=l+(j+1)*length/n
            if upper:
                band(path,x1+.58,x2-.58,-radius,radius,0,.13,pick(wet))
                if abs(y_at(path,x1)-y_at(path,x2))>6:
                    band(path,x1,x1+2,-radius,radius,.015,.04,paper)
            else:
                for q in range(5):
                    band(path,x1+.55,x2-.55,(q*.4-1)*radius+.58,(q*.4-.6)*radius-.58,0,.17,pick(wet))
            for side in (-1,1):
                u=radius*side
                band(path,x1+2,x2-2,u-7*side,u-2*side,.021,.045,paper)
        for side in (-1,1):
            u=radius*side
            band(path,l,r,u-side*15,u-side*10,.027,.047,orange)
            band(path,l,r,u-side*18,u-side*17,.029,.05,paper)
            band(path,l,r,u-1,u+2,-.133,.15,window if upper else zinc)
        if upper:
            for side in (-1,1):
                u=radius*side
                a=node_at(path,l,u)
                b=node_at(path,r,u)
                h=1.34 if side==-1 else .43
                for j in range(n):
                    pt=a.lerp(b,j/n)
                    pole(offset(pt,-.75),offset(pt,h),.043,zinc,n=6)
                for h0 in (-.51,h*.57,h):
                    pole(offset(a,h0),offset(b,h0),.045,metal if h0!=h else zinc)
    done('Eastbound %02d'%index,.009)
    for x in range(path[0][0]+43,path[-1][0],168 if upper else 203):
        c=node_at(path,x)
        a=node_at(path,x,radius*.91)
        box(*offset(a,-9.7),.31,.51,18.23,metal)
        box(*offset(a,-1.11),.47,.62,.37,navy)
        for side in (-1,1):
            pole(offset(a,-3.08),offset(node_at(path,x+side*71,radius*.91),-.68),.091,navy,n=7)
        box(*offset(c,-.81),.59,radius*2.06/(sin(pitch)*k),.39,navy)
        box(*offset(node_at(path,x,radius+4),-.49),.81,.09,.15,neon if upper else brass)
    done('Girders %02d'%index)
group('04 · 铁皮屋檐和时钟')
def imported(start,end,p,source,size=1,theta=0):
    # The luggage and vending models also use H and k as local loop variables.
    global W,H,k
    projection=(W,H,k)
    before=set(S.objects)
    reuse(start,end)
    W,H,k=projection
    for item in set(S.objects)-before:
        if item.type=='MESH':
            item.scale=(size,)*3
            item.rotation_euler=(0,0,theta)
            item.location=p-(rot(0,0,theta)@(V(source)*size))
        if item.type=='LIGHT':
            item.location=p+(rot(0,0,theta)@((item.location-V(source))*size))
            item.data.energy*=size*size
h=5.55
imported("# One edge of a nineteenth-century","group('35 |",node_at(paths[0],478,-75),(-17.5,1.06,0),1.38)
imported("# Red call box","group('30  |",node_at(paths[1],2018,-53),(1.62,2.64,h),1.21)
imported("reset(tr(-5.13,-2.49)", "lamp(-7.69",node_at(paths[2],1628,-33),(-5.13,-2.49,0),.93)
imported("reset(tr(5.35,-2.49)", "lamp(8.05",node_at(paths[5],4750,-43),(5.35,-2.49,0),.98)
imported("for x in (-1.54,-.33,.88)", "group('38 |",node_at(paths[3],2576,-69),(-.33,-1.42,0),1.26)
imported("# Enamel station clock","reset(tr(-14.12",node_at(paths[4],4385,-54),(-11.27,.01,-.08),1.1)
anchor=node_at(paths[4],4385,-54)
pole(anchor,offset(anchor,4.64),.15,metal,n=10)
done('Platform clock')
group('05 · 末班列车')
# 车门前方比脚下低半个踏步，终点停靠在车门。
train=P(6250,338,.22)
elevated(5371,7162,338,.22)
imported('car=fragment("group(\'32  /', 'lamp(21.3',train,(16.61,6.2,-.72),1.55)
for x in (5701,6268,6823):
    pt=P(x,337,.23)+V((0,2.26,0))
    box(*offset(pt,7.11),.27,.41,15.45,metal)
    box(*offset(pt+V((0,-2.1,0)),14.35),.225,5.6,.29,zinc)
    if x>5701:
        for q in (-1,-3):
            wire(prev+V((0,q,14.27)),pt+V((0,q,14.27)),.45,.057)
    prev=pt
done('Catenary')
group('06 · 雨中信号')
for q,x,ht in [(0,758,3.5),(0,1176,4.1),(1,1531,3.73),(1,2180,3),
               (2,2080,3.31),(3,3034,4.11),(3,3822,3.8),(4,4200,4.1),
               (4,4942,3.67),(5,4353,3.77),(5,4980,3.31),(6,5505,4.1),(6,6035,3.67),(6,6638,3.7)]:
    lamp(*node_at(paths[q],x,-56),ht,cream,242)
done('Gaslight',.007)
def signal(p,inactive=False):
    post=offset(p,4.8)
    pole(offset(p,-1.2),post,.094,metal,n=8)
    box(*offset(p,.17),.81,.79,.43,navy)
    box(*post,.94,.74,2.27,navy)
    for dz,col in zip([.615,0,-.615],[tangerine,cream,neon]):
        face=post+V((0,-.38,dz))
        pole(face,face+V((0,-.19,0)),.24,col if (inactive and dz==.615) or (not inactive and dz==-.615) else void,n=12)
    bulb('Signal cast',post+V((0,-.54,0)),141,(1,.11,.014) if inactive else (.074,.65,1))
for q,x,flag in [(0,1017,1),(3,3723,0),(6,5754,0),(2,1957,1),(4,4712,0)]:
    signal(node_at(paths[q],x,-60),flag)
done('Semaphore',.028)
group('07 · 桥下')
for x in [19,740,1211,2350,3160,4050,5279,5811,6625]:
    p=P(x,1110,.73)
    box(*p,.296,.49,10.18,navy)
    box(*offset(p,4.77),.46,.62,.23,metal)
    box(*offset(p,4.63),.48,.63,.116,orange)
    for i in range(6):
        box(*offset(p,i*.719-.119),.37,.61,.142,metal)
    if x>19:
        for z in (2.01,3.36,4.16):
            wire(offset(oldpost,z),offset(p,z),.82,.031,void)
    oldpost=p
done('Wet copper')
for j in range(1881):
    x=R(-50,W+50);y=R(-30,H+30)
    p=P(x,y,R(8.12,12.6))
    pole(p,p+V((-.116,0,-.413)),R(.002,.007),window,n=4)
done('Drizzle')
reuse('S.use_nodes=True','prefs=bpy.context.preferences')
assert (W,H,k)==(6720,1080,35)
finish_stage('Terminus',12)
