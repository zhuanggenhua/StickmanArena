"""Thermopylae • Across the coast. Blender 4.4 background script, no actors or UI."""
from pathlib import Path
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf8').split("include('world')")[0]
exec(compile(src.replace("root=Path(__file__).resolve().parent","root=base.parent"),'studio.py','exec'),globals())
from bpy_extras.object_utils import world_to_camera_view
for o in (main,detail,route):bpy.data.objects.remove(o,do_unlink=True)

import json
plan=json.loads((base/'passage_path.json').read_text(encoding='utf8'))
legs={q['key']:q['points'] for q in plan['legs']}
random.seed(280)
S.name='温泉关 • 铁与潮'
S.render.image_settings.color_mode='RGB'
S.render.resolution_x=plan['width'];S.render.resolution_y=plan['height']
S.view_settings.exposure=.10
px=21
pitch=radians(27)
def P(x,y,z=0):return V(((x-3360)/px,((540-y)/px-z*cos(pitch))/sin(pitch),z))
cam=camera('The traverse · 6720',(0,-221,221*tan(pitch)),(0,0,0),40)
cam.data.type='ORTHO';cam.data.ortho_scale=6720/px;S.camera=cam
bpy.context.view_layer.update()
for leg in legs.values():
    for x,y in leg:
        u,v,_=world_to_camera_view(S,cam,P(x,y))
        assert abs((1-v)*1080-y)<.03 and abs(u*6720-x)<.03
skey=next(o for o in S.objects if o.type=='LIGHT')
skey.data.energy=8.4;skey.data.color=(1,.754,.401);skey.data.angle=.12
skey.rotation_euler=(-V((4,6,5.75))).to_track_quat('-Z','Y').to_euler()
sun((-4,-7,5),.52,.35,(.752,.785,1))
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.199,.222,.248,1)
def rock(name,c,grain=.75):return stone(name,c,.79,0,False,grain)
def bronze(name,c):return stone(name,c,.45,.59,False,.17)
flint=rock('Wet basalt',(.039,.033,.029))
iron=rock('Blue flint',(.047,.051,.054))
brown=rock('Burnt umber',(.110,.069,.044))
oxide=rock('Rust',(.195,.115,.056))
brim=rock('Lit edges',(.306,.184,.089))
road=rock('Hewn tufa',(.344,.208,.117))
sand=rock('Sunspots',(.446,.291,.145))
char=rock('Charred planks',(.049,.023,.011))
bark=rock('Pine bark',(.163,.067,.024))
ochre=rock('Cloth wraps',(.401,.249,.121))
ruby=rock('Crimson',(.755,.009,.011))
blood=rock('Red clay',(.411,.004,.009))
rim=bronze('Polished bronze',(.972,.528,.152))
tin=bronze('Arrow tips',(.664,.552,.392))
patina=bronze('Bronze age',(.317,.120,.022))
embers=glow('Embers',(1,.245,.034),6)
def unlit(m):
    if m:m.visible_shadow=False;m.visible_diffuse=False;m.visible_glossy=False
    return m
def emit(c):
    em=node('ShaderNodeEmission',860,80);bind(em.inputs[0],c);bind(out.inputs[0],em.outputs[0])
def screen():
    a=node('ShaderNodeTexCoord',-2400,370).outputs['Window']
    xyz=node('ShaderNodeSeparateXYZ',-2110,620);bind(xyz.inputs[0],a)
    return a,xyz.outputs[0],xyz.outputs[1]
def times(v,s,x,y):
    n=node('ShaderNodeVectorMath',x,y);n.operation='MULTIPLY';bind(n.inputs[0],v);bind(n.inputs[1],s);return n.outputs[0]
def plane(x1,y1,x2,y2,z,m):
    add([P(x1,y2,z),P(x2,y2,z),P(x2,y1,z),P(x1,y1,z)],[(0,1,2,3)],m)
def mixall(q,arr):
    c=arr[0][1]
    for j in range(1,len(arr)):
        k=mapn(q,arr[j-1][0],arr[j][0],0,1,-690+180*j,-135*j)
        c=mix(k,c,arr[j][1],-650+180*j,160)
    return c
group('01 · Aegean squall')
sky=startmat('Stormbreak',(.65,.41,.22))
v,xx,yy=screen()
cloud=noise(times(v,(12,4,0),-2010,100),1.9,9,.62,-1780,120)
edge=mapn(yy,.683,1,.237,-.32,-1920,720)
t=mathn('ADD',cloud,edge,-1350,390)
emit(mixall(t,[(.231,(.043,.033,.037,1)),(.386,(.119,.097,.076,1)),(.515,(.194,.138,.088,1)),(.618,(1.388,.893,.424,1)),(.699,(3.26,2.12,.93,1)),(.827,(6.84,5.24,2.93,1))]))
plane(-20,-10,6740,1100,-86,sky)
unlit(done('Thunderheads'))
sea=startmat('Wind ripples',(.225,.154,.081))
v,xx,yy=screen()
tide=noise(times(v,(31,47,0),-2080,10),1.23,5,.61,-1830,0)
rip=noise(times(v,(135,380,0),-2110,-340),1.63,4,.66,-1820,-347)
haze=mapn(yy,.42,.735,-.21,.086,-1940,580)
glint=noise(times(v,(17,1.4,0),-2200,970),1.7,3,.47,-1960,975)
a=mathn('ADD',haze,mapn(glint,.27,.75,-.195,.11,-1620,879),-1430,570)
b=mathn('ADD',mathn('MULTIPLY',tide,.43,-1560,100),mathn('MULTIPLY',rip,.57,-1560,-188),-1360,130)
emit(mixall(mathn('ADD',a,b,-1030,400),[(.218,(.043,.048,.042,1)),(.376,(.166,.154,.127,1)),(.494,(.325,.317,.238,1)),(.55,(.692,.537,.298,1)),(.621,(2.55,1.91,.886,1)),(.711,(6.62,5.89,3.77,1))]))
plane(-20,281,6740,1130,-39,sea);unlit(done('Sea of hammered gold'))
def coast(path,z,m):
    prev=None
    for (x1,y1),(x2,y2) in zip(path,path[1:]):
        n=ceil((x2-x1)/8)
        for i in range(n):
            t=i/n;x=x1+(x2-x1)*t;y=y1+(y2-y1)*t+R(-4,4)+3*sin(.07*x)+5*cos(.033*x)
            if prev:
                X,Y=prev;add([P(X,287,z),P(x,287,z),P(x,y,z),P(X,Y,z)],[(0,1,2,3)],m)
            prev=x,y
coast([(-70,64),(80,11),(140,82),(235,91),(359,230),(514,245),(677,280),(1150,290),(1590,202),(1750,204),(1930,127),(2090,168),(2190,88),(2340,80),(2530,232),(2740,167),(2940,242),(3270,310),(3660,258),(4040,265),(4290,141),(4380,145),(4610,42),(5100,222),(5430,287),(5760,286),(5980,196),(6320,60),(6470,65),(6830,-20)],-51,glow('Fading mountains',(.579,.417,.237)))
coast([(0,120),(350,237),(761,299),(1580,280),(1870,244),(2060,192),(2320,152),(2400,105),(2700,193),(2800,187),(3000,266),(3280,283),(3930,289),(4190,210),(4520,221),(4900,127),(5020,202),(5350,241),(5520,296),(5940,254),(6240,167),(6420,112),(6760,53)],-48,glow('Rain bank',(.269,.204,.132)))
unlit(done('Islands beyond the narrows'))
wake=glow('Whitecaps',(1.675,1.422,.907))
hull=glow('Hull',(.048,.036,.027))
sails=[glow('Storm sail',(.177,.109,.067)),glow('Pitch',(.073,.048,.032)),glow('Raider',(.234,.048,.019))]
def silhouette(pts,z,m):
    add([P(x,y,z) for x,y in pts],[tuple(range(len(pts)))],m)
def trireme(x,y,w):
    z=-36-(418-y)*.008
    def part(pts,m,d=0):silhouette([(x+u*w,y+v*w) for u,v in pts],z+d,m)
    part([(-.57,-.172),(-.411,-.103),(.31,-.089),(.48,-.189),(.415,-.07),(.6,-.037),(.44,-.03),(.377,0),(-.372,.005),(-.522,-.065)],hull)
    part([(-.061,-.79),(-.04,-.769),(.018,-.043),(-.005,-.047)],hull,.01)
    part([(-.056,-.689),(.377,-.139),(.107,-.207),(.006,-.154)],pick(sails),.013)
    part([(-.079,-.635),(-.054,-.181),(-.191,-.202),(-.409,-.143)],pick(sails),.014)
    part([(-.061,-.789),(-.275,-.721),(-.051,-.737)],blood,.02)
    for j in range(12):
        a=-.293+.05*j
        part([(a,-.08),(a+.009,-.08),(a-.071,.036),(a-.084,.043)],hull,.033)
    for j in range(14):
        a=R(-.66,.81);b=R(0,.077)
        part([(a,b),(a+.161,b+.004),(a+.01,b+.01)],wake,.035)
for x,y,w in [(710,357,94),(812,326,48),(971,414,207),(1270,372,86),(1390,329,33),(3130,360,81),(3540,407,192),(3900,349,62),(5000,373,95),(5180,317,53),(5370,354,85),(5650,434,203),(5890,380,126),(6015,328,80)]:
    trireme(x,y,w)
for lead in (560,970,1360,3170,3610,3810,5110,5400,5770,5990):
    for i in range(7):trireme(lead+R(-160,160),R(290,330),R(16,44))
unlit(done('Eastern fleet'))

group('02 · Breakers')
def cliff(x,y,z,w,h,m,lean=0,dept=.63):
    n=7;ring=[]
    for i in range(n):
        a=(i+R(-.14,.14))*tau/n
        ring.append((w*R(.67,1.11)*cos(a),dept*w*R(.75,1.02)*sin(a)))
    v=[]
    tilt=R(-.34,.34)
    for j,(u,f) in enumerate([(0,1),(.6,.9),(.92,.79),(1,.59)]):
        for a,b in ring:
            t=u if j==0 else u+R(-.06,.027)
            v.append((x+a*f+lean*u,y+b*f,z-h*(1-t)+a*tilt))
    faces=[tuple(range(3*n,4*n))]
    for j in range(3):
        for i in range(n):
            a=j*n+i;b=j*n+(i+1)%n
            faces.extend([(a,b,b+n),(b+n,a+n,a)])
    add(v,faces,m)
for cx,cy,width,z in [(0,-145,515,-8),(265,-29,332,-11),(2325,55,311,-12),(2590,-140,290,-17),(4160,145,260,-16),(4400,36,349,-14),(6550,-113,564,-12),(6750,-205,351,-10)]:
    for i in range(34):
        a=R(-1,1);u=cx+width*a;v=cy+(484-cy)*abs(a)**1.48+R(-45,80);p=P(u,v,z+R(-1,1))
        cliff(*p,R(.09,.29)*width/px,R(22,39),pick([flint,brown,iron,oxide]),R(-5,-.9))
done('Tortured shale')
group('03 · Main road and branch ledges')
primary=[[-300,642]]+legs['outpost']+legs['veteran'][1:]+legs['pass'][1:]+legs['shop'][1:]+legs['arrows'][1:]+legs['last'][1:]+legs['summit'][1:]+[[6450,488],[6700,462],[7000,467]]
aux1=legs['supplies'][3:]
aux2=legs['cave'][3:]
def roadAt(path,x):
    for (a,b),(c,d) in zip(path,path[1:]):
        if a<=x<=c:return b+(d-b)*(x-a)/(c-a)
    return path[-1][1]
def terrace(path,k):
    l=path[0][0];r=path[-1][0];n=ceil((r-l)/25)
    strips=[]
    for i in range(n+1):
        x=l+(r-l)*i/n
        y=roadAt(path,x)
        f=76+14*sin(x*.008)+9*sin(x*.014)+25*(abs(x-3450)<220)+15*(abs(x-5650)<205)
        b=86+9*cos(.031*x)+R(-6,9)
        z=k
        strips.append([P(x,y+yy,z+dz) for yy,dz in [(f+R(2,14),-.15),(f-17+R(-4,4),0),(32+R(-8,6),.028),(-32+R(-7,8),.03),(-b+17+R(-4,4),.006),(-b+R(-7,8),-.2)]])
        for j in range(10):
            side=pick([1,-1]);p=P(x+R(-11,11),y+side*R(42,82),z+R(-.21,.01))
            chip(*p,R(.08,.69),pick([brim,flint,oxide,road]))
        for j in range(8):
            p=P(x+R(-17,14),y+R(-42,41),z+.037)
            rad=R(.016,.11)
            add([(p.x+rad*a,p.y+rad*b,p.z) for a,b in [(-2,-1),(.6,-.6),(1,1),(-1.8,.4)]],[(0,1,2,3)],pick([oxide,brim,sand]))
        for j in range(2):
            edge=R(7,46)*pick([-1,1])
            p=P(x,y+edge,z+.032)
            w=R(.09,.98);d=R(.04,.47)
            add([(p.x+w*a,p.y+d*b,p.z) for a,b in [(-2,0),(-.6,-1),(2,.5),(-.4,1)]],[(0,1,2,3)],pick([sand,road,brim]))
    for a,b in zip(strips,strips[1:]):
        for j in range(5):
            add([a[j],b[j],b[j+1],a[j+1]],[(0,1,2,3)],pick([brim,oxide]) if j in (0,4) else road)
        add([a[0],a[0]-V((0,0,35)),b[0]-V((0,0,35)),b[0]],[(0,1,2,3)],flint)
    done('Windworn sandstone')
    for i in range(n):
        p=strips[i][0];h=R(16,38)
        cliff(p.x,p.y,p.z-R(.31,1.92),R(1.1,3.9),h,pick([brown,iron,flint,oxide]),R(-.56,.33),.72)
        for j in range(3):
            cliff(p.x+R(-.9,.9),p.y-R(.1,2.4),p.z-R(.25,8),R(.46,1.98),R(8,25),pick([brown,iron,flint,oxide,flint]),R(-1.45,.35))
    done('Rock face')
terrace(primary,0)
terrace(aux1,-.22)
terrace(aux2,-.24)
group('04 · Hold the pass')
def flag(x,y,h=10,z=0,dx=-1):
    p=P(x,y,z)
    reset(tr(*p)@scale(h/10))
    pole((0,0,-1),(0,0,10.73),.135,char,.079)
    pole((0,0,10.37),(0,0,11.21),.226,rim,0,5)
    for t in [3.41,3.52,5.14,6.14,9.87,10.22]:
        pole((0,0,t),(0,0,t+.083),.164,rim)
    end=R(4.3,7.5);phi=R(-.8,1.9)
    for j in range(23):
        a,b=j/23,(j+1)/23
        def cloth(t,s):
            l=(end+.07*t**2+sin(s*21)*t**7)*t
            return (dx*l,.633*sin(7*t+phi-s*.7)+.12*cos(t*19+s),10.12-s*(4.3-t*1.12)-.58*sin(4.62*t+phi)-.48*t+.19*sin(t*16-s*.79))
        outline=[(l,s) for s in (0,.034,.056,.118,.83,.88,.921,1) for l in (a,b)]
        for k in range(7):
            if j>=21 and k in (2,5):continue
            A1,B1,C1,D1=[cloth(*pt) for pt in outline[k*2:k*2+4]]
            add([A1,B1,D1,C1],[(0,1,2,3)],rim if k in (1,5) else ruby)
    done('Crimson standard')
def spear(x,y,h,off,z=0):
    a=P(x,y,z);b=a+V((off,0,h))
    pole(a-V((0,0,.43)),b,.079,char,.049,6)
    d=(b-a).normalized()
    pole(b-.25*d,b+.15*d,.088,patina,.101,6)
    pole(b,b+.21*d,.074,tin,.183,4);pole(b+.21*d,b+1.13*d,.186,tin,.002,4)
def shield(x,y,r,z=0):
    p=P(x,y,z);c=p+V((0,0,r*.88));d=V((R(-.41,.41),-1,.45)).normalized()
    pole(c-.11*d,c+.13*d,r,patina,r,32);pole(c+.13*d,c+.21*d,r,rim,r*.957,32)
    pole(c+.21*d,c+.32*d,r*.903,patina,r*.83,32);pole(c+.32*d,c+.44*d,r*.76,blood,r*.43,32)
    pole(c+.44*d,c+.65*d,r*.26,rim,r*.126,16)
def barricade(x,y,n):
    for i in range(n):
        p=P(x+i*1.03*px,y+sin(i)*7)
        a=p+V((-1,-.36,-.32));b=p+V((.93,.48,R(1.78,2.43)))
        pole(a,b,.239,char,.182,7);pole(b,b+(b-a)*.24,.193,ochre,.016,7)
        a=p+V((.62,.73,-.36));b=p+V((-.57,-.74,1.66))
        pole(a,b,.19,char,.18,7);pole(b,b+(b-a)*.33,.186,ochre,.012,7)
    a=P(x-18,y+3)+V((0,0,.72));b=a+V((n*1.07+1,0,.11))
    pole(a,b,.21,bark,.19)
for x,y,n in [(321,524,6),(1060,515,5),(1450,331,5),(2960,466,6),(3920,441,8),(5150,483,5),(5850,483,7)]:
    if x not in [1060,1450,3920,5150,2960]:barricade(x,max(y,roadAt(primary,x+n*10)-31),n)
for x,y,w,n,drift in [(22,561,120,11,-1),(479,518,125,8,-1),(1117,517,113,11,1),(2019,327,81,8,-1),(2700,521,119,12,-1),(3001,479,142,8,1),(3710,531,87,7,-1),(4460,326,315,23,1),(5400,572,221,19,-1),(5830,515,225,23,-1),(6500,421,96,9,1)]:
    for i in range(n):
        if x in [22,1117,2019,3001,3710,6500]:continue
        spear(R(x-w*.5,x+w*.5),max(y+R(-13,12),roadAt(primary,x)-39),R(3.49,9.34),drift*R(-.14,3.6))
    if x not in [479,2700,5400,5830]:continue
    for i in range(ceil(n/4)):
        shield(x-w*.4+i*41,y+R(0,18),R(1.08,1.69))
done('Abandoned phalanx')
for x,y,h in [(555,566,13.8),(2684,552,16.4),(5421,592,15.4),(5872,535,10.2)]:
    flag(x,y,h)

group('05 · Landmarks')
def gate(x,y,width,h):
    for s in [-1,1]:
        p=P(x+width/2*s,y)
        reset(tr(*p))
        hr=h/11
        for i in range(11):
            w=3.61+(1.03 if i in (0,1,9,10) else .09)
            box(R(-.053,.055),0,hr*(i+.5),w,3.89,hr-.034,pick([brown,flint,oxide]))
        for i in range(2):
            box(0,-2,h-.91-i*.7,4.02,.24,.15,patina)
        for i in range(5):
            box(-1.46+i*.73,-2,h*.46,.4,.43,h*.597,oxide)
        box(0,-2.31,h*.52,1.78,.1,h*.581,blood)
        for i in [-1,1]:box(i*.73,-2.394,h*.52,.1,.08,h*.58,rim)
        done('Wing of the wall',.044)
    p=P(x,y)
    reset(tr(*p))
    span=width/px+5
    box(0,0,h+.57,span,3.89,1.14,brown)
    box(0,0,h+1.35,span+.67,4.31,.44,oxide)
    box(0,0,h+1.64,span+1.21,4.74,.28,brim)
    box(0,-2,h+.44,span,.1,.121,rim)
    for i in range(int(span*.58)):
        box(i*1.72-(int(span*.58)-1)*.86,0,h+2.24,1.17,1.03,1.05,oxide)
    done('Sentry walk',.051)
gate(2884,544,364,11.3)
gate(6322,442,309,17.6)

def crate(x,y,z,r,ang):
    reset(tr(*P(x,y,z))@rot(0,0,ang)@scale(r))
    box(0,0,.64,1.95,1.6,1.28,bark)
    for j in range(5):
        box(0,-.802,.15+j*.25,1.96,.068,.225,ochre)
        box(0,-.629+j*.312,1.28,1.97,.29,.056,brim)
    for i in [-1,1]:
        box(.83*i,0,.69,.158,1.73,1.4,char)
        box(.82*i,-.89,.72,.108,.051,.9,patina)
        for j in [.22,1.07]:orb((.82*i,-.898,j),.069,rim,1,8)
    box(0,-.901,.66,1.96,.102,.134,bark, tr(0,0,.66)@rot(0,-.527,0)@tr(0,0,-.66))
    done('Supplies',.017)
for x,y,r,angle in [(1872,697,1.61,-.27),(1938,691,1.95,.19),(2003,697,1.28,.08),(1957,712,1.34,-.36),(3657,568,1.03,.54)]:
    crate(x,y,-.21,r,angle)
def pot(x,y,h,z=-.21):
    p=P(x,y,z)
    for (a,r),(b,s) in zip([(0,.17),(.57,.31),(.78,.21),(.87,.101),(.948,.101)],[(.57,.31),(.78,.21),(.87,.101),(.948,.101),(1,.14)]):
        pole(p+V((0,0,h*a)),p+V((0,0,h*b)),h*r,oxide if a!=.948 else rim,h*s,14)
    for a in (.43,.54):pole(p+V((0,0,h*a)),p+V((0,0,h*(a+.052))),h*(.17+.252*a),ochre,h*(.188+.24*a),14)
pot(1841,718,2.22);pot(1865,725,1.48);pot(1984,725,1.61)
done('Wine jars')
def brazier(x,y,z=0,h=2.6):
    p=P(x,y,z)
    pole(p,p+V((0,0,h)),.24,char,.171,7)
    p.z+=h
    pole(p,p+V((0,0,.5)),.31,patina,.783,12);pole(p+V((0,0,.41)),p+V((0,0,.55)),.813,rim,.836,12)
    for i in range(16):
        a=p+V((R(-.46,.46),R(-.43,.43),.56));b=a+V((R(-.91,0),0,R(.4,1.97)))
        pole(a,b,R(.085,.245),pick([gold,embers,embers]),.012,5)
    d=bpy.data.lights.new('Oil fire','POINT');d.color=(1,.24,.035);d.energy=427;d.shadow_soft_size=1.16
    lit=obj('A breath of warmth',d);lit.location=p+V((0,-.68,1.18))
for x,y in [(1599,358),(2739,572),(3033,552),(6100,492),(6512,450)]:
    brazier(x,y)
done('Burning oil')
# Cave recessed in the second cliff
hole=glow('Cave shadow',(.0052,.0038,.0031))
def portal(u):
    return (4664+116*cos(u),712-183*sin(u))
silhouette([portal(i*pi/32) for i in range(33)],-.665,hole)
for i in range(16):
    x,y=portal(i*pi/15)
    p=P(x,y,-.47)
    cliff(*p,R(1.5,2.48),R(2.6,5.1),pick([flint,brown,iron]),R(-.37,.32))
for s in [-1,1]:
    p=P(4664+103*s,720,-.26)
    pole(p,p+V((0,0,5.7)),.29,bark,.237,8)
    pole(p+V((0,0,3.42)),p+V((-2.26*s,0,6.8)),.18,char,.183,7)
    for j in range(4):pole(p+V((0,0,2.75+j*.12)),p+V((0,0,2.827+j*.12)),.308,ochre)
a=P(4527,592,-.32);b=P(4804,606,-.32)
pole(a,b,.44,bark,.357,7)
brazier(4777,730,-.2,1.83)
done('Refuge')
# Arrows incoming from above the bluff
for i in range(57):
    x=R(4380,5000);y=R(80,208)+.19*(x-4690)
    p=P(x,y,-6);tip=V((R(1.04,1.84),.04,R(-.91,-.12)))
    pole(p,p+tip,.034,char,.028,4)
    pole(p+tip,p+1.23*tip,.104,iron,.0,4)
    pole(p,p+.22*tip,.086,blood,.042,4)
done('Volley')
# Vary the shoreline
for x,y,r in [(106,577,4.7),(619,569,2.74),(1031,566,2.96),(1390,463,3),(1576,361,2.82),(1965,344,2.41),(2312,520,3.68),(2570,572,5.81),(3230,541,3.96),(3897,528,4),(4250,393,2),(4908,398,2.4),(5167,553,3.2),(5720,546,2.76),(6033,486,3.61),(6534,410,5.05)]:
    for j in range(13):
        p=P(x+R(-15*r,15*r),y-R(0,24),-.19)
        cliff(p.x,p.y,p.z+R(.15,1.14)*r,R(.19,.8)*r,R(1.5,3.8)*r,pick([iron,brown,flint,oxide]),R(-.5,.8))
done('Eroded berms')
# Charred grass and glowing flecks along the road
for path in (primary,aux1,aux2):
    for i in range(int((path[-1][0]-path[0][0])*.037)):
        x=R(path[0][0],path[-1][0]);y=roadAt(path,x)+pick([-1,1])*R(46,72);z=0 if path is primary else -.24
        p=P(x,y,z)
        for j in range(random.randint(7,22)):
            a=p+V((R(-.65,.68),R(-.51,.66),-.07));b=a+V((R(-.84,.33),R(-.45,.5),R(.3,.98)))
            add([a,a+V((.11,0,0)),b],[(0,1,2)],pick([brim,brown,ochre,oxide,sand]))
done('Coastal brush')
group('06 · Foreground')
for cx,w,y in [(-21,354,754),(414,260,970),(911,210,1067),(1399,261,940),(2026,394,1029),(2520,297,907),(2831,214,953),(3330,305,1000),(3820,248,870),(4250,322,1050),(4860,219,994),(5367,290,936),(5732,223,1023),(6090,301,851),(6412,304,793),(6783,363,632)]:
    for j in range(27):
        t=R(-1,1)
        p=P(cx+t*w,y+abs(t)*141+R(-87,152),4.51)
        cliff(*p,R(.071,.317)*w/px,R(9,22),pick([iron,brown,flint,flint]),R(-1.51,1.42))
done('Outcroppings')
for x,w,y,n in [(121,208,1073,28),(1021,472,1147,16),(2431,225,1127,22),(3129,306,1141,41),(4071,199,1113,19),(5248,261,1183,30),(6003,261,1056,33),(6656,176,891,39)]:
    for j in range(n):
        spear(x+R(-w,w),y+R(-40,95),R(4,12),R(-4.2,1.65),5.1)
    for j in range(n//6):
        shield(x+R(-w,w),y+R(-12,75),R(1.75,3.48),5.2)
done('The fallen line')
for i in range(1101):
    x=R(0,6830);y=R(70,1112);p=P(x,y,R(5.5,21))
    d=R(.014,.067)
    add([p,p+V((1.54*d,0,.96*d)),p+V((R(-5.4,-.45)*d,0,-2*d))],[(0,1,2)],pick([embers,brim,gold,brim]))
unlit(done('Windblown sparks'))
def veil(c,k):
    em=node('ShaderNodeEmission',213,234);bind(em.inputs[0],c)
    trans=node('ShaderNodeBsdfTransparent',376,-72)
    mixnode=node('ShaderNodeMixShader',695,194);bind(mixnode.inputs[0],k);bind(mixnode.inputs[1],trans.outputs[0]);bind(mixnode.inputs[2],em.outputs[0]);bind(out.inputs[0],mixnode.outputs[0])
mist=startmat('Salt and smoke',(.469,.335,.179));v,xx,yy=screen()
a=noise(times(v,(12,4,0),-1940,200),1.65,6,.63,-1750,160)
b=mapn(yy,.22,.68,.0,.175,-1490,590)
t=mathn('MULTIPLY',b,mapn(a,.28,.76,.0,.96,-1200,120),-680,192)
veil((1.204,.82,.43,1),t)
plane(-90,-60,6800,1100,-7.9,mist);unlit(done('Haze'))
veilmat=startmat('Falling shadow',(.057,.043,.046));v,xx,yy=screen()
a=noise(times(v,(11,1,0),-1990,110),1.83,5,.6,-1740,170)
h=mapn(a,.39,.786,0,.452,-1370,158)
k=mathn('ADD',mapn(yy,.368,-.011,0,.81,-1570,670),h,-610,370)
k=mathn('ADD',k,mapn(yy,.85,1.08,0,.691,-1390,890),-270,350)
veil((.005,.006,.009,1),k)
plane(-90,-50,6800,1120,35,veilmat);unlit(done('Edge of the storm'))

group('07 · The breach in the clouds')
shine=startmat('Foil on the horizon',(.92,.51,.19));v,xx,yy=screen()
a=mapn(xx,.713,.900,-1.09,1.09,-1960,866)
b=mapn(yy,.35,1.22,-1,1,-1970,625)
a=mathn('ADD',a,mathn('MULTIPLY',b,-.158,-1510,675),-1150,790)
c=mathn('ADD',mathn('MULTIPLY',a,a,-954,711),mathn('MULTIPLY',b,b,-954,541),-762,589)
rays=noise(times(v,(9,5,0),-1650,48),2.8,7,.66,-1310,68)
c=mathn('MULTIPLY',c,mapn(rays,.32,.72,2.86,.68,-868,56),-599,514)
u=mapn(c,0,.339,.327,0,-379,208)
u=mathn('ADD',u,mapn(c,0,.036,.788,0,-313,598),-107,324)
veil((5.14,3.72,1.59,1),u)
plane(-40,-80,6800,1100,-21.3,shine)
unlit(done('Sunbreak'))
def wheel(r,n,tf,damage=False):
    reset(tf)
    for i in range(n):
        if damage and i in [1,2,3]:continue
        a=V((r*cos(tau*i/n),0,r*sin(tau*i/n)));b=V((r*cos(tau*(i+1)/n),0,r*sin(tau*(i+1)/n)))
        pole(a,b,.127,char,.121,7)
        pole(a*1.04,b*1.04,.072,patina,.077,7)
        pole(V((0,0,0)),a,.088,bark,.055,6)
    pole((0,-.29,0),(0,.28,0),.297,patina,.277,9)
    pole((0,-.43,0),(0,.29,0),.16,rim,.16,9)
    done('Spoked wheel')
p=P(1130,534)
tf=tr(*p)@rot(0,.29,-.31)
wheel(1.86,14,tf@tr(0,-1.29,1.56),True)
wheel(1.86,14,tf@tr(0,1.29,1.56))
reset(tf)
for i in range(6):box(.31,i*.39-.96,1.47,3.96,.38,.231,bark)
for i in range(5):box(-1.57,i*.39-.76,2.21,.191,.378,2.86,oxide if i%2 else blood)
for i in [-1,1]:
    box(3.64,i*.714,1.384,6.65,.19,.175,char)
    box(-1.54,.97*i,2.62,.25,.229,2.14,rim)
box(-1.54,0,3.62,.25,2.31,.17,patina)
done('Ruined chariot',.037)
wheel(1.41,12,tr(*P(1218,557))@rot(.74,-.12,-.27)@tr(0,0,1.12),True)
for a in bpy.context.screen.areas:
    if a.type=='VIEW_3D':
        a.spaces.active.region_3d.view_perspective='CAMERA'
        a.spaces.active.overlay.show_overlays=False
        a.spaces.active.shading.color_type='MATERIAL'
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for dev in prefs.devices:dev.use=dev.type=='OPTIX'
    S.cycles.device='GPU'
draft='draft' in sys.argv
S.cycles.samples=3 if draft else 12
S.render.resolution_percentage=35 if draft else 100
S.render.filepath='//HotGates.png'
bpy.context.preferences.filepaths.save_version=0
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(base/'HotGates.blend'),compress=True)
S.render.filepath=str(base/'HotGates.png')
bpy.ops.render.render(write_still=True)

