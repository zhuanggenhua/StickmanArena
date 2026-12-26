"""Courtyard of the southern schools. Rebuild with Blender 4.4 in background.
Use the same projected locations as the story layout, with original terrain and assets.
"""
from pathlib import Path
import sys,json
sys.dont_write_bytecode=True
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf8').split("include('world')")[0]
exec(compile(src.replace("root=Path(__file__).resolve().parent","root=base.parent"),'studio.py','exec'),globals())
from bpy_extras.object_utils import world_to_camera_view
for o in (main,detail,route):bpy.data.objects.remove(o,do_unlink=True)
plan=json.loads((base/'passage_path.json').read_text(encoding='utf8'))
legs={q['key']:q['points'] for q in plan['legs']}
random.seed(8034)
S.name='云庭武会 · 南山'
S.render.image_settings.color_mode='RGB'
S.render.resolution_x=plan['width'];S.render.resolution_y=plan['height']
S.view_settings.exposure=-.12
px=22
pitch=radians(27)
def P(x,y,z=0):return V(((x-3360)/px,((540-y)/px-z*cos(pitch))/sin(pitch),z))
cam=camera('The south approach · 6720',(0,-240,240*tan(pitch)),(0,0,0),40)
cam.data.type='ORTHO';cam.data.ortho_scale=6720/px;S.camera=cam
bpy.context.view_layer.update()
for leg in legs.values():
    for x,y in leg:
        u,v,_=world_to_camera_view(S,cam,P(x,y))
        assert abs((1-v)*1080-y)<.03 and abs(u*6720-x)<.03
skey=next(o for o in S.objects if o.type=='LIGHT')
skey.data.energy=7.3;skey.data.color=(1,.828,.602);skey.data.angle=.10
skey.rotation_euler=(-V((-5,-2,8.2))).to_track_quat('-Z','Y').to_euler()
sun((5,7,4),1.06,.28,(.70,.915,1))
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.314,.446,.648,1)
def mat(name,col,grain=.21,metal=0):
    return stone(name,col,.51 if metal else .74,metal,False,grain)
cream=mat('Rice paper',(.894,.702,.426))
wall=mat('Powdered lime',(.786,.738,.560))
pave=[mat('Tea limestone %02d'%i,shade((.635,.473,.281),.83+i*.047),.54) for i in range(6)]
flank=[mat('Green-grey blocks %02d'%i,shade((.18,.24,.213),.52+i*.124),.7) for i in range(5)]
marble=mat('Polished chalk',(.623,.597,.464),.43)
eaves=mat('Blue-green ridge',(.018,.104,.116))
teal=mat('Celadon glaze',(.022,.26,.217))
jade=mat('Sea green',(.043,.441,.36))
tiles=[mat('Teal barrel tiles %02d'%i,shade((.021,.151,.16),.79+i*.11),.14) for i in range(4)]
ebony=mat('Black pine',(.029,.022,.031))
bark=mat('Cedar',(.193,.075,.033))
wood=mat('Warm teak',(.358,.141,.045))
rods=mat('Lacquer',(.610,.030,.014))
cinnabar=mat('Rio red',(.899,.031,.005))
rust=mat('Red cloth',(.47,.009,.001))
honey=mat('Gilt carvings',(.99,.495,.071),.16,.38)
light=glow('Lantern',(.988,.24,.032),1.57)
green=[mat('Wind in palms %d'%i,c,0) for i,c in enumerate([(.006,.054,.035),(.018,.155,.046),(.09,.345,.038),(.284,.475,.054),(.056,.228,.125),(.428,.718,.13)])]
petal=mat('Pink lotus',(.989,.218,.23),0)
spray=glow('Water highlights',(.50,.931,.69),1.23)
def unlit(ob):
    ob.visible_shadow=False;ob.visible_diffuse=False;ob.visible_glossy=False
def emit(col):
    em=node('ShaderNodeEmission',860,80);bind(em.inputs[0],col);bind(out.inputs[0],em.outputs[0])
def uv():
    v=node('ShaderNodeTexCoord',-2100,370).outputs['Window']
    xyz=node('ShaderNodeSeparateXYZ',-1910,620);bind(xyz.inputs[0],v)
    return v,xyz.outputs[0],xyz.outputs[1]
def times(v,s,x,y):
    n=node('ShaderNodeVectorMath',x,y);n.operation='MULTIPLY';bind(n.inputs[0],v);bind(n.inputs[1],s);return n.outputs[0]
def plane(x1,y1,x2,y2,z,m):
    add([P(x1,y2,z),P(x2,y2,z),P(x2,y1,z),P(x1,y1,z)],[(0,1,2,3)],m)
def ramp(q,arr):
    c=arr[0][1]
    for j in range(1,len(arr)):
        k=mapn(q,arr[j-1][0],arr[j][0],0,1,-690+180*j,-135*j)
        c=mix(k,c,arr[j][1],-650+180*j,160)
    return c
group('01 · Plumes of cloud and stone')
sky=startmat('A fine morning',(.50,.89,1))
coord,xx,yy=uv()
haze=mapn(yy,.695,1,0,1,-1350,625)
skycol=mix(haze,(2.19,2.1,1.5,1),(.030,.541,1.0,1),-850,569)
cloud=noise(times(coord,(15,4.8,0),-1700,88),.88,6,.56,-1390,40)
emit(mix(mapn(cloud,.50,.635,0,.95,-1110,23),skycol,(3.4,3.25,2.46,1),-380,305))
plane(-150,-150,6920,1140,-96,sky);unlit(done('Sky scroll'))
for layer,(z,shift,span,amp,color) in enumerate([
    (-75,261,240,168,(.437,.852,.911)),
    (-63,320,304,175,(.197,.554,.618)),
    (-49,382,274,119,(.077,.338,.353))]):
    shades=[glow('Bamboo haze',shade(color,j)) for j in [.87,1.00,1.095]]
    path=[]
    for x in range(-150,6931,37):
        f=.4+.6*sin(x/span+2*layer)**2
        h=shift-amp*f*(.5+.5*sin(x/span*1.81+.54+layer)**2)+R(-18,18)
        path.append((x,h))
    for (x,y),(a,b) in zip(path,path[1:]):
        add([P(x,y,z),P(x,599,z),P(a,599,z),P(a,b,z)],[(0,1,2,3)],shades[1])
        for j in range(4):
            u=R(0,1);w=x+(a-x)*u;h=y+(b-y)*u
            orb(P(w,h,z+.7),R(.33,.64),pick(shades),R(.7,1.9),6)
    unlit(done('Receding karst %d'%layer))
water=startmat('Jade ponds',(.032,.38,.34))
v,xx,yy=uv()
b=noise(times(v,(26,165,0),-1860,90),1.72,6,.55,-1390,142)
c=noise(times(v,(10,13,0),-1860,-275),1.67,5,.56,-1370,-216)
a=mathn('ADD',mathn('MULTIPLY',b,.64,-1130,50),mathn('MULTIPLY',c,.36,-1100,-104),-940,252)
tone=ramp(a,[(.239,(.002,.033,.047,1)),(.437,(.012,.18,.174,1)),(.63,(.054,.499,.376,1)),(.726,(.592,1.364,.87,1))])
sh=node('ShaderNodeBsdfPrincipled',550,165);bind(sh.inputs[0],tone);sh.inputs['Roughness'].default_value=.145
bump=node('ShaderNodeBump',270,-160);bump.inputs['Strength'].default_value=.14;bump.inputs['Distance'].default_value=.14;bind(bump.inputs['Height'],b);bind(sh.inputs['Normal'],bump.outputs[0])
bind(out.inputs[0],sh.outputs[0])
plane(-800,289,7400,1700,-6.25,water);done('Blue ponds')
def point(x,y,z=0):return tr(*P(x,y,z))
def ring(x,y,z,r,t,m,n=40):
    for i in range(n):
        a=i*tau/n;u=a+tau/n
        add([(x+rr*cos(q),y+rr*sin(q),z) for rr,q in [(r,a),(r,u),(r-t,u),(r-t,a)]],[(0,1,2,3)],m)
def post(x,y,z,h,r,m):
    pole((x,y,z),(x,y,z+h),r,m,n=12)
def leafball(x,y,z,r,m):
    orb((x,y,z),r,m,R(.54,1.05),8)
def shrubs(x,y,z,r,colors=(0,1,2,4),n=27):
    reset(point(x,y,z))
    for i in range(n):
        a=R(0,tau);l=sqrt(R(0,1))*r
        leafball(l*cos(a),l*.75*sin(a),R(0,.26)*r+.23*(r-l),r*R(.19,.48),green[pick(colors)])
    done('Wind shaped shrubs')
def palm(x,y,z,h,drift=0):
    reset(point(x,y,z))
    def pv(u):return V((drift*(u+.32*sin(u*pi)),.13*sin(pi*u),u*h))
    for i in range(18):
        a=i/18;b=(i+1)/18;r=h*(.031-.015*a)
        pole(pv(a),pv(b),r,bark if i%3 else wood,r*.91,8)
        pole(pv(a),pv(a+.009),r*1.07,wood,r*.97,8)
    top=pv(1)
    for i in range(15):
        a=i*2.399;d=V((cos(a),sin(a),0));s=V((-sin(a),cos(a),0));t=V((0,0,1))
        l=h*R(.354,.62);drop=.6-(i/14)*.84
        v=[]
        for j in range(15):
            u=j/14
            ctr=top+d*(l*u)+t*(l*(sin(pi*u)*.26-u*u*drop))
            w=l*.124*sin(pi*u)**.65
            v.append((ctr,w))
        for j,((p,w),(q,m)) in enumerate(zip(v,v[1:])):
            pole(p,q,.038,green[2],.025,5)
            for side in (-1,1):
                a=p+s*w*side+d*w*.99-t*w*.56;b=q+s*m*side+d*m*.91-t*m*.63
                add([p,q,b,a],[(0,1,2,3)],green[(1 if i<7 else 2)+(1 if side==1 else 0)])
    for j in range(5):orb(top+V((R(-.5,.5),R(-.5,.5),R(-.85,-.22))),h*.031,green[1],1.25,8)
    done('Coconut palm')
for i in range(65):
    x=R(-160,6860)
    if abs(x-1840)<180 or abs(x-4600)<140:continue
    shrubs(x,R(335,413),-5.52,R(1.76,4.67),(1,2,3,4),20)


group("02 · Training grounds and the causeway")
def lerp(path,x):
    if x<=path[0][0]:return path[0][1]
    for (a,b),(p,q) in zip(path,path[1:]):
        if a<=x<=p:return b+(q-b)*(x-a)/(p-a)
    return path[-1][1]
def height(x,up=True):
    if x>=5650:return round(lerp([(5650,0),(5900,0),(6130,5),(6910,5)],x)*2)*.5
    h=lerp([(-250,0),(1300,0),(1570,4),(2050,4),(2390,0),(3930,0),(4390,4),(4730,4),(5190,0),(5650,0)],x)
    return round(h*(2 if up else -.76))*.5
starts=[[-320,615]]+legs['outpost']+legs['veteran'][1:5]
mid=legs['pass']+legs['shop'][1:]+legs['arrows'][1:4]
end=legs['last']+legs['summit'][1:]+[[7100,484]]
def fork(x):
    if x<1300:return [(lerp(starts,x),lerp([(-50,164),(800,154),(1300,124)],x),0)]
    if 2450<=x<3910:return [(lerp(mid,x),lerp([(2450,104),(3100,148),(3630,148),(3910,119)],x),0)]
    if x>=5240:return [(lerp(end,x),lerp([(5240,129),(5880,118),(6170,208),(6490,211)],x),height(x))]
    a,b=('veteran','supplies') if x<2450 else ('arrows','cave')
    upper=lerp(legs[a],x);lower=lerp(legs[b],x)
    if lower-upper<194:return [((upper+lower)/2,112+(lower-upper)/2,0)]
    return [(upper,91,height(x)),(lower,90,height(x,False))]
for x0 in range(-200,6920,40):
    x=x0+20
    for j,(y,w,z) in enumerate(fork(x)):
        reset(point(x,y,z))
        d=w/(px*sin(pitch));a=40/px
        bridge=j==1 and x<2500
        if bridge:
            for s in [-.84,0,.84]:box(0,s*d,-.515,a+.02,.49,.567,ebony)
            for s in [-1,1]:
                box(s*.25*a,0,-.109,.478*a,2*d,.22,pick([wood,wood,bark]))
                for k in [-1,1]:post(s*.25*a,k*d*.87,.005,.012,.077,honey)
        else:
            box(0,0,-(7.24+z)/2,a+.012,d*2,7.04+z,flank[0])
            for k in range(5):
                box(0,(k-2)*d*.4,-.161,a-.024,d*.4-.027,.32,pick(pave) if x<6100 else marble)
            for s in [-1,1]:
                box(0,d*s*.964,.043,a-.013,d*.087,.12,cream)
                box(0,d*s*.896,.014,a,.08,.04,teal)
                box(0,(d+.035)*s,-.372,a+.01,.38,.18,honey if x>6050 else wall)
            if x0%80==0:
                for i in range(6):
                    box(a*.5,-d-.025,-1.06-i*1.188,2*a-.025,.30,1.15,pick(flank))
            if x0%240==0:box(0,-d-.28,-4,.53,.59,7.73,flank[2])
        done('Bridge slats' if bridge else 'Travertine flags',.023)
def stoneRail(start,end,up=True,side=1):
    prev=None
    for i in range(start,end+1,84):
        y,w,z=fork(i)[0 if up else -1]
        v=P(i,y-side*(w-8),z)
        post(*v,1.61,.153,rods)
        for h,d,c in [(0,.42,ebony),(.29,.21,honey),(1.43,.27,honey)]:
            pole(v+V((0,0,h)),v+V((0,0,h+.171)),d,c,n=8)
        orb(v+V((0,0,1.75)),.21,honey,1.5,8)
        if prev is not None:
            for h,r,m in [(.5,.084,rods),(1.2,.124,rods),(1.28,.054,honey)]:
                off=V((0,0,h));pole(prev+off,v+off,r,m,n=7)
        prev=v
    done('Scarlet balustrade')
for a,b in [(70,697),(978,1290),(1550,2145),(2990,3326),(3660,3960),(4330,4910),(5350,5930)]:
    stoneRail(a,b)
for a,b in [(1560,2100),(4350,4820)]:
    stoneRail(a,b,False);stoneRail(a,b,True,-1)
for x,y,z in [(330,625,0),(6350,484,5)]:
    reset(point(x,y,z))
    for r,w,m in [(11,.16,rods),(10.6,.038,honey),(9.6,.27,rods),(9.22,.1,rods),(3.2,.12,rods)]:
        ring(0,0,.035,r*(1 if x>1000 else .84),w,m,72)
    for i in range(8):
        tf=rot(0,0,tau*i/8)
        add([(-.65,4.25,.04),(0,3.8,.04),(.65,4.25,.04),(0,8.67,.04)],[(0,1,2,3)],rods,tf)
        for j in range(3):
            box(0,11.65+j*.42,.042,2.97-.43*j,.17,.025,rods,tf)
    done('Sun compass')
for a,b in [(950,1130),(5200,5400)]:
    for i in range(40):
        x=R(a,b);y=R(898,924)
        reset(point(x,y,-6.208))
        r=R(.18,.91);post(0,0,0,.04,r,pick(green[1:4]))
        if i%6==0:
            for k in range(5):
                ang=k*tau/5
                orb((r*.341*cos(ang),r*.341*sin(ang),.29),r*.29,petal,1.54,8)
            post(0,0,.25,.14,.103,honey)
        done('Lotus pads')
group('03 · Celadon roofs')
def lantern(x,y,z,r):
    post(x,y,z+r*.65,1.5,.025,honey)
    orb((x,y,z),r,cinnabar,1.11,14)
    for i in (-1,1):
        post(x,y,z+i*r,.13,r*.48,honey)
        post(x,y,z+i*r*.72,.074,r*.78,rust)
    post(x,y,z-r*2.1,r,.066,rods)
    post(x,y,z-r*2.25,.139,.095,honey)
def roof(a,b,h,peak,m):
    def loc(u,v):
        return V(((a-b*.59*(1-abs(v)))*u,v*b,h+peak*(1-abs(v))**1.65+peak*.49*abs(u)**4*abs(v)**1.8))
    n=max(12,int(a*2.04))
    for k in (-1,1):
        for i in range(n):
            p=i*2/n-1;q=p+2/n
            for j in range(8):
                u=k*j/8;v=k*(j+1)/8
                v1,v2,v3,v4=loc(p,u),loc(q,u),loc(q,v),loc(p,v)
                add([v1,v2,v3,v4],[(0,1,2,3)],tiles[i%len(tiles)])
                pole(v1,v4,.117,m,n=6)
                if j==7:
                    pole(v3,v4,.164,m,n=8)
                    off=V((0,0,.265))
                    pole(v3-off,v4-off,.12,honey,n=6)
                    pole(v3-off*2,v4-off*2,.21,rods,n=7)
                    orb(v4,.142,honey,1,7)
        for j in range(16):
            p=j/8-1;q=p+1/8
            add([loc(k,p),loc(k,q),V((k*(a-.7*b),q*b,h-1.4)),V((k*(a-.7*b),p*b,h-1.4))],[(0,1,2,3)],eaves)
            pole(loc(k,p),loc(k,q),.221,jade,n=8)
    pole(loc(-1,0),loc(1,0),.24,m)
    for dir in (-1,1):
        v=loc(dir,0)
        pole(v,v+V((dir*.7,0,.52)),.243,m,.115)
        orb(v+V((dir*.69,0,.54)),.26,honey,1.42,9)
def pavilion(x,y,z,a,b,h,peak,span=3,solid=False,lamps=True):
    reset(point(x,y,z))
    w=a-1.91
    for k in (-1,1):
        for i in range(span):
            xx=w*(i*2/(span-1)-1)
            yy=(b-1.25)*k
            post(xx,yy,0,h,.35,rods)
            for hh,r,hgt,m in [(0,.61,.53,marble),(.52,.45,.23,ebony),(.733,.39,.16,honey),(h-1.9,.415,.213,honey),(h-1.67,.49,.4,rods),(h-1.2,.64,.54,rods)]:
                post(xx,yy,hh,hgt,r,m)
            if lamps and k==-1:lantern(xx,yy-.70,h-2.71,.644)
            for sign in [-1,1]:
                pole((xx,yy,h-2.3),(xx+sign*1.54,yy,h-.87),.168,rods,n=6)
        box(0,k*(b-1.25),h-.72,2*a-1.5,.8,.73,rods)
        box(0,k*(b-1.25),h-1.13,2*a-1.5,.9,.113,honey)
    if solid:
        box(0,0,h*.45,2*w,2*b-2.7,h*.9,cream)
        for i in range(span-1):
            xx=w*(2*(i+.5)/(span-1)-1)
            box(xx,-b+1.208,h*.47,1.5*w/(span-1),.204,h*.647,ebony)
            for k in range(-3,4):
                box(xx+k*w*.197/(span-1),-b+1.068,h*.47,.087,.125,h*.647,honey)
    roof(a,b,h,peak,teal)
    done('Temple colonnade')
for x,y,s in [(320,373,1.09),(825,362,.79),(1220,366,.65),(3850,360,.76),(5344,335,.64),(5960,367,.77)]:
    pavilion(x,y,-6.21,12.9*s,5.77*s,8.73*s,3.72*s,4,True,False)
pavilion(2808,481,0,12.9,4.1,12.93,4.38,2,False,True)
pavilion(4588,342,4,13.37,4.78,9.9,3.32,2,False,True)


group("04 · Practice, ceremony and finals")
def flag(x,y,z,h,c=rods,side=1):
    reset(point(x,y,z))
    post(0,0,0,h,.08,ebony)
    box(0,0,.3,.98,.98,.6,marble)
    orb((0,0,h),.24,honey,1.52,9)
    pole((-1.25,0,h-.32),(1.25,0,h-.32),.08,honey)
    def uvf(u,v):
        return (1.09*u+side*(2.3*v*v+.38*sin(v*6)),.09+.34*sin(v*9+u*.7),h-.36-v*h*.65+.17*sin(v*10+u)+.8*v**7*(1-u*u))
    for i in range(8):
        u=i/4-1;w=u+.25
        for j in range(21):
            v=j/21;t=v+1/21
            add([uvf(u,v),uvf(w,v),uvf(w,t),uvf(u,t)],[(0,1,2,3)],honey if j in (1,18) or i in (0,7) else c)
    done('Wind banner')
for p in [(1510,337,3,9,teal),(2110,342,3,8,teal),(5940,482,1,11,rods),(6020,451,2.5,12,rods),(6620,325,5,10,cinnabar,-1),(6700,320,5,12,cinnabar,-1)]:
    flag(*p)
def dummy(x,y,z,r):
    reset(point(x,y,z)@rot(0,0,r))
    post(0,0,0,5.45,.547,bark)
    post(0,0,.06,.35,.9,ebony)
    for k in [2.41,2.61,2.81,3.01,4.81,5.01,5.21]:post(0,0,k,.138,.58,cream)
    for u,v,h in [(1.34,-1.5,4.24),(-1.38,-1.27,3.96),(-.74,-1.82,2.14)]:
        pole((0,.4,h),(u,v,h-.265),.207,wood,.182,9)
        pole((u*.89,v*.89,h-.23),(u,v,h-.27),.216,rods,.19,9)
    done('Wing dummy')
for i,x in enumerate([466,558,669,1037,1124]):dummy(x,500 if x<900 else 472,0,.66*sin(i*3.86))
for x,y,z,h,d in [(33,537,0,16,-1.6),(104,536,0,13,1.6),(741,467,0,12,-.8),(1244,486,0,15,2.3),(1487,378,2,12,-1.65),(2388,464,0,15,-1.4),(3070,446,0,14,1.47),(3127,459,0,10,-1.81),(3825,475,0,16,-1.9),(4120,434,1,13,-1.1),(5080,455,1,17,1.91),(5184,472,0,11,-1.6),(5784,492,0,15,.7),(6150,325,5,11,.42)]:
    shrubs(x,y,z,2.16)
    palm(x,y,z,h,d)

group('05 · Lotus pools')
for x0,y0 in [(1815,582),(4600,593)]:
    # Raised pools on the stepped part of the causeway.
    z=-1.07
    for off in range(-310,310,20):
        a=sqrt(max(0,1-(off/315)**2));x=x0+off
        lane=fork(x)
        if len(lane)<2:continue
        y=lane[0][0]+lane[0][1]+4
        y2=lane[1][0]-lane[1][1]+2
        h=max(y+28,y2-5)
        plane(x,y,x+20,h,z,water)
        p=P(x+10,h,z)
        box(*p,.952,.30,.925,eaves)
        p=P(x+10,h-3,z+.13)
        box(*p,.952,.23,.31,honey)
    done('Raised lotus pool')
    for i in range(35):
        x=x0+R(-238,238);y=y0+R(-49,32)
        reset(point(x,y,z+.061))
        r=R(.192,.74);post(0,0,0,.051,r,pick(green[1:4]))
        if i%5==0:
            for k in range(5):
                ang=k*tau/5
                orb((r*.33*cos(ang),r*.33*sin(ang),.247),.189,petal,1.44,8)
            post(0,0,.19,.149,.082,honey)
        done('Pond blossom')
for i in range(65):
    x=R(-100,6820);y=R(950,1180)
    if not (1460<x<2200 or 4120<x<5000):shrubs(x,y,-5.41,R(1.12,4.26),(0,1,4),14)
for x,y,h,d in [(37,1101,17,-2.9),(1155,1178,11,-1.3),(2458,1120,16,2.1),(3708,1140,13,3.7),(5404,1123,14,1.6),(6762,1008,17,2.1)]:
    palm(x,y,-5.88,h,d)
for x,y in [(764,1143),(2928,1156),(5985,1116)]:
    reset(point(x,y,-6.1))
    roof(16.5,6.9,7,4.76,eaves)
    done('Foreground tiled roof')
def drum(x,y,z):
    reset(point(x,y,z))
    for i in (-1,1):
        box(i*1.545,0,1.55,.356,.524,3.1,rods)
        box(i*1.545,0,.235,.68,2.58,.47,bark)
        pole((i*1.545,-1.08,.518),(i*1.545,.012,2.124),.112,honey,n=7)
    box(0,0,1.39,4.33,.443,.53,rods)
    for yy,r in [(-1.08,1.869),(0,2.025),(.96,1.869)]:
        pole((0,yy-.16,3.32),(0,yy+.158,3.32),r,ebony,n=24)
    pole((0,-.945,3.32),(0,.955,3.32),1.951,rods,n=24)
    pole((0,-1.276,3.32),(0,-1.24,3.32),1.593,cream,n=24)
    pole((0,-1.311,3.32),(0,-1.275,3.32),.741,rods,n=24)
    for i in range(20):
        a=tau*i/20
        orb((1.74*cos(a),-1.242,3.32+1.74*sin(a)),.080,honey,1,7)
    done('Drum of the final bout')
drum(2468,497,0);drum(5720,529,0)
# Back stairs and painted seating bank
for i in range(5):
    reset(point(6400,247-i*35,4.7+i*.82))
    box(0,0,-1.46,30+i*2,3.86,2.94,eaves if i%2 else teal)
    box(0,-1.98,.013,30+i*2,.359,.183,honey)
    for j in range(-10,11):
        box(j*1.4,0,.144,1.24,1.251,.30,pick([rods,rust,wood]))
    done('Empty stands')
for x in (6150,6580):
    reset(point(x,302,5))
    for a in (-1,1):
        box(a*1.182,0,3.3,.212,.283,6.6,ebony)
        lantern(a*1.873,0,4.79,.593)
    box(0,0,6.66,4.55,.42,.267,honey)
    done('Lantern pair')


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
S.cycles.samples=3 if draft else 11
S.render.resolution_percentage=35 if draft else 100
S.render.filepath='//Courtyard.png'
bpy.context.preferences.filepaths.save_version=0
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(base/'Courtyard.blend'),compress=True)
S.render.filepath=str(base/'Courtyard.png')
bpy.ops.render.render(write_still=True)
