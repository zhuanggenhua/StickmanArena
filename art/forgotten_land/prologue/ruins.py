"""Forgotten Land • Ruins of the First Promise. Rebuild using Blender 4.4 background mode."""
from pathlib import Path
import json
source=Path(__file__).resolve().parent.parent/'fracture'/'arena.py'
layout=source.read_text(encoding='utf-8-sig')
# Share the stone shaders and low-level architectural kit; no arena mesh is instantiated.
bowl=layout[:layout.index("group('10  |  The suspended fault')")]+layout[layout.index('def archway('):layout.index("group('32  |  Split arcade')")]
bowl=bowl.replace('(.429,.288,.221)','(.438,.41,.39)').replace('(.41,.174,.085)','(.32,.283,.267)').replace('(.203,.108,.085)','(.114,.133,.166)').replace('(.63,.407,.226)','(.68,.60,.49)').replace('(.806,.623,.39)','(.93,.833,.642)').replace('(.68,.417,.178)','(.84,.58,.32)')
exec(compile(bowl,str(source),'exec'),globals())
S.name='初始遗迹 • The first promise'
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.265,.382,.525,1)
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
            o.data.energy=7.72;o.data.color=(1,.795,.46);o.data.angle=.10
        else:o.data.energy=.71;o.data.color=(.53,.68,1)
group('50 | The stair of renown')
cam=camera('The processional road',(0,-162*cos(a),162*sin(a)),(0,0,0),50)
cam.data.type='ORTHO';cam.data.ortho_scale=1920/px;S.camera=cam
steel=stone('Iron',(.085,.096,.163),.41,.45,False,.36)
silver=stone('Sword edge',(.87,.82,.72),.29,.19,False,.2)
wood=matter('Oak',(.215,.067,.039))
gilt=stone('Forged gold',(1,.51,.066),.31,.23,False,.3)
slate=matter('Shade',(.069,.10,.139))
lapis=matter('Southern sea',(.014,.149,.231))
chalk=matter('White marble',(.80,.78,.735))
jasper=matter('Scattered rust',(.47,.32,.24))
olive=matter('Laurel',(.255,.26,.115))
grass=matter('Copper ferns',(.76,.345,.076))
coal=matter('Coal',(.014,.025,.034))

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
            box(X,Y,-.222,r/round(r/1.9)-.021,b/round(b/2)-.021,.363,pick([loam,rock,chalk]))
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
memorial(117,389,0,2.26,.76)
memorial(791,673,-3.65,1.39,.39)
# Practice platform. The old stair leads out of the torn world.
group('53 | Practise ground')
ramp=[(1742,461,0),(1816,333,3.8),(1866,258,6.06),(1887,225,7.01),(1901,198,7.67)]
paving(ramp,[4.49,4.48,4.5,4.12,4.26],'Processional steps')
for x,y,z,h,r,t in [(1577,461,0,7.56,1.37,-.06),(1642,448,0,3.52,.98,.123),(1853,568,0,6.1,1.29,.259),(1802,268,6.24,5.16,.732,.053),(1402,429,0,4.3,.85,.04),(64,564,0,3.69,1.01,-.17),(270,483,0,3.81,.91,.062),(926,731,-4.1,2.81,.812,.41),(681,293,5.19,4.04,.74,.34)]:
    column(at(x,y,z),h,r,.16,loam,t)
for x,y,z,w,h,k in [(1575,474,0,2.31,5.42,1.1),(282,653,0,2.41,7.4,1.12),(1353,651,0,2.48,7.57,.93)]:
    band(at(x,y,z),7.16 if x==1575 else -.12,w,h,k)
for x,y,z in [(1601,604,0),(1830,618,0),(1571,595,0),(1800,451,0),(1773,357,3.45),(1868,277,6.04),(1446,446,0),(1106,439,0)]:
    reset(tr(*at(x,y,z))@rot(0,0,-.09))
    for a1,s,d,m in [(.22,1.3,.54,rock),(.62,1.07,.26,loam),(1.34,.88,1.42,brick),(2.1,1.19,.19,brass),(2.26,1.13,.24,ivory)]:box(0,0,a1,s,s,d,m)
    done('Stair footings',.026)
reset(tr(*at(1694,545,0))@rot(0,0,-.093))
for sz,w,ma in [(5.92,.08,brass),(6.28,.036,brass)]:
    for j in range(4):
        box(0,sz,.012,2*sz,w,.034,ma,rot(0,0,j*pi/2))
for i in range(4):
    t=i*pi*.5
    pole((cos(t)*5.42,sin(t)*5.42,-.04),(cos(t)*5.42,sin(t)*5.42,.028),.29,brass,n=4)
done('The four corners')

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
altar=tr(*at(400,509,0))
reset(altar)
for h,r,z,m in [(.47,4.14,.24,rock),(.23,3.91,.615,brass),(.76,3.63,1.07,umber),(.19,3.72,1.5,spirit),(.25,3.92,1.74,ivory)]:
    pole((0,0,z-h/2),(0,0,z+h/2),r,m,n=8)
if not after:pole((.99,.42,1.73),(.99,.42,3.95),1.64,rock,n=8)
if not after:pole((.99,.42,3.8),(.99,.42,4.19),1.86,gilt,n=8)
done('Altar of the first part',.042)
disk(altar@tr(-1.48,-1.52,3.87),1.014,-.25)
spike(altar@tr(2.41,.78,.49)@rot(0,.191,0),10.26)
helmet=altar@tr(.91,.34,4.27)@rot(0,0,.344)@scale(1.34)
reset(helmet)
orb((0,0,1.65),1.51,iron,.946,n=24)
pole((0,0,.1),(0,0,1.68),1.438,iron,n=18)
for i in range(18):
    t=i*tau/18
    if sin(t)<-.31:continue
    pole((1.43*cos(t),1.43*sin(t),.021),(1.49*cos(t),1.49*sin(t),1.69),.261,gilt,n=8)
box(0,-1.32,1.01,2.41,.32,1.85,coal)
for d in (-1,1):
    box(d*.969,-1.56,.576,.72,.26,1.22,gilt)
    pole((0,-1.56,1.48),(d*1.407,-1.43,1.9),.182,gilt,n=5)
pole((0,-1.67,.45),(0,-1.65,1.76),.19,gilt,.268,5)
for i in range(22):
    t=-.37+i*.118
    def arcpt(r):return (0,-cos(t)*r,sin(t)*r+1.83)
    pole(arcpt(1.38),arcpt(1.93),.286,gilt,n=6)
    pole(arcpt(1.87),arcpt(2.98+.14*sin(6*t)),.31,scarlet if i>2 else wine,.372,6)
done('Bronze helm and crimson crest',.024)
reset(altar)
for i in range(89):
    t=R(0,tau);r=R(2.22,4.9)
    chip(cos(t)*r,sin(t)*r,R(1.04,10.4),R(.031,.115),spirit)
done('Dust of the returning image')
if after:
    for name in ('Dust of the returning image','Spear','Shield of the forge','Bronze helm and crimson crest'):
        bpy.data.objects[name].hide_render=True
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

for x,y,z,h,r,t in [(26,916,-13,14.5,1.63,.12),(215,1071,-13,11.6,1.82,-.37),(347,987,-13,8.14,.84,.12),(1120,1140,-13,13.41,2.34,.27),(1377,1119,-13,6.61,1.17,-.24),(1635,1022,-10,12.46,1.7,.084),(1877,1090,-10,10,2.44,.34)]:
    ruins(x,y,z,5.89);column(at(x,y,z),h,r,.12,slate,t)
ledge(127,1037,-13,29,12,-.42)
ledge(1779,1052,-10,29,14,-.15)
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

for x,y,z,r in [(100,500,0,3.71),(174,594,0,2.21),(279,469,0,3.16),(422,467,0,3.46),(427,459,0,1.19),(697,259,5.21,1.79),(885,290,5.21,1.71),(755,698,-4.1,2.94),(867,731,-4.1,3.13),(619,748,-4.1,1.2),(1096,599,0,1.13),(1146,459,0,1.75),(1428,458,0,1.76),(1441,599,0,1.21),(1587,471,0,2.41),(1602,617,0,2.16),(1814,587,0,2.46),(1706,445,0,1.44)]:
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
for x,y,z,d,w in [(1898,162,8.69,.29,5.22),(1866,143,8.95,-.17,2.34),(1921,114,9.98,.23,3.84),(1905,74,10.36,-.18,2.26)]:
    reset(tr(*at(x,y,z))@rot(.14,d,-.22))
    box(0,0,-.08,w,1.16,.47,loam)
    box(0,.41,-.41,w*.82,.9,.39,rock)
    for j in range(9):
        chip(R(-w,w),R(-1.7,1.27),R(-2,1),R(.11,.49),pick([rock,loam,brick]))
    done('Stairs undone',.052)
for i in range(2):
    p=at(1873+i*14,142+i*22,8.17)
    for j in range(18):
        chip(p.x+R(-3.75,2.91),p.y+R(-2,1.37),p.z+R(-3,4.2),R(.047,.29),pick([gold,loam,brass]))
done('The departing path')
reset(tr(*at(1280,527)))
for x in (-8.79,8.79):
    for y in (-6.31,6.31):
        box(x,y,.004,1,.043,.014,brass)
        box(x,y,.004,.043,1,.014,brass)
done('Faded studs')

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
dawn=mist('Mother of pearl',(.173,.313,.443),(.824,1.063,1.321),(3.157,2.416,1.516))
deep=mist('Drowned sea',(.105,.185,.274),(.361,.504,.679),(1.34,1.24,.96))
far=mist('High tide',(.198,.324,.481),(.54,.696,.811),(1.96,1.53,1.096))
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
aqueduct(-80,267,-37,147,7,-36,far)
aqueduct(1065,117,-36,131,7,32,far)
aqueduct(980,900,-24,196,6,-54,deep)
aqueduct(-126,703,-42,197,6,39,deep)
for m in [far,deep]:
    for i in range(17):
        x=R(-45,1970);y=R(31,1293);z=R(-37,-29)
        p=at(x,y,z);r=R(.53,3.14)
        reset(tr(*p)@rot(0,R(-.2,.2),R(-1,1)))
        box(0,0,-17,r*2.6,r*2.5,34,m)
        box(0,0,-.61,r*2.94,r*2.9,.82,m)
        if i%3==0:
            for t in (-1,1):pole((r*t,0,0),(r*t,0,r*2.38),r*.254,m,n=7)
            box(0,0,r*2.52,r*2.81,r,.74,m)
        o=done('Spires');o.visible_shadow=False
    for i in range(141):
        p=at(R(-40,1960),R(0,1140),R(-28,-17))
        chip(*p,R(.03,.65),m)
    o=done('Splinters');o.visible_shadow=False
for i in range(346):
    chip(*at(R(-40,1960),R(0,1140),R(-8,3)),R(.014,.067),pick([gold,frost,ivory]))
o=done('Motes');o.visible_shadow=False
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
S.cycles.samples=3 if draft else 9;S.cycles.max_bounces=2
S.render.resolution_percentage=55 if draft else 100
bpy.context.view_layer.update()
for p in roadHi+roadLo:
    projected=world_to_camera_view(S,cam,at(*p))
    assert (round(1920*projected.x),round(1080*(1-projected.y)))==p[:2]
if not after:(folder/'ruins_path.json').write_text(json.dumps(outpath,indent=2),'utf-8')
S.render.filepath='//Ruins.png'
bpy.context.preferences.filepaths.save_version=0
if not draft and not after:bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Ruins.blend'),compress=True)
S.render.filepath=str(folder/('RuinsAfter.png' if after else 'Ruins.png'))
bpy.ops.render.render(write_still=True)