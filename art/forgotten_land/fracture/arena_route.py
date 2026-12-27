"""The last victor. Blender 4.4 — folded spectator terraces and processional road."""
from pathlib import Path
import json
source=Path(__file__).with_name('arena.py')
bowl=source.read_text(encoding='utf-8-sig').partition('# The landscape')[0]
# Open two additional gallery bays for the incoming stairs.
bowl=bowl.replace('if i in (5,6):continue','if i in (5,6,9,10,11):continue').replace('[1,2,2,1,1,0,0,1,2,2,1,1]','[1,2,2,1,1,0,0,1,2,0,0,0]')
bowl=bowl.replace(',(160,11.06,7,4.5,1.68)','').replace(',145,172,-12,193',',136,-12')
bowl=bowl.replace('(.429,.288,.221)','(.438,.41,.39)').replace('(.41,.174,.085)','(.32,.283,.267)').replace('(.203,.108,.085)','(.114,.133,.166)').replace('(.63,.407,.226)','(.68,.60,.49)').replace('(.806,.623,.39)','(.93,.833,.642)').replace('(.68,.417,.178)','(.84,.58,.32)')
exec(compile(bowl,str(source),'exec'),globals())
S.name='Elysium • The last victor'
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.21,.31,.47,1)
S.view_settings.exposure=.005
px=18.9
a=radians(34.2)
def at(x,y,z=0):
    return V(((x-960)/px,((540-y)/px-z*cos(a))/sin(a),z))
goal=at(1602,542)
for o in list(S.objects):
    if o.type=='MESH':o.matrix_world=tr(*goal)@rot(0,0,.053)@o.matrix_world
    if o.type=='CAMERA':bpy.data.objects.remove(o,do_unlink=True)
    elif o.type=='LIGHT':
        if o.data.energy>5:
            o.rotation_euler=(-V((8,8,11))).to_track_quat('-Z','Y').to_euler()
            o.data.energy=7.24;o.data.color=(1,.795,.46);o.data.angle=.10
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
roadHi=[(165,562,0),(244,555,0),(378,481,1.4),(524,370,4.2),(636,309,6.2),(757,296,6.2),(909,301,6.2),(1037,319,6.2),(1197,413,2.59),(1313,462,0),(1440,510,0),(1602,542,0)]
roadLo=[(165,562,0),(244,555,0),(363,695,-3.7),(482,756,-5.3),(582,795,-5.3),(756,835,-5.3),(891,829,-5.3),(1015,795,-5.3),(1090,762,-5.3),(1233,709,-4.22),(1364,625,-1.11),(1422,600,0),(1602,542,0)]
outpath={'upper':[p[:2] for p in roadHi],'lower':[p[:2] for p in roadLo],'stops':[[5],[4,8]],'labels':[[[823,392]],[[638,895],[1136,863]]],'goalLabel':[1610,718]}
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
                if R(0,1)<.14:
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
paving(roadHi[1:-1],[4.6,3.7,3.5,4.6,4.37,4.48,4.13,3.81,3.4,2.8],'Upper • marble flights')
paving(roadLo[1:-1],[4.5,3.61,4.12,5.04,4.42,4.79,4.52,4.86,4.2,3.61,2.67],'Lower • the market arcade')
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
ledge(122,567,0,18,14,.077)
ledge(809,261,6.2,15,11,.051)
ledge(643,762,-5.30,17,12,-.21)
ledge(1155,723,-5.3,14,10,.44)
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
# The last winner, tilted over the stair landing.
group('55 | Immortal')
heroFoot=at(256,368,1.42)
ledge(256,383,.66,14,11,-.13)
reset(tr(*heroFoot)@rot(0,0,.87)@scale(2.16))
sculpt(lambda name,v,f,index:add(v,f,[chalk,rock,slate,ivory][index]))
done('The last victor',.012)
for j in range(4):
    x,y,z=heroFoot;box(x,y,z-.21-.39*j,10+j*.8,8.2+j*.7,.42,[ivory,brick,rock,loam][j])
done('Stone reliquary',.04)
for x,y,z,h,r,t in [(38,586,0,18.5,1.51,0),(101,512,0,8.21,.93,.06),(419,325,-3,9.67,1.07,-.16),(514,261,-4,6.72,.79,0),(704,226,6.2,7.58,1.11,-.13),(934,204,3,10.22,1.35,.08),(1024,212,2,4.81,1.17,.24),(1225,372,-.61,9.14,1.33,0),(148,824,-4,4.45,1.72,.12)]:
    column(at(x,y,z),h,r,.042,loam,t)
band(at(48,574,0),15,3.45,11,1.8)
band(at(932,221,3),10,2.93,7.9,.62)
band(at(1224,377,-.61),8,2.61,7.27,1.43)
group('60 | Places of trade')
pts=[at(0,0),at(641,792,-5.3),at(1150,752,-5.3),at(0,0),at(818,295,6.2)]
# Merchant
reset(tr(*pts[1])@tr(0,2.7,0)@rot(0,0,-.16)@scale(.675))
for x in (-5.6,5.6):
    pole((x,0,0),(x,0,9.6),.23,wood)
    pole((x,4,0),(x,4,10.8),.25,wood)
    orb((x,4,11.3),.55,gilt)
box(0,.23,1.73,11.6,3.12,3.46,wood)
for z in [.5,2.88,3.55]:box(0,0,z,12.1,3.09,.31,brass)
for j in range(9):
    x=(j-4)*1.52;m=lapis if j%2==0 else ivory
    q=[(-2,8.33),(.12,8.68),(4,11.64),(7.2,9)]
    for (y,z),(Y,Z) in zip(q,q[1:]):
        add([(x+k*.776,l,h) for k in (-1,1) for l,h in ((y,z),(Y,Z))],[(0,1,3,2)],m)
    box(x,-2,7.88,1.55,.21,1.13,m)
    orb((x,-2,7.45),.77,m,.76)
    box(x,-2.12,8.38,1.55,.07,.16,gilt)
    if j not in (0,8):
        for t in range(6):
            orb((x+R(-.45,.45),R(-1,.1),R(3.75,4.23)),.47,pick([gold,gilt,vermilion]),n=8)
for x in [-5.51,5.51]:
    pole((x,-1,8),(x,-1,6),.046,brass)
    orb((x,-1,5.76),.63,flame,1.31)
done('Scarlet market',.046)
# Anvil with a silver sword buried edge down.
reset(tr(*pts[2])@tr(0,2.3,0)@rot(0,0,.15)@scale(.576))
pole((0,0,0),(0,0,2.25),4.3,wood,n=12)
for h in [.34,1.75]:pole((0,0,h),(0,0,h+.35),4.43,steel,n=12)
box(0,0,2.72,7,4.66,.96,steel)
box(0,0,3.98,4.06,3,2.6,steel)
box(0,0,5.27,8.7,4.19,2.45,steel)
box(0,0,6.53,9.1,4.58,.49,silver)
pole((-4,0,5.59),(-8.3,0,6.46),1.82,steel,.14,12)
pole((4.33,0,5.94),(6.52,0,6.05),1,steel,.77,5)
done('Anvil',.16)
reset(tr(*pts[2])@tr(.41,2.29,3.88)@scale(.576)@rot(0,.41,0))
box(0,0,2.82,1.67,.24,5.88,silver)
box(0,-.17,2.82,.24,.12,5.88,brass)
box(0,0,5.86,4.59,.92,.66,gilt)
pole((0,0,6),(0,0,8.55),.39,wine)
orb((0,0,8.62),.67,gilt)
done('Tempering',.088)
# Treasure
reset(tr(*pts[4])@tr(0,2.74,.21)@rot(0,0,-.21)@scale(.651))
box(0,0,2.63,10.89,6.61,5.11,wood)
for z in [.32,4.64]:box(0,0,z,11.55,6.91,.64,gilt)
for x in [-4.67,4.67]:
    box(x,0,2.63,.72,7.08,5.58,gilt)
for k in range(43):orb((R(-4.7,4.7),R(-2.54,2.45),R(5,5.83)),.66,pick([gold,gilt]),.49,8)
box(0,-3.75,3.78,2.16,.57,2.39,gilt)
orb((0,-4.13,3.91),.46,dark,1.38)
done('Winnings',.085)
reset(tr(*pts[4])@tr(0,2.74,.21)@rot(0,0,-.21)@scale(.651)@tr(0,3.4,5.25)@rot(-.65,0,0))
pole((-5.49,0,0),(5.49,0,0),3.48,wood,n=18)
for x in [-5,4.48,-.32]:pole((x,0,0),(x+.63,0,0),3.58,gilt,n=18)
done('Lid',.044)

group('64 | Castle walls')
def ruins(x,y,z,r,depth=23):
    p=at(x,y,z);reset(tr(*p)@rot(0,0,R(-.38,.38)))
    for H,w,d,m in [(.28,1.18,0,ivory),(.31,1.095,-.24,slate),(.43,1.21,-.59,rock),(depth,1,-depth*.5-1,brick)]:
        box(0,0,d-H*.31 if H<1 else d,r*w,r*w*.92,H,m)
    for i in range(6):
        u=cos(i*tau/6)*.46*r;v=sin(i*tau/6)*.46*r
        pole((u,v,-1),(u,v,R(-depth*1.3,-depth*.7)),r*R(.19,.30),pick([umber,rock,brick]),r*.16,6)
    done('Collapsed gallery wing',.036)
for args in [(417,326,-3,5.3),(513,261,-4,4.2),(933,205,3,6.3),(1024,212,2,4.4),(1225,373,-.61,5.3),(148,824,-4,9.2)]:
    ruins(*args)
# In the shadow of the gallery, fragments of a second processional colonnade.
for x,y,z,h,t in [(690,430,2.45,4.9,-.12),(1060,449,1.52,4.43,.17),(460,511,-1,3.8,-.33)]:
    p=at(x,y,z)
    reset(tr(*p)@rot(0,0,t)@scale(1.54))
    archway(6.15,1.31,-h,h)
    for side in (-1,1):
        box(2.72*side,0,-h-3.83,.92,1.43,7.75,umber)
    done('Undercroft',.024)
# The pennants trace the edge of the precipice.
for x,y,z,w,h,tilt in [(93,640,-.15,2.52,8.4,.8),(738,365,6.04,2.38,7.59,1.03),(491,794,-5.72,2.53,7.1,.61),(1294,718,-5.5,1.96,5,.32),(1608,694,-.46,3.16,7.04,-.43)]:
    band(at(x,y,z),0,w,h,tilt)
# Collapsed spectator wing: only the pillars at the sides remain.
for x,y,z,h,r,tilt in [(-22,1010,-13,16.42,2,.11),(203,1095,-12,12.6,2.11,-.23),(396,1148,-10,6,1.72,.05),(1435,1191,-12,9.6,2.04,-.29),(1742,1153,-12,16.7,2.21,.27),(1919,1144,-12,19.23,2.34,.07)]:
    ruins(x,y,z,r*3.45)
    column(at(x,y,z),h,r,.12,slate,tilt)
ledge(58,1063,-12,24,13,-.15)
ledge(1838,1095,-12,36,19,.08)
for x,y,z,w in [(1516,839,-14,1.21),(1674,812,-13,1.78),(1749,769,-13,.88),(100,797,-7,.95),(486,322,-3,.826)]:
    p=at(x,y,z)
    reset(tr(*p)@rot(.12,.17,.03))
    for j in range(3):
        chip(j*w*.43,0,-.8*j,w*R(.47,1.32),pick([rock,umber,slate]))
    done('Loose stones')
group('66 | The smithy')
reset(tr(*at(1239,707,-5.3))@rot(0,0,.24))
for i in range(6):
    box(0,0,.34+i*.594,3.32-.093*i,2.97,.59,pick([brick,umber,brick,slate]))
box(0,0,3.58,3.51,3.13,.47,rock)
box(0,0,4.24,2.36,2.42,1.11,umber)
box(0,0,5.92,1.79,1.96,2.57,brick)
for h in [5.03,6.72,7.36]:box(0,0,h,2.15,2.19,.18,steel)
box(0,-1.54,1.71,1.81,.33,2.14,coal)
for i in range(12):
    ang=i*pi/11
    box(0,0,0,.34,.56,.57,rock,tr(cos(ang)*1.06,-1.58,2.15+1.05*sin(ang))@rot(0,-ang,0))
for i in range(15):
    x=R(-.71,.71)
    pole((x,-1.79,.71),(x+R(-.36,.42),-1.771,R(1.41,2.73)),.26,pick([ember,flame,gold]),.026,n=6)
for j in range(22):chip(R(-.71,1.81),-1.84,R(1.5,7.19),R(.026,.081),gold)
done('Fire of the pit',.052)
o=obj('Forge light',bpy.data.lights.new('Fire','POINT'));o.location=at(1236,730,-5.3)+V((0,0,1.89));o.data.energy=860;o.data.color=(1,.23,.034);o.data.shadow_soft_size=1.8
for x,y,z,r in [(540,766,-5.3,.96),(739,766,-5.3,1.14),(765,785,-5.3,.87),(1018,775,-5.3,.81)]:
    p=at(x,y,z);reset(tr(*p)@rot(0,0,R(-.24,.24))@scale(r))
    for h in [0,.84]:
        pole((0,0,h),(0,0,h+.93),.76 if h else .684,wood,.684 if h else .76,n=9)
    for h in [.21,.87,1.46]:pole((0,0,h),(0,0,h+.14),.78,steel,n=9)
    done('Barrel')
# Small scrub and broken masonry around the outer contours.
def laurel(cx,cy,cz,k):
    for i in range(15):
        t=R(0,tau);w=R(.07,.23)*k;h=R(.4,1.25)*k
        d=R(.18,1.02)*k;u=cos(t);v=sin(t)
        verts=[(0,0,-.07),(u*d*.65-v*w,v*d*.65+u*w,h*.53),(u*d,v*d,h),(u*d*.65+v*w,v*d*.65-u*w,h*.53)]
        add(verts,[(0,1,2),(2,3,0)],pick([grass,olive,olive]),tr(cx,cy,cz))
for x,y,z,r in [(133,515,0,5),(270,411,1.31,3),(470,400,2.64,3),(828,250,6.2,5.44),(562,750,-5.3,1.83),(727,785,-5.3,2.62),(1110,719,-5.3,2.88),(1288,482,0,1.5),(1436,659,-.28,2.4),(1820,531,0,2.47)]:
    p=at(x,y,z)
    for i in range(13):
        u=R(-r,r);v=R(-r*.38,r*.38)
        chip(p.x+u,p.y+v,p.z+.17,R(.15,.61),pick([umber,slate,rock,loam]))
        laurel(p.x+u,p.y+v,p.z+.08,R(.32,1.02))
done('Weeds')

group('68 | The shattered oath')
cx,cy,cz=at(911,574,.5)
bladeBase=tr(cx,cy,cz)@rot(.12,.48,-.061)
reset(bladeBase)
# A fractured blade suspended point-down through the chasm, catching last light.
for sign in (-1,1):
    edge=2.13*sign; inner=1.54*sign
    add([(0,-.56,0),(inner,0,0),(inner*.74,0,-18.78),(0,-.4,-24.66)],[(0,1,2,3)],ivory if sign==1 else rock)
    add([(inner,0,0),(edge,.12,0),(edge*.79,.12,-18.43),(inner*.74,0,-18.78)],[(0,1,2,3)],chalk)
    add([(.08*sign,-.58,-.73),(.23*sign,-.58,-.73),(.08*sign,-.471,-11.32)],[(0,1,2)],brass)
    pole((sign*1.77,0,-.13),(sign*5.56,0,-1.39),.61,gilt,.39,5)
    pole((sign*5.56,0,-1.39),(sign*6.71,0,-.72),.52,gilt,.072,5)
    orb((sign*5.49,0,-1.37),.51,gold,n=6)
    pole((sign*.28,0,-.14),(sign*2.07,0,-3.36),.44,gilt,.042,4)
box(0,0,.13,5.25,1.29,1.19,brass)
box(0,-.31,-.06,2.83,1.79,2.83,gilt,rot(0,.785,0))
box(0,-1.23,-.06,1.79,.61,1.79,wine,rot(0,.785,0))
orb((0,-1.57,-.09),.51,ember,1.51,6)
pole((0,0,.43),(0,0,6.42),.66,steel,.49,8)
for i in range(9):pole((0,0,1.11+i*.554),(0,0,1.27+i*.554),.72-i*.018,gilt,n=8)
pole((0,0,5.59),(0,0,6.22),.83,gilt,.94,8)
orb((0,0,6.69),1.08,gilt,1.31,7)
orb((0,-.87,6.69),.45,vermilion,1.51,6)
done('Sword of the last victor',.045)
reset(tr(cx,cy,cz))
pole((-5.41,.12,1.26),(-5.52,-1.68,1.67),.392,wine,.49,9)
orb((-5.55,-1.57,1.68),.59,vermilion,1.05,9)
pole((-5.67,-1.62,1.63),(-6.69,-1.74,-.47),.382,vermilion,.15,7)
for j in range(37):
    for i in range(7):
        def scarf(u,v):
            return (-5.6-9*v+.85*sin(10*v)+(u-.5)*(2.38-.46*v),-1.53-.31*sin(9*u+v*6),1.66+2.43*sin(5*v)-8*v+.31*sin(u*4+v*8))
        add([scarf(h/7,k/37) for h,k in [(i,j),(i,j+1),(i+1,j+1),(i+1,j)]],[(0,1,2,3)],brass if i==5 else vermilion)
done('A pennant from a lost tourney')

group('70 | The empty aqueducts')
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
dawn=mist('Mother of pearl',(.017,.035,.065),(.60,.799,.935),(2.61,1.93,1.18))
deep=mist('Drowned sea',(.038,.061,.105),(.199,.312,.399),(.894,.773,.604))
far=mist('High tide',(.069,.109,.16),(.36,.536,.617),(1.35,1.12,.756))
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
aqueduct(-90,219,-31,125,18,-11,far)
aqueduct(652,552,-29,142,11,-22,deep)
aqueduct(-140,682,-40,139,14,31,deep)
for m in [far,deep]:
    for i in range(38):
        x=R(-45,1970);y=R(0,1119);z=R(-37,-29)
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
S.cycles.samples=3 if draft else 6;S.cycles.max_bounces=2
S.render.resolution_percentage=55 if draft else 100
bpy.context.view_layer.update()
for p in roadHi+roadLo:
    projected=world_to_camera_view(S,cam,at(*p))
    assert (round(1920*projected.x),round(1080*(1-projected.y)))==p[:2]
(folder/'arena_path.json').write_text(json.dumps(outpath,indent=2),'utf-8')
S.render.filepath='//Arena-route.png'
bpy.context.preferences.filepaths.save_version=0
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Arena-route.blend'),compress=True)
S.render.filepath=str(folder/'Arena-route.png')
bpy.ops.render.render(write_still=True)