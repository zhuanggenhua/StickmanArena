"""Forgotten Land • Ruins of the First Promise. Rebuild using Blender 4.4 background mode."""
from pathlib import Path
import json
source=Path(__file__).resolve().parent.parent/'fracture'/'arena.py'
layout=source.read_text(encoding='utf-8-sig')
# Share the stone shaders and low-level architectural kit; no arena mesh is instantiated.
bowl=layout[:layout.index("group('10  |  The suspended fault')")]+layout[layout.index('def archway('):layout.index("group('32  |  Split arcade')")]
bowl=bowl.replace('(.429,.288,.221)','(.231,.286,.318)').replace('(.41,.174,.085)','(.143,.203,.236)').replace('(.203,.108,.085)','(.033,.071,.118)').replace('(.63,.407,.226)','(.45,.479,.458)').replace('(.806,.623,.39)','(.69,.674,.56)').replace('(.68,.417,.178)','(.84,.58,.32)')
exec(compile(bowl,str(source),'exec'),globals())
S.name='遗忘之地 • The passing world'
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.079,.149,.264,1)
S.view_settings.exposure=.005
px=24.6
a=radians(26.5)
def at(x,y,z=0):
    return V(((x-1840)/px,((540-y)/px-z*cos(a))/sin(a),z))

for o in list(S.objects):
    if o.type=='CAMERA':bpy.data.objects.remove(o,do_unlink=True)
    elif o.type=='LIGHT':
        if o.data.energy>5:
            o.rotation_euler=(-V((9,6,10))).to_track_quat('-Z','Y').to_euler()
            o.data.energy=6.37;o.data.color=(1,.716,.386);o.data.angle=.141
        else:o.data.energy=.56;o.data.color=(.22,.51,.83)
group('50 | The stair of renown')
cam=camera('The processional road',(0,-162*cos(a),162*sin(a)),(0,0,0),50)
cam.data.type='ORTHO';cam.data.ortho_scale=3680/px;S.camera=cam
slate=matter('Shade',(.025,.055,.074))
lapis=matter('Southern sea',(.014,.149,.231))
chalk=matter('White marble',(.534,.58,.567))
jasper=matter('Scattered rust',(.47,.32,.24))
olive=matter('Laurel',(.136,.26,.178))
grass=matter('Copper ferns',(.77,.453,.098))
coal=matter('Coal',(.009,.018,.021))


S.render.resolution_x=3680; S.render.resolution_y=1080
points=[(350,625,0),(560,627,0),(668,609,0),(823,568,1.84),(959,553,1.84),(1130,560,1.84),(1278,557,1.84),(1454,588,1.84),(1603,639,.18),(1717,663,.18),(1828,642,.18),(1965,537,3.79),(2110,520,3.79),(2272,528,3.79),(2411,572,3.79),(2568,655,1.51),(2727,697,1.51),(2820,685,1.51),(3003,558,5.98),(3097,537,5.98),(3200,550,5.98)]
outpath={'width':3680,'height':1080,'points':[p[:2] for p in points],'stops':{'start':0,'concept':5,'fight':12,'gate':20},'light':[1215,546],'exit':[3338,515]}
walk=[(-192,677,0),(110,621,0)]+points+[(3345,537,5.98),(3475,509,5.98)]
widths=[9,12,10,8,6.3,5.53,7,8.37,8.02,5.53,4.69,4.24,4.24,6.84,8.94,9.48,6.12,5.45,4.67,4.51,5.74,6.82,8.41,9.04,8.16]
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
        n=round(abs(delta.z)/.265) if stairs else max(2,round(delta.length/2.72))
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
            count=1 if stairs else max(2,int(widths[i]/1.96))
            for k in range(count):
                r1=-.83+(1.66*k/count);r2=r1+1.66/count
                course(r1+.002,r2-.002,z-.5,z,pick([loam,loam,rock,chalk,loam]))
            for k in (-1,1):
                course(.844*k,k,z-.53,z+.13,loam)
                if i not in [1,2,5,6,7,8,13,14,15]:course(.815*k,.852*k,z-.056,z+.019,brass)
                if R(0,1)<.099:
                    x,y=point(s,.965*k)
                    for dh,w,h,m in [(.25,.58,.52,rock),(.65,.412,.52,brick),(.95,.58,.16,loam)]:box(x,y,z+dh,w,w,h,m)
                if R(0,1)<.47:
                    x,y=point(e,.764*k)
                    chip(x,y,z+.091,R(.054,.24),pick([rock,brick]))
        for v in [p]:
            x,y,z=v
            if i in [0,10,16,19,len(ps)-2]:continue
            r=widths[i]
            pole((x,y,z-1.85),(x,y,z-R(8,17)),r*.79,umber,r*.65,8)
            for t in (-1,1):
                m=v+t*side[i]*r*.76
                pole((m.x,m.y,z-1.74),(m.x,m.y,z-R(6,12)),r*.205,brick,r*.17,6)
    done(title,.024)


paving(walk,widths,"The edge of oblivion")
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


memorial(224,471,-1.89,2.04,.84)
# Irregular snapped plinths; the horizon slips between the feet of the surviving bays.
group('52 | The torn bridge')
for x,y,z,r,t in [(745,678,-1.07,1.51,.23),(1693,731,-.017,1.89,-.14),(2561,747,1,1.87,-.32),(2791,769,1.11,1.38,.146),(134,777,0,1.67,.11),(3163,647,5.7,1.54,.14)]:
    reset(tr(*at(x,y,z))@rot(0,0,t)@scale(r))
    archway(6.28,1.28,-5.91,5.441)
    for s in (-1,1):box(2.74*s,0,-11.18,.91,1.41,10.79,slate)
    done('Rib, broken',.031)
for x,y,z,r,b,t in [(70,569,-.37,16,16,.166),(448,539,-.41,12,10,-.157),(1235,472,1.28,10,8,-.31),(2090,443,3.39,14.7,10,-.22),(3325,482,5.73,13,14,.42)]:
    ledge(x,y,z,r,b,t)
for x,y,z,h,r,t in [(10,549,-.04,12.41,1.54,-.17),(504,530,0,3.38,.885,.22),(917,502,1.69,2.61,.62,-.23),(1471,545,1.63,4.67,.87,.126),(1787,615,.127,3.26,.68,-.356),(2392,522,3.68,6.3,1.14,-.268),(2480,561,2.62,4.14,.93,-.225),(3023,504,5.24,4.21,1.09,-.168)]:
    column(at(x,y,z),h,r,-.13,rock,t)
def lamp(x,y,z,warmth,watts,r):
    o=obj('Bounced light',bpy.data.lights.new('Bounced light','POINT'));o.location=at(x,y,z)
    o.data.energy=watts;o.data.color=warmth;o.data.shadow_soft_size=r
lamp(340,587,3.18,(1,.706,.41),1711,3.19)
lamp(1215,511,3.94,(1,.559,.174),5086,2.26)
lamp(1996,363,7.29,(.344,.759,1),914,2.24)
lamp(3347,409,10.81,(.289,.893,1),5281,2.36)
# The gap. Back faces stand as rock walls, not an artifact or a constructed pedestal.
group('54 | A fallen idea')
sourcepoint=at(1215,545,1.846)
reset(tr(*sourcepoint))
for ang,r,h,w,tilt in [(.25,3.05,2,.86,-.64),(.83,3.03,4.35,.99,-.43),(1.16,3.81,3.29,.91,-.68),(2.15,3.94,2.37,.76,.47),(2.74,3.41,1.11,1.08,.4),(-.67,3.27,.84,.43,-.52),(-1.54,2.83,.44,.41,-.22)]:
    X,Y=xy(ang,r)
    for j in range(4):
        u=R(-.4,.54);v=R(-.38,.46)
        pole((X+u,Y+v,-.3),(X+u-h*tilt,Y+v+.39,h*R(.52,1.19)),w*R(.4,1.11),pick([slate,rock,brick,umber]),w*.39,5)
for j in range(24):
    t=R(0,tau);r=R(1.5,4.11)
    chip(*xy(t,r),.133,R(.14,.46),pick([umber,slate,brick,rock]))
for i in range(7):
    t=R(0,tau)
    x,y=0,0
    for j in range(6):
        t+=R(-.73,.73)
        X,Y=x+cos(t)*R(.24,.74),y+sin(t)*R(.24,.74)
        pole((x,y,.097),(X,Y,.097),.063,coal,.034,4)
        if j<3:pole((x,y,.152),(X,Y,.152),.023,gold,.014,4)
        x,y=X,Y
done('Fissures at the heart of the bridge')
group('55 | The empty plinth')
# The lost one's portrait has vanished. Keep the stonework outside the walker's
# silhouette and let the few remaining fragments float up from the old pedestal.
def empty_plinth():
    seat=tr(*at(1988,434,3.35))@rot(0,0,-.22)
    reset(seat)
    for z,w,d,h,m in [(.13,4.95,3.84,.38,rock),(.46,4.64,3.57,.29,loam),
                      (.69,4.16,3.11,.16,brick),(1.14,3.83,2.94,.81,rock),
                      (1.64,4.11,3.25,.22,ivory),(1.81,4.22,3.34,.11,brass)]:
        box(0,0,z,w,d,h,m)
    box(0,-1.483,1.14,2.67,.07,.54,loam)
    box(0,-1.527,1.14,2.43,.05,.36,brick)
    # Worn capstone with an open split and a missing front corner.
    prism([(-2.29,-1.79),(-.62,-1.79),(.18,-.45),(-.43,.21),(.19,1.76),
           (-2.04,1.76),(-2.29,1.39)],1.865,2.26,chalk)
    prism([(-.51,-1.79),(1.35,-1.79),(2.26,-.65),(2.26,1.76),
           (.29,1.76),(-.32,.23),(.31,-.43)],1.865,2.26,loam)
    # Broken attachment sockets in the two halves of the plinth.
    for x,y,theta in [(-.91,-.31,.31),(.92,.27,-.49)]:
        xy0=tr(x,y,2.267)@rot(0,0,theta)
        box(0,0,0,.54,1.04,.026,brick,xy0)
        box(0,0,.011,.37,.88,.029,slate,xy0)
    done('Vacant reliquary',.033)
    reset(seat)
    for x,y,z,r,m in [(-1.41,.53,2.52,.65,loam),(-1.12,.72,3.36,.44,chalk),
                      (-1.44,.49,4.65,.34,ivory),(-1.02,.26,6.1,.16,rock),
                      (.58,.84,3.1,.27,rock),(.16,.79,4.23,.64,loam),
                      (-.16,.75,5.59,.44,chalk),(.47,.42,7.24,.28,ivory),
                      (.82,.56,8.2,.11,rock),(-.27,.86,8.72,.15,ivory)]:
        chip(x,y,z,r,m)
    for i in range(24):
        h=R(2.3,9.81)
        chip(R(-2.12,1.64)+.16*(h-3),R(-.9,1.46),h,R(.035,.135),pick([ivory,rock,chalk]))
    done('The memory unravels',.017)
    reset(tr(*at(2261,471,3.79))@rot(.03,-.18,.38))
    prism([(-1.71,-.88),(.84,-.88),(1.58,-.42),(1.38,.57),(-1.32,.65)],-.11,.47,rock)
    prism([(-1.51,-.72),(-.58,-.86),(.44,.14),(.36,.55),(-1.22,.56)],.46,.94,loam)
    for i in range(19):
        chip(R(-2,2.14),R(-.91,1.84),R(.08,.37),R(.09,.34),pick([rock,loam,brick]))
    done('Fallen marble',.021)

# Isolate the debris layout from the pre-existing rift and stair generators.
saved_layout=random.getstate()
random.seed(909)
empty_plinth()
random.setstate(saved_layout)
group('56 | The split beyond')
rift=tr(*at(3338,515,5.98))
smoke=glow('Frozen tear',(.157,.711,.997),4.27)
hot=glow('Ice blaze',(.359,.926,1),8.01)
reset(rift)
for k in [-1,1]:
    for j in range(6):
        r=R(1.19,2.36)
        h=R(13.18,17.91)-j*.97
        X=k*(3.47+j*.825)
        Y=1.34+j*.387
        pole((X,Y,-.64),(X+k*.21*h,Y+1,h),r,pick([umber,brick,slate]),.31*r,5)
        pole((X-k*r*.85,Y-.66,.04),(X+k*.21*h-k*r*.28,Y+.38,h),.069,smoke,.021,4)
        for i in range(7):
            chip(X+k*R(.4,4.3),Y,R(1,16),R(.097,.56),pick([rock,slate,brick]))
    for z in range(4):
        box(k*5.81,1,z*.42,2.74,3.45,.39,brick if z!=2 else brass)
for j in range(42):
    def cut(t,k):
        return (k*(.175+2.61*sin(pi*t)**.76)+.28*sin(t*11)+.307*sin(t*24),.34,t*15.21)
    add([cut(t/42,k) for t,k in ((j,-1),(j,1),(j+1,1),(j+1,-1))],[(0,1,2,3)],smoke)
    pole((cut(j/42,1)[0]-.09,.135,j*15.21/42),(cut((j+1)/42,1)[0]-.09,.135,(j+1)*15.21/42),.094,hot)
done('Ends of the frame')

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
box(0,104,-68,241,394,1,dawn)
o=done('Cloud shelf');o.visible_diffuse=False;o.visible_shadow=False
def aqueduct(x,y,z,w,k,skew,mat):
    for j in range(k):
        p=at(x+j*w,y+skew*j,z)
        reset(tr(*p)@rot(0,0,atan2(-skew/sin(a),w))@scale((w/px)/5.62))
        archway(5.74,1.7,-4.81,4.81)
        for t in (-2.6,2.6):box(t,0,-15,.72,1.6,21,rock)
        o=done('Distant passage');o.visible_shadow=False
        for s in o.material_slots:s.material=mat

aqueduct(-210,387,-35,282,5,-25,deep)
aqueduct(1705,25,-34,413,5,61,deep)
aqueduct(3146,363,-34,256,5,-27,far)
aqueduct(-48,846,-37,347,6,22,far)
aqueduct(2200,890,-37,395,6,-39,far)
for mat,sites in [(far,[(171,179,6,.12),(340,273,2.17,.16),(461,126,2.3,.26),(738,154,3.36,.09),(898,63,3.3,-.09),(1273,87,2.6,-.15),(1370,160,1.46,-.11),(1646,52,4.81,.16),(1913,89,2.79,-.23),(2301,156,3.51,.12),(2585,210,6.87,.39),(2972,91,3.21,-.19),(3536,31,3,.17)]),(deep,[(32,305,2,.14),(329,257,2.36,.18),(527,315,1.14,-.27),(1455,130,4.5,-.171),(1532,145,1.92,-.17),(985,406,1.84,.16),(813,569,2.41,.28),(1885,311,3.12,.06),(2294,253,3.48,-.22),(2745,187,4.23,.13),(2813,306,2.12,.16),(3107,393,3.86,-.24),(3571,215,4.19,-.18)])]:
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
    for i in range(233):
        p=at(R(-40,3720),R(0,1140),R(-38,-27))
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
    key=mathn('ABSOLUTE',mathn('SUBTRACT',xlight,-25,-617,1202),0,-491,1270)
    warm=mapn(key,0,65,.96,.025,-312,958)
    cloud=mapn(wave,.45,.96,0,density,-401,-215)
    alpha=mathn('MULTIPLY',cloud,ell,190,599)
    dark=mix(warm,(.009,.114,.193,1),(.074,.281,.392,1),-80,1080)
    hi=mix(warm,(.25,.631,.786,1),(1.47,1.342,.914,1),-80,881)
    c=mix(mapn(d,.42,.77,0,1,-656,-273),dark,hi,242,1074)
    sf=node('ShaderNodeEmission',520,210);bind(sf.inputs[0],c)
    trn=node('ShaderNodeBsdfTransparent',491,512)
    mixs=node('ShaderNodeMixShader',770,373);bind(mixs.inputs[0],alpha);bind(mixs.inputs[1],trn.outputs[0]);bind(mixs.inputs[2],sf.outputs[0]);bind(out.inputs[0],mixs.outputs[0])
    add([(-81,-41,z),(81,-41,z),(81,192,z),(-81,192,z)],[(0,1,2,3)],m)
    ob=done(name);ob.visible_shadow=False;ob.visible_diffuse=False;ob.visible_glossy=False
haze('Stratus',-30,15,.033,.74)
haze('Northern drift',-20,8,.065,.449)
haze('Vapor below',-19,-14,.051,.38)
for i in range(596):
    chip(*at(R(-40,3720),R(0,1140),R(-8,3)),R(.017,.078),pick([gold,frost,ivory]))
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

random.seed(713)
for x,y,z,ww,h in [(158,536,0,138,1.54),(105,688,0,72,1.15),(430,702,0,89,.887),(538,551,0,91,.85),(671,664,0,49,.67),(935,494,1.84,46,.88),(1079,491,1.83,23,1.14),(1275,483,1.84,21,1.32),(1364,631,1.84,54,.67),(1445,541,1.84,76,1.09),(1757,621,.18,31,1.19),(2073,446,3.79,53,1.3),(2239,443,3.79,57,1.45),(2428,608,3.79,42,.84),(2744,660,1.51,44,.68),(3018,505,5.93,34,1.023),(3180,457,5.98,79,1.18),(3345,602,5.98,63,1.12)]:
    for i in range(30):
        p=at(x+R(-ww,ww),y+R(-12,12),z-.016)
        meadow(p,h*R(.68,1.55))
        if i%4==0:chip(*p,R(.15,.41),pick([slate,umber,brick]))
done('The long grasses')
for x,y,z,count in [(502,747,0,12),(1025,671,1.84,5),(1320,680,1.84,7),(1665,744,0,4),(2154,675,3.8,8),(2795,792,1.51,7),(3083,668,5.98,9)]:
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

for x0,x1,y0,y1 in [(-82,575,741,1147),(1077,1511,1156,1004),(1512,1814,1006,1157),(2510,2797,1121,1022),(2798,3105,1024,1168),(3336,3734,1142,777)]:
    for j in range(82):
        t=j/81;x=x0+t*(x1-x0);y=y0+(y1-y0)*t+R(-24,28)+21*sin(10*t)
        p=at(x,y,12)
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
shafts(-18,'Beams through the clouds',.192,(.999,.771,.412))
shafts(30,'Late morning',.048,(.91,.725,.425))

group('77 | Unreachable stairs')
random.seed(9804)
for x,y,d,w,N,s in [(393,487,15,5.49,33,1),(1426,-156,16,3.87,27,-1),(2496,417,18,6.48,28,1)]:
    for j in range(N):
        if j in [9,10,15,18,31,33,34]:continue
        z=-28+j*.132
        r=.03 if j<8 else .21 if j<18 else .28
        t=(x+d*j,y-s*.84*d*j+R(-28,22)*r*2,z)
        reset(tr(*at(*t))@rot(R(-r,r),R(-r,r),s*.77+R(-r,r)))
        box(0,0,0,d/px*1.37,w,.51,loam)
        box(0,0,-.61,d/px*1.28,w*.95,.71,brick)
        for u in (-1,1):
            box(0,u*w*.46,.09,d/px*1.37,.51,.29,ivory)
            if j%7==0 and j>3:
                box(0,u*w*.46,.81,.6,.61,1.61,rock)
                box(0,u*w*.46,1.58,.76,.72,.22,loam)
        if j<8 and x!=1426:
            box(0,0,-7.21,d/px*1.39,w*.91,12.7,slate)
        else:
            for k in range(7):
                chip(R(-2.1,1.7),R(-2.46,2.61),R(-4.72,1.3),R(.056,.37),pick([rock,slate,loam]))
        o=done('Stair caught in the wind',.029);o.visible_shadow=False
for x,y,z,w,h,d in [(726,694,-1.45,1.74,5.37,1.05),(1643,759,-.26,1.58,6.8,1.04),(2700,805,.65,2.34,8.54,1.6),(3074,701,5.47,1.24,4.51,.56)]:
    band(at(x,y,z),0,w,h,d)
# Broad amber light beneath the interactive origin.
def radiance(x,y,z,w,h,col):
    m=startmat('Beacon',col)
    pos=node('ShaderNodeTexCoord',-665,352).outputs['Generated']
    n=node('ShaderNodeVectorMath',-449,286);n.operation='DISTANCE';bind(n.inputs[0],pos)
    n.inputs[1].default_value=(.5,.5,.5)
    v=mapn(n.outputs['Value'],0,.71,1,0,-237,221)
    a=mathn('POWER',v,3,52,342)
    em=node('ShaderNodeEmission',242,71);bind(em.inputs[0],(*col,1));bind(em.inputs[1],2.25)
    trn=node('ShaderNodeBsdfTransparent',211,462)
    mx=node('ShaderNodeMixShader',589,252);bind(mx.inputs[0],a);bind(mx.inputs[1],trn.outputs[0]);bind(mx.inputs[2],em.outputs[0]);bind(out.inputs[0],mx.outputs[0])
    add([at(x+i*w,y+j*h,z-j*h*.03) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],[(0,1,2,3)],m)
    o=done('Glowing embers');o.visible_diffuse=False;o.visible_shadow=False
radiance(1215,533,10,126,148,(1.56,.697,.104))
radiance(1215,529,10,275,54,(1.024,.539,.195))
radiance(3338,345,24,261,461,(.05,.291,.359))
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
S.cycles.samples=2 if draft else 6;S.cycles.max_bounces=2
S.render.resolution_percentage=43 if draft else 100
bpy.context.view_layer.update()
for p in points:
    projected=world_to_camera_view(S,cam,at(*p))
    assert (round(3680*projected.x),round(1080*(1-projected.y)))==p[:2]
route_file=folder/'verge_path.json'
if route_file.exists():
    assert json.loads(route_file.read_text(encoding='utf-8-sig'))==json.loads(json.dumps(outpath))
else:
    route_file.write_text(json.dumps(outpath,indent=2),'utf-8')
S.render.filepath='//Verge.png'
bpy.context.preferences.filepaths.save_version=0
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Verge.blend'),compress=True)
S.render.filepath=str(folder/'Verge.png')
bpy.ops.render.render(write_still=True)
