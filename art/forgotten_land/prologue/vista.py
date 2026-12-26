"""Forgotten Land • Ruins of the First Promise. Rebuild using Blender 4.4 background mode."""
from pathlib import Path
import json
source=Path(__file__).resolve().parent.parent/'fracture'/'arena.py'
layout=source.read_text(encoding='utf-8-sig')
# Share the stone shaders and low-level architectural kit; no arena mesh is instantiated.
bowl=layout[:layout.index("group('10  |  The suspended fault')")]+layout[layout.index('def archway('):layout.index("group('32  |  Split arcade')")]
bowl=bowl.replace('(.429,.288,.221)','(.231,.286,.318)').replace('(.41,.174,.085)','(.143,.203,.236)').replace('(.203,.108,.085)','(.033,.071,.118)').replace('(.63,.407,.226)','(.45,.479,.458)').replace('(.806,.623,.39)','(.69,.674,.56)').replace('(.68,.417,.178)','(.84,.58,.32)')
exec(compile(bowl,str(source),'exec'),globals())
S.name='初始遗迹 • The first promise'
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.092,.206,.329,1)
S.view_settings.exposure=.005
px=18.9
a=radians(34.5)
def at(x,y,z=0):
    return V(((x-960)/px,((540-y)/px-z*cos(a))/sin(a),z))

for o in list(S.objects):
    if o.type=='CAMERA':bpy.data.objects.remove(o,do_unlink=True)
    elif o.type=='LIGHT':
        if o.data.energy>5:
            o.rotation_euler=(-V((9,6,10))).to_track_quat('-Z','Y').to_euler()
            o.data.energy=5.08;o.data.color=(1,.765,.476);o.data.angle=.141
        else:o.data.energy=.71;o.data.color=(.22,.51,.83)
group('50 | The stair of renown')
cam=camera('The processional road',(0,-162*cos(a),162*sin(a)),(0,0,0),50)
cam.data.type='ORTHO';cam.data.ortho_scale=1920/px;S.camera=cam
steel=stone('Iron',(.085,.096,.163),.41,.45,False,.36)
silver=stone('Sword edge',(.87,.82,.72),.29,.19,False,.2)
wood=matter('Oak',(.215,.067,.039))
gilt=stone('Forged gold',(1,.51,.066),.31,.23,False,.3)
slate=matter('Shade',(.025,.055,.074))
lapis=matter('Southern sea',(.014,.149,.231))
chalk=matter('White marble',(.534,.58,.567))
jasper=matter('Scattered rust',(.47,.32,.24))
olive=matter('Laurel',(.136,.26,.178))
grass=matter('Copper ferns',(.77,.453,.098))
coal=matter('Coal',(.009,.018,.021))

start=[(125,559,0),(234,554,0),(304,557,0),(425,564,0),(490,554,0)]
end=[(1106,574,0),(1209,579,0),(1340,583,0),(1455,571,0),(1551,550,0),(1694,545,0)]
roadHi=start+[(551,452,2.4),(600,378,4.24),(659,343,5.21),(734,340,5.21),(837,354,5.21),(951,404,4.48),(1032,485,1.95)]+end
roadLo=start+[(511,639,-1.82),(570,740,-4.1),(620,770,-4.1),(689,788,-4.1),(786,795,-4.1),(911,792,-4.1),(995,730,-3.7),(1052,637,-1.53)]+end
outpath={'upper':[p[:2] for p in roadHi],'lower':[p[:2] for p in roadLo],'first':2,'stops':[8,8],'shop':[12,13],'counter':[1280,530],'npc':[827,334],'labels':{'form':[375,666],'loser':[787,423],'chest':[754,896],'shop':[1273,673],'trial':[1691,681]}}
def paving(path,widths,title):
    # A curving deck of individually cut voussoirs. Screen anchors control the step noses.
    ps=[at(*k) for k in path]
    vs=[V((v.x,v.y,0)).normalized() for v in [q-p for p,q in zip(ps,ps[1:])]]
    side=[]
    for i,p in enumerate(ps):
        d=(vs[max(0,i-1)]+vs[min(len(vs)-1,i)]).normalized()
        side.append(V((-d.y,d.x,0))/max(.6,d.dot(vs[max(0,i-1)])))
    reset()
    for i,(p,q) in enumerate(zip(ps,ps[1:])):
        delta=q-p;stairs=abs(delta.z)>.1
        n=round(abs(delta.z)/.265) if stairs else max(2,round(delta.length/1.66))
        n=max(n,2)
        def point(t,r):
            return (p+t*delta+(side[i]*widths[i]*(1-t)+side[i+1]*widths[i+1]*t)*r)[:2]
        for j in range(n):
            z=p.z+delta.z*(j+.5)/n
            s=(j+.006)/n;e=(j+.994)/n
            def course(l,r,z0,z1,m):
                prism([point(s,l),point(e,l),point(e,r),point(s,r)],z0,z1,m)
            course(-1,1,z-2.17,z-.18,rock)
            course(-1.04,1.04,z-1.88,z-1.64,ivory)
            course(-1.06,1.06,z-1.18,z-.85,loam)
            count=1 if stairs else 3
            for k in range(count):
                r1=-.83+(1.66*k/count);r2=r1+1.66/count
                course(r1+.002,r2-.002,z-.5,z,pick([ivory,loam,loam,chalk,loam]))
            for k in (-1,1):
                course(.844*k,k,z-.53,z+.13,loam)
                course(.815*k,.852*k,z-.056,z+.019,brass)
                if R(0,1)<.099:
                    x,y=point(s,.965*k)
                    for dh,w,h,m in [(.25,.58,.52,rock),(.65,.412,.52,brick),(.95,.58,.16,loam)]:box(x,y,z+dh,w,w,h,m)
                if R(0,1)<.47:
                    x,y=point(e,.764*k)
                    chip(x,y,z+.091,R(.054,.24),pick([rock,brick]))
        for v in [p]:
            x,y,z=v
            if i in [0,len(ps)-2]:continue
            r=widths[i]
            pole((x,y,z-1.85),(x,y,z-R(8,17)),r*.79,umber,r*.65,8)
            for t in (-1,1):
                m=v+t*side[i]*r*.76
                pole((m.x,m.y,z-1.74),(m.x,m.y,z-R(6,12)),r*.205,brick,r*.17,6)
    done(title,.024)

paving(roadHi[4:13],[3.92,3.21,3.39,4.17,4.02,4.21,3.28,3.54,3.7],'Path of the fallen')
paving(roadLo[4:14],[3.92,3.85,3.53,4.12,4.61,4.57,4.55,3.84,3.64,3.7],'Under the statue')
paving(end[2:],[3.48,3.53,3.69,3.76],'Last crossing')
def ledge(x,y,z,r,b,t=0):
    reset(tr(*at(x,y,z))@rot(0,0,t))
    for w,h,dep,m in [(1.01,.25,.36,loam),(.93,.36,.71,slate),(1.02,.194,1,rock),(.96,1.34,1.76,brick),(1,.22,2.45,rock),(.89,8,6.61,umber)]:
        box(0,0,-dep,r*w,b*w,h,m)
    for i in range(9):
        X=R(-r*.39,r*.39);Y=R(-b*.41,b*.41)
        pole((X,Y,-5),(X*.91,Y*.92,-R(12,18)),R(.8,2.2),pick([umber,slate,brick]),R(.3,1.56),5)
    for j in range(round(r/1.9)):
        X=-r/2+(j+.5)*r/round(r/1.9)
        for k in range(round(b/2)):
            Y=-b/2+(k+.5)*b/round(b/2)
            box(X,Y,-.222,r/round(r/1.9)-.021,b/round(b/2)-.021,.363,pick([loam,loam,loam,chalk]))
    for i in range(65):
        x0=R(-.5,.5)*r;y0=R(-.49,.49)*b
        if abs(x0/r)+abs(y0/b)>.672:chip(x0,y0,.05,R(.055,.35),pick([rock,loam,brick]))
    done('Carved dais',.046)

ledge(117,540,0,14.2,14,.037)
ledge(351,527,0,17.84,17.49,-.054)
ledge(488,552,0,5.42,11.76,.17)
ledge(788,302,5.21,14.1,14.3,-.058)
ledge(756,748,-4.1,16.7,14.75,.067)
ledge(1269,520,0,21.54,19.8,.011)
ledge(1705,538,0,18.94,20.85,-.093)
def column(p,h,r,k=0,m=chalk,fallen=0):
    reset(tr(*p)@rot(0,fallen,k))
    for z,w,H,ma in [(.23,1.39,.46,rock),(.59,1.18,.29,loam),(.94,1.11,.47,rock),(1.24,1.19,.18,loam),(1.44,1.014,.22,m)]:
        pole((0,0,z-H/2),(0,0,z+H/2),w*r,ma,n=14)
    pole((0,0,1.46),(0,0,h),r*.90,m,r*.762,14)
    for j in range(14):
        X,Y=xy(tau*j/14,r*.897)
        pole((X,Y,1.52),(X*.848,Y*.848,h),r*.107,m,r*.092,7)
    for zz,w,H,ma in [(h,.93,.231,loam),(h+.36,1.12,.52,m),(h+.63,1.28,.16,rock),(h+.9,1.23,.38,ivory)]:
        pole((0,0,zz-H/2),(0,0,zz+H/2),w*r,ma,n=12)
    box(0,0,h+1.25,r*2.65,r*2.65,.38,m)
    done('Fluted capital',.025)
def band(p,z,w,h,bend=0):
    reset(tr(*p))
    pole((-w*.57,0,z),(w*.57,0,z),.064,brass)
    for i in range(14):
        for j in range(19):
            def point(u,v):
                return ((u-.5)*w+v*bend+.41*v*sin(v*4),.22*sin(12*u+v*1.8)-.31*sin(v*pi),z-v*h+(.98*abs(u-.5)+.19*cos(44*u))*v**3)
            add([point(u/14,v/19) for u,v in [(i,j),(i,j+1),(i+1,j+1),(i+1,j)]],[(0,1,2,3)],brass if i in [1,12] or j in [2,17] else vermilion)
    done('Sash')

group('51 | The unnamed hero')
def memorial(x,y,z,k,angle):
    p=at(x,y,z)
    ledge(x,y+19,z-1.22,k*6.4,k*6.06,-.084)
    reset(tr(*p)@rot(0,0,angle)@scale(k))
    sculpt(lambda name,v,f,index:add(v,f,[chalk,rock,slate,ivory][index]))
    done('Victor of an earlier age',.011)
    reset(tr(*p)@rot(0,0,-.084))
    for j in range(4):
        box(0,0,-.21-.39*j,(5+j*.36)*k,(4.31+j*.37)*k,.42,[ivory,brick,rock,loam][j])
    done('Stone reliquary',.04)

memorial(128,424,0,2.43,.864)
group('53 | The entries')
for x,y,z,h,r,t in [(1433,466,0,3.2,.738,-.13),(74,501,0,2.82,.91,.12),(368,475,0,4.42,.935,.31),(907,735,-4.1,2.41,.854,.21),(682,291,5.19,4.16,.697,-.423)]:
    column(at(x,y,z),h,r,.16,loam,t)
for x,y,z,w,h,k in [(297,646,0,2.71,8.9,1.14),(1372,647,0,2.51,7.57,1.52)]:
    band(at(x,y,z),-.12,w,h,k)
for x,y,z in [(1601,604,0),(1830,618,0),(1571,595,0),(1446,446,0),(1106,439,0)]:
    reset(tr(*at(x,y,z))@rot(0,0,-.09))
    for a1,s,d,m in [(.22,1.3,.54,rock),(.62,1.07,.26,loam),(1.34,.88,1.42,brick),(2.1,1.19,.19,brass),(2.26,1.13,.24,ivory)]:box(0,0,a1,s,s,d,m)
    done('Stair footings',.026)
group('54 | Threshold of light')
bronze=stone('Brushed bronze',(.61,.277,.069),.32,.43,False,.34)
night=matter('Green patina',(.032,.109,.119))
lightGold=glow('Firefly gold',(1,.483,.126),4)
sunGlow=glow('Light beyond the threshold',(1,.366,.042),3.42)
whiteGlow=glow('Sliver of dawn',(1,.716,.216),6.64)
gate=tr(*at(1713,388,2.82))
reset(gate)
for i in range(12):
    t=i/11;d=(1-t)*8.74;z=-2.78+t*2.74
    box(0,-d,z-.31,10.6+3.62*(1-t),.826,.56,pick([ivory,loam,chalk]))
    for q in (-1,1):
        box(q*(5.1+(1-t)*1.732),-d,z+.023,.912,.827,.81,brick)
        box(q*(5.04+(1-t)*1.728),-d,z+.451,.953,.827,.088,bronze)
    if i%3==2: box(0,-d-.423,z-.095,4.21,.043,.083,gilt)
for j in range(2):box(0,1.26,-.38-.96*j,16.29+j*.74,4,.79,loam)
done('Landing of promise',.025)
reset(gate)
for d in [-1,1]:
    for z,h,w,b,m in [(0,1.1,3.35,4.27,slate),(1.1,.55,3.14,3.77,rock),(1.65,.26,3.31,3.86,bronze),(1.91,10.02,2.63,3.58,brick),(11.93,.37,3.32,3.79,bronze),(12.3,1.15,3.82,4.12,rock),(13.45,.61,4.11,4.54,ivory)]:
        box(d*6.17,0,z+h/2,w,b,h,m)
    box(d*6.18,-1.884,6.95,1.91,.39,9.78,slate)
    box(d*6.18,-2.132,6.95,.19,.155,8.28,bronze)
    for z in [4.71,8.16]:box(d*6.18,-2.16,z,.79,.21,.79,bronze,tr(d*6.18,0,z)@rot(0,pi*.25,0)@tr(-d*6.18,0,-z))
    box(d*4.681,-.06,6.17,.26,3.62,12.47,bronze)
    box(d*4.49,-.04,6.17,.094,3.69,12.47,lightGold)
    box(d*8.02,.63,4.38,1.24,2.41,9.02,rock)
    box(d*8.61,.71,2.84,.67,2.91,6.24,bronze)
    box(d*8.06,.63,9.05,1.69,2.78,.41,ivory)
    pole((d*6.14,0,14.03),(d*6.14,0,17.09),1.19,brick,.13,n=4)
for z,h,w,b,m in [(12.03,.44,10.26,3.56,bronze),(12.47,1.78,12.87,3.56,slate),(14.24,.38,15.83,3.93,ivory),(14.66,.71,14.81,3.29,rock)]:
    box(0,0,z+h*.5,w,b,h,m)
for d in (-1,1):
    pole((d*6,-.12,15.54),(0,-.12,17.07),.43,loam,n=4)
    pole((d*4.37,-1.9,13.07),(d*1.45,-1.9,13.07),.094,gilt,n=5)
for w,y,m in [(2.07,-1.97,bronze),(1.49,-2.15,night),(.69,-2.34,lightGold)]:
    box(0,y,0,w,.38,w,m,tr(0,0,13.73)@rot(0,pi*.25,0))
box(0,.211,6.36,9.34,.12,12.73,sunGlow)
for idx in range(15):
    w=4.38-idx*.266
    c=glow('Aurora '+str(idx),(1,.322+.033*idx,.021+.012*idx),2.81+idx*.267)
    box(0,.102-.016*idx,6.11,w*2,.052,12.32,c)
box(0,-.186,6.11,.43,.14,12.32,whiteGlow)
for i in range(12):
    box(0,-.32-i*.021,i*.41+.047,4.94+i*.305,.22,.132,lightGold if i<4 else sunGlow)
done('Two towers and the fissure',.046)
for side in [-1,1]:
    reset(gate@tr(side*4.501,-1.182,.161)@rot(0,0,side*1.064))
    # Leaves opening towards the pilgrim.
    box(-side*2.16,0,5.88,4.31,.314,11.81,night)
    for x in [-side*.14,-side*4.19]:
        box(x,-.17,5.88,.29,.414,11.84,bronze)
        box(x,-.37,5.88,.078,.12,11.84,gilt)
    for z in [.32,11.49,6.13]:
        box(-side*2.16,-.201,z,4.31,.289,.49,bronze)
    for z in [3.11,8.74]:
        for d in [-1,1]:
            box(-side*2.16+d*1.31,-.16,z,.116,.19,3.93,bronze)
            box(-side*2.16,-.16,z+d*1.95,2.71,.19,.116,bronze)
        box(-side*2.16,-.281,z,.127,.35,2.43,brass)
    box(-side*4.34,-.028,5.88,.132,.311,11.84,lightGold)
    done('The opened leaf',.029)
def lamp(p,warmth,watts,r):
    o=obj('Bounced light',bpy.data.lights.new('Bounced light','POINT'));o.location=V(p)
    o.data.energy=watts;o.data.color=warmth;o.data.shadow_soft_size=r
lamp(gate@V((0,-3.87,3.28)),(1,.396,.093),2950,2.18)
lamp(gate@V((0,-.57,8.31)),(1,.59,.216),1800,2.51)
lamp(at(136,503,3.88),(1,.447,.122),2460,3.17)
lamp(at(755,325,8.42),(1,.659,.201),1270,3.41)
lamp(at(797,759,-.24),(1,.396,.121),1020,2.18)
reset(gate)
for i in range(76):
    chip(R(-4.85,4.85),R(-10.69,-2.35),R(.74,9.34),R(.018,.086),pick([gold,sunGlow]))
done('Motes of warm light')

after='--after' in sys.argv
group('56 | The mask and shield')
iron=stone('Cast bronze',(.49,.154,.025),.32,.39,False,.6)
scarlet=stone('Horsehair',(.962,.008,.002),.65,.013,False,.14)
spirit=glow('First recall',(1,.695,.246),4.3)
def disk(p0,k=1,rz=0,fallen=False):
    reset(p0@rot(-.507 if not fallen else -.828,0,rz)@scale(k))
    if not fallen:
        for y,r,d,m in [(0,2.47,.58,iron),(-.35,2.34,.29,gilt),(-.53,2.08,.17,wood),(-.66,1.94,.05,wine)]:
            pole((0,y,0),(0,y-d,0),r,m,n=40)
        for i in range(16):
            t=tau*i/16
            orb((2.201*cos(t),-.663,2.201*sin(t)),.096,gilt,n=7)
        for side in (-1,1):
            pole((0,-.763,1.24),(side*1.14,-.763,-1.05),.169,gilt,.225,5)
    else:
        for i in range(21):
            t=.32+i*.243
            def pt(u,v,off):return (cos(u)*v,-off,sin(u)*v)
            for r,q,m,off in [(0,2.4,wood,0),(2.04,2.48,brass,.19),(.28,1.99,steel,.13)]:
                vv=[pt(t,r,off),pt(t+.243,r,off),pt(t+.243,q,off),pt(t,q,off)]
                add(vv+[(x,y+.41,z) for x,y,z in vv],[(0,1,2,3),(4,5,6,7)]+[(l,(l+1)%4,(l+1)%4+4,l+4) for l in range(4)],m)
        orb((0,-.18,0),.66,iron,n=12)
        for i in range(3):
            s=i*.21
            pole((-.08,-.2,.09),(1.54,-.2,-.16+s),.031,coal,.087,4)
    done('Broken rim' if fallen else 'Shield of the forge',.023)
def spike(p0,h=10,broken=False):
    reset(p0)
    pole((0,0,0),(0,0,h),.111,wood,n=9)
    pole((0,0,h-.24),(0,0,h+.13),.19,brass,n=9)
    if not broken:
        pole((0,0,h),(0,0,h+.39),.13,steel,.5,4)
        pole((0,0,h+.39),(0,0,h+2.37),.5,silver,.028,4)
        pole((0,-.15,h+.34),(0,0,h+2.37),.104,gilt,.007,4)
    else:
        for i in range(6):pole((0,0,h),(R(-.24,.26),0,h+R(.24,.67)),.066,wood,.002,n=6)
    done('Shattered ash shaft' if broken else 'Spear')
group('57 | The one who remains')
disk(tr(*at(908,302,5.21))@tr(0,0,.931),.763,.214,True)
spike(tr(*at(739,274,5.21))@rot(.18,-.341,0),4.61,True)
spike(tr(*at(856,284,5.21))@rot(.124,.47,0),5.25,True)
spike(tr(*at(873,311,5.21))@tr(0,0,.281)@rot(0,1.478,-.12),1.76)
# Frayed crimson remnants at the snapped staff.
reset(tr(*at(856,284,5.21))@rot(.124,.47,0))
for j in range(23):
    def torn(v,k):
        return (v*3.18,.25*sin(9*v),4.97+.26*sin(3*pi*v)-.44*v-k*(.87-.4*v))
    add([torn(u/23,k) for u,k in [(j,0),(j,1),(j+1,1),(j+1,0)]],[(0,1,2,3)],wine if j%5==0 else vermilion)
done('Split pennant')
group('58 | The reliquary')
pts=[None]*4+[at(765,786,-4.1)]
# Treasure
reset(tr(*pts[4])@tr(0,2.74,.21)@rot(0,0,-.21)@scale(.52))
box(0,0,2.63,10.89,6.61,5.11,wood)
for z in [.32,4.64]:box(0,0,z,11.55,6.91,.64,gilt)
for x in [-4.67,4.67]:
    box(x,0,2.63,.72,7.08,5.58,gilt)
for k in range(43):
    # Always sample the same coins, so the layout beyond the chest stays identical.
    coin=(R(-4.7,4.7),R(-2.54,2.45),R(5,5.83))
    metal=pick([gold,gilt])
    if not after:orb(coin,.66,metal,.49,8)
box(0,-3.75,3.78,2.16,.57,2.39,gilt)
orb((0,-4.13,3.91),.46,dark,1.38)
done('Winnings',.085)
reset(tr(*pts[4])@tr(0,2.74,.21)@rot(0,0,-.21)@scale(.52)@tr(0,3.4,5.25)@rot(-.65,0,0))
pole((-5.49,0,0),(5.49,0,0),3.48,wood,n=18)
for x in [-5,4.48,-.32]:pole((x,0,0),(x+.63,0,0),3.58,gilt,n=18)
done('Lid',.044)
group('61 | The edge of the stair')
def ruins(x,y,z,r,depth=23):
    p=at(x,y,z);reset(tr(*p)@rot(0,0,R(-.38,.38)))
    for H,w,d,m in [(.28,1.18,0,ivory),(.31,1.095,-.24,slate),(.43,1.21,-.59,rock),(depth,1,-depth*.5-1,brick)]:
        box(0,0,d-H*.31 if H<1 else d,r*w,r*w*.92,H,m)
    for i in range(6):
        u=cos(i*tau/6)*.46*r;v=sin(i*tau/6)*.46*r
        pole((u,v,-1),(u,v,R(-depth*1.3,-depth*.7)),r*R(.19,.30),pick([umber,rock,brick]),r*.16,6)
    done('Collapsed gallery wing',.036)

for x,y,z,h,r,t in [(26,916,-13,14.5,1.63,.12),(215,1071,-13,11.6,1.82,-.37),(323,1117,-13,5.14,.84,.19),(1120,1251,-13,7.41,2.34,.27),(1377,1119,-13,6.61,1.17,-.24),(1635,1022,-10,12.46,1.7,.084),(1877,1090,-10,10,2.44,.34)]:
    ruins(x,y,z,5.89);column(at(x,y,z),h,r,.12,slate,t)


for x,y,h,k,z in [(381,633,4.69,1.21,-.76),(590,464,5.34,1.53,-.72),(896,476,4.78,1.44,-1.94),(1176,637,5.24,1.43,-.47),(1336,637,5.29,1.44,-.47),(1718,665,5.24,1.61,-.57)]:
    reset(tr(*at(x,y,z))@rot(0,0,R(-.096,.092))@scale(k))
    archway(6.15,1.31,-h,h)
    for s in (-1,1):box(2.72*s,0,-h-4.25,.92,1.43,8.52,umber)
    done('Undercroft',.041)
def laurel(cx,cy,cz,k):
    for i in range(15):
        t=R(0,tau);w=R(.07,.23)*k;h=R(.4,1.25)*k
        d=R(.18,1.02)*k;u=cos(t);v=sin(t)
        verts=[(0,0,-.07),(u*d*.65-v*w,v*d*.65+u*w,h*.53),(u*d,v*d,h),(u*d*.65+v*w,v*d*.65-u*w,h*.53)]
        add(verts,[(0,1,2),(2,3,0)],pick([grass,olive,olive]),tr(cx,cy,cz))

for x,y,z,r in [(100,500,0,3.71),(174,594,0,2.21),(279,469,0,3.16),(422,467,0,3.46),(427,459,0,1.19),(697,259,5.21,1.79),(885,290,5.21,1.71),(760,698,-4.1,2.71),(867,731,-4.1,3.13),(619,748,-4.1,1.2),(1096,599,0,1.13),(1146,459,0,1.75),(1428,458,0,1.76),(1441,599,0,1.21),(1585,498,0,1.94),(1602,617,0,2.16),(1814,587,0,2.46),(1520,459,0,1.44)]:
    p=at(x,y,z)
    for i in range(18):
        u=R(-r,r);v=R(-r*.41,r*.43)
        chip(p.x+u,p.y+v,p.z+.11,R(.08,.47),pick([umber,slate,rock,loam]))
        laurel(p.x+u,p.y+v,p.z+.056,R(.49,1.4))
done('Amber grass and shale')

# Fluted pilasters and gilt ledges beneath the ends of the broken causeway.
for x,y,z,h,w in [(76,640,-.08,7.8,1.42),(223,638,-.04,9.21,1.07),(462,642,-.15,8.7,1.19),(1092,629,-.12,7.1,.86),(1262,639,-.19,8.3,1.33),(1432,643,-.39,9.9,.94),(1545,661,-.19,7.8,1.39),(1811,647,-.17,8.84,1.19)]:
    reset(tr(*at(x,y,z))@rot(0,0,.06))
    for dep,s,d,m in [(.58,1.07,.43,ivory),(1,1.17,.31,brass),(1.44,1.27,.52,rock),(h*.5+1.42,.94,h,brick),(h+1.5,1.19,.55,umber)]:
        box(0,0,-dep,w*s*1.68,w*s*1.26,d,m)
    for i in (-1,1):box(i*w*.62,-.61*w,-h/2-1.42,.22,.25,h,rock)
    done('Buttresses',.044)
for x,y,L in [(151,634,16.7),(1278,634,20.83),(1713,660,17.14)]:
    reset(tr(*at(x,y,-.09)))
    for dep,w,d,m in [(.27,.39,.31,loam),(.55,.44,.15,brass),(.73,.37,.17,brick)]:
        box(0,0,-dep,L,w,d,m)
    done('Inlaid cornice',.017)

ledge(775,738,-4.41,14.95,11.23,.01)
reset(tr(*at(786,698,-4.08)))
for d in (-1,1):
    box(d*3.79,1.81,.35,1.51,1.77,.87,rock)
    pole((d*3.79,1.81,.71),(d*3.79,1.81,3.9 if d==1 else 5.62),.54,brick,.47,7)
    box(d*3.79,1.81,1.06,1.28,1.38,.38,brass)
done('Splintered shrine')

group('70 | The empty aqueducts')
random.seed(739)
def mist(name,low,middle,high):
    m=startmat(name,middle)
    pos=node('ShaderNodeNewGeometry',-1200,240).outputs[0]
    sep=node('ShaderNodeSeparateXYZ',-1000,560);bind(sep.inputs[0],pos)
    X,Y,Z=sep.outputs[:]
    height=mathn('ADD',mathn('MULTIPLY',Y,sin(a),-887,500),mathn('MULTIPLY',Z,cos(a),-887,370),-746,521)
    t=mapn(height,-27,14,0,1,-554,454)
    c=mix(t,(*low,1),(*middle,1),-156,450)
    u=mapn(height,2,30,0,1,-554,124)
    c=mix(u,c,(*high,1),59,420)
    b=noise(pos,.05,5,.64,-675,90)
    em=node('ShaderNodeEmission',540,240);bind(em.inputs[0],c);bind(em.inputs[1],mapn(b,.21,.8,.67,1.24,70,80));bind(out.inputs[0],em.outputs[0])
    return m

dawn=mist('Morning sea',(.009,.032,.066),(.19,.52,.686),(.034,.128,.181))
deep=mist('Submerged',(.009,.023,.046),(.044,.111,.157),(.014,.034,.058))
far=mist('Far monuments',(.016,.056,.092),(.087,.215,.301),(.061,.134,.198))
box(0,104,-68,235,312,1,dawn)
o=done('Cloud shelf');o.visible_diffuse=False;o.visible_shadow=False
def aqueduct(x,y,z,w,k,skew,mat):
    for j in range(k):
        p=at(x+j*w,y+skew*j,z)
        reset(tr(*p)@rot(0,0,atan2(-skew/sin(a),w))@scale((w/px)/5.62))
        archway(5.74,1.7,-4.81,4.81)
        for t in (-2.6,2.6):box(t,0,-15,.72,1.6,21,rock)
        o=done('Distant passage');o.visible_shadow=False
        for s in o.material_slots:s.material=mat

aqueduct(-82,371,-35,230,4,-64,deep)
aqueduct(1084,97,-35,297,4,39,deep)
aqueduct(-20,924,-37,263,8,-31,deep)
for mat,sites in [(far,[(171,179,6,.12),(340,273,2.17,.16),(461,126,2.3,.26),(738,154,3.36,.09),(898,63,3.3,-.09),(1273,87,2.6,-.15),(1370,160,1.46,-.11),(1646,52,4.81,.16),(1913,89,2.79,-.23)]),(deep,[(32,305,2,.14),(329,257,2.36,.18),(527,315,1.14,-.27),(1455,130,4.5,-.171),(1532,145,1.92,-.17),(985,406,1.84,.16),(813,569,2.41,.28),(1885,311,3.12,.06)])]:
    for x,y,r,tilt in sites:
        p=at(x,y,-38 if mat==deep else -51)
        reset(tr(*p)@rot(0,tilt,R(-.49,.49)))
        box(0,0,-27,r*1.76,r*1.74,54,mat)
        for k in [-1,1]:
            for j in [-1,1]:
                box(k*r*.88,j*r*.88,-21,r*.28,r*.33,42+r*1.48,mat)
        for d in range(10):
            box(0,0,-d*6.41,r*2.1,r*2.07,.79,mat)
        pole((0,0,.25),(0,0,r*2.4),r*.86,mat,.07,4)
        o=done('Spears against the sky');o.visible_shadow=False
    for i in range(129):
        p=at(R(-40,1960),R(0,1140),R(-38,-27))
        chip(*p,R(.06,.72),mat)
    o=done('Fragments');o.visible_shadow=False
def haze(name,z,offset,f,density):
    m=startmat(name,(.23,.52,.63))
    pos=node('ShaderNodeNewGeometry',-1830,240).outputs[0]
    sep=node('ShaderNodeSeparateXYZ',-1510,561);bind(sep.inputs[0],pos)
    X,Y,Z=sep.outputs[:]
    stretch=node('ShaderNodeVectorMath',-1501,77);stretch.operation='MULTIPLY'
    bind(stretch.inputs[0],pos);stretch.inputs[1].default_value=(1,1.41,1)
    b=noise(stretch.outputs[0],f,5,.59,-1190,172)
    d=noise(pos,.107,5,.61,-1120,-211)
    wave=mathn('ADD',b,mathn('MULTIPLY',d,.36,-897,58),-682,82)
    height=mathn('ADD',mathn('MULTIPLY',Y,sin(a),-887,500),mathn('MULTIPLY',Z,cos(a),-887,370),-746,521)
    center=mathn('SUBTRACT',height,offset,-461,670)
    center=mathn('ABSOLUTE',center,0,-254,645)
    ell=mapn(center,.81,20,1,0,-144,417)
    xlight=mathn('ADD',X,mathn('MULTIPLY',height,-.53,-886,1041),-668,997)
    key=mathn('ABSOLUTE',mathn('SUBTRACT',xlight,1,-617,1202),0,-491,1270)
    warm=mapn(key,0,46,.96,.025,-312,958)
    cloud=mapn(wave,.45,.96,0,density,-401,-215)
    alpha=mathn('MULTIPLY',cloud,ell,190,599)
    dark=mix(warm,(.009,.114,.193,1),(.209,.542,.599,1),-80,1080)
    hi=mix(warm,(.25,.631,.786,1),(1.47,1.342,.914,1),-80,881)
    c=mix(mapn(d,.42,.77,0,1,-656,-273),dark,hi,242,1074)
    sf=node('ShaderNodeEmission',520,210);bind(sf.inputs[0],c)
    trn=node('ShaderNodeBsdfTransparent',491,512)
    mixs=node('ShaderNodeMixShader',770,373);bind(mixs.inputs[0],alpha);bind(mixs.inputs[1],trn.outputs[0]);bind(mixs.inputs[2],sf.outputs[0]);bind(out.inputs[0],mixs.outputs[0])
    add([(-81,-41,z),(81,-41,z),(81,192,z),(-81,192,z)],[(0,1,2,3)],m)
    ob=done(name);ob.visible_shadow=False;ob.visible_diffuse=False;ob.visible_glossy=False
haze('Stratus',-30,15,.033,.86)
haze('Northern drift',-23,8,.065,.47)
haze('Vapor below',-19,-14,.051,.52)
for i in range(310):
    chip(*at(R(-40,1960),R(0,1140),R(-8,3)),R(.017,.078),pick([gold,frost,ivory]))
o=done('Motes');o.visible_shadow=False
S.use_nodes=True
tree=S.node_tree;tree.nodes.clear()
layers=tree.nodes.new('CompositorNodeRLayers');layers.location=(-377,0)
g=tree.nodes.new('CompositorNodeGlare');g.glare_type='FOG_GLOW';g.quality='HIGH';g.location=(-80,0)
if 'Threshold' in g.inputs:g.inputs['Threshold'].default_value=2.45
else:g.threshold=1.91
if 'Size' in g.inputs:g.inputs['Size'].default_value=.49
else:g.size=8
co=tree.nodes.new('CompositorNodeComposite');co.location=(241,0)
tree.links.new(layers.outputs['Image'],g.inputs[0]);tree.links.new(g.outputs[0],co.inputs[0])

group('74 | Amber reeds in the trade wind')
fern=matter('Reeds',(.045,.168,.139))
blades=matter('Pale leaf',(.293,.39,.163))
seedHead=matter('Amber',(.944,.52,.077))
fresh=glow('Glint of light',(.856,.485,.112),1.54)
nears=glow('Thicket',(.006,.022,.032),.897)
near2=glow('Bent grass',(.012,.053,.058),1)
def meadow(p,k,foreground=False):
    n=6
    for j in range(n):
        h=k*R(.48,1.34);dx=k*R(.19,.97);dy=k*R(-.28,.28);w=k*R(.032,.091)
        lean=k*R(-.37,.34);v=[]
        m=pick([nears,near2]) if foreground else pick([grass,olive,blades,fern])
        for t in [0,.25,.5,.75,1]:
            c=p+V((t*t*dx+t*lean,t*dy,h*(t-.13*t**2)))
            for d in [-1,1]:v.append(tuple(c+V((w*(1-t)*d,d*w*.41,0))))
        add(v,[(i*2,i*2+1,i*2+3,i*2+2) for i in range(4)],m)
        if j%4==0:
            for q in range(4):
                d=c+V((.077*k*q,0,.087*k*q))
                add([tuple(d+V(v)*k) for v in [(-.054,0,0),(.08,0,.031),(.18,0,.21),(.011,0,.117)]],[(0,1,2,3)],nears if foreground else pick([seedHead,seedHead,fresh]))
for x,y,z,ww,h in [(66,480,0,64,1.36),(388,465,0,66,.94),(251,604,0,84,.83),(650,291,5.21,35,1.21),(891,258,5.21,29,1.11),(876,728,-4.1,36,1.41),(665,736,-4.1,29,1.21),(1447,483,0,27,1.21),(1583,588,0,46,1.04),(1852,573,0,32,1.84),(1103,441,0,36,.89)]:
    for i in range(32):meadow(at(x+R(-ww,ww),y+R(-19,19),z-.054),h*R(.62,1.52))
done('The high meadows')
for x,y,z,count in [(333,647,0,10),(379,647,0,5),(642,419,5.21,7),(839,413,5.21,3),(1205,644,0,7),(1780,661,0,9),(737,857,-4.1,6)]:
    for j in range(count):
        p=at(x+R(-32,32),y+R(0,22),z+.11)
        L=R(1.69,6.91)
        pole(p,p+V((.3,0,-L)),.023,fern,n=4)
        for m in range(round(L*3.82)):
            k=R(.46,1)
            d=V((.046*m+.038,0,-m*.26))+p
            u=R(.16,.47)*(-1 if m%2 else 1)
            add([d,d+V((u,0,-.18)),d+V((u*.49,0,-.52)),d+V((-.03,0,-.32))],[(0,1,2,3)],pick([olive,fern,fern,blades]))
done('Hanging laurels')
for x0,x1,y0,y1 in [(-55,361,849,1121),(1536,1990,1134,869)]:
    for j in range(82):
        t=j/81;x=x0+t*(x1-x0);y=y0+(y1-y0)*t+R(-24,28)+21*sin(10*t)
        p=at(x,y,9)
        chip(*p,R(.34,1.38),pick([nears,near2]))
        box(p.x,p.y,p.z-8,1.93,1.9,15,nears)
        meadow(p,R(.93,3.48),True)
front=done('In the grass');front.visible_shadow=False;front.visible_diffuse=False
# A field of sun streaks in the distance. The oblique bands are in camera space.
def shafts(z,name,strength,warm):
    m=startmat(name,(.77,.65,.31))
    pos=node('ShaderNodeNewGeometry',-1840,240).outputs[0]
    sep=node('ShaderNodeSeparateXYZ',-1550,561);bind(sep.inputs[0],pos)
    X,Y,Z=sep.outputs[:]
    height=mathn('ADD',mathn('MULTIPLY',Y,sin(a),-1300,517),mathn('MULTIPLY',Z,cos(a),-1300,289),-1050,547)
    slant=mathn('SUBTRACT',X,mathn('MULTIPLY',height,.764,-849,806),-644,900)
    beam=node('ShaderNodeCombineXYZ',-417,931)
    bind(beam.inputs[0],slant);bind(beam.inputs[1],mathn('MULTIPLY',height,.055,-697,685))
    b=noise(beam.outputs[0],.136,2,.476,-184,887)
    s=mapn(b,.418,.783,0,strength,22,847)
    fade=mapn(height,-11,27,0,1,-117,477)
    alpha=mathn('MULTIPLY',s,fade,279,672)
    emission=node('ShaderNodeEmission',591,271);bind(emission.inputs[0],(*warm,1));bind(emission.inputs[1],1.577)
    clear=node('ShaderNodeBsdfTransparent',610,529)
    m1=node('ShaderNodeMixShader',843,392);bind(m1.inputs[0],alpha);bind(m1.inputs[1],clear.outputs[0]);bind(m1.inputs[2],emission.outputs[0]);bind(out.inputs[0],m1.outputs[0])
    add([(-81,-82,z),(81,-82,z),(81,185,z),(-81,185,z)],[(0,1,2,3)],m)
    ob=done(name);ob.visible_shadow=False;ob.visible_diffuse=False;ob.visible_glossy=False
shafts(-18,'Beams through the clouds',.114,(.999,.771,.412))
shafts(30,'Late morning',.036,(.91,.725,.425))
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
draft='--draft' in sys.argv
S.cycles.samples=3 if draft else 6;S.cycles.max_bounces=2
S.render.resolution_percentage=55 if draft else 100
bpy.context.view_layer.update()
for p in roadHi+roadLo:
    projected=world_to_camera_view(S,cam,at(*p))
    assert (round(1920*projected.x),round(1080*(1-projected.y)))==p[:2]
if not after:(folder/'vista_path.json').write_text(json.dumps(outpath,indent=2),'utf-8')
S.render.filepath='//Vista.png'
bpy.context.preferences.filepaths.save_version=0
if not draft and not after:bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Vista.blend'),compress=True)
S.render.filepath=str(folder/('VistaAfter.png' if after else 'Vista.png'))
bpy.ops.render.render(write_still=True)