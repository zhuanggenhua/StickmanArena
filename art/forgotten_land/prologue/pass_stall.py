"""Pass · a field supply post. Offline build: blender -b --factory-startup -P pass_stall.py"""
from pathlib import Path
import json
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf8').split("include('world')")[0]
exec(compile(src.replace("root=Path(__file__).resolve().parent","root=base.parent"),'studio.py','exec'),globals())
from bpy_extras.object_utils import world_to_camera_view
for ob in (main,detail,route):bpy.data.objects.remove(ob,do_unlink=True)
random.seed(303)
S.name='温泉关 · 崖下的补给摊'
S.render.image_settings.color_mode='RGBA'
S.render.film_transparent=True
S.cycles.transparent_max_bounces=12
S.view_settings.exposure=.17
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.210,.228,.265,1)
sunlight=next(o for o in S.objects if o.type=='LIGHT')
sunlight.data.energy=7.21;sunlight.data.angle=.126
sunlight.data.color=(1,.745,.407)
sunlight.rotation_euler=(-V((4,6,5.75))).to_track_quat('-Z','Y').to_euler()
sun((-6,-5,6),3.36,.20,(1,.793,.585))
sun((7,-8,2),1.57,.29,(.82,.854,1))
def mat(name,c,m=.0,r=.59,g=.36):return stone(name,c,r,m,False,g)
brass=mat('Old brass',(.824,.397,.076),.74,.27,.19)
bronze=mat('Weathered bronze',(.407,.168,.037),.65,.34,.19)
bright=mat('Forged edge',(1,.764,.317),.55,.25,.04)
oak=mat('Old pine',(.40,.221,.110))
woods=[mat('Windworn cypress %d'%i,shade((.201,.066,.021),.66+.178*i),g=.71) for i in range(6)]
walnut=mat('Black cedar',(.061,.022,.01))
mid=mat('Cedar',(.231,.078,.029))
cork=mat('Cork',(.471,.202,.085))
bone=mat('Rolled linen',(.794,.619,.401),g=.71)
bone2=mat('Scrim',(.673,.492,.303),g=.65)
cord=mat('Tarred rope',(.42,.219,.079))
deep=mat('Black varnish',(.014,.012,.012))
black=mat('Charred tufa',(.089,.067,.049))
red=mat('Shield lacquer',(.617,.012,.006),.2,.28,.16)
linen=mat('Madder',(.287,.003,.005),r=.88,g=.63)
scarlet=mat('Dyed edge',(.412,.006,.008),r=.81,g=.56)
wine=mat('Fold',(.222,.004,.008),g=.69)
hem=mat('Embroidered thread',(.868,.465,.135),.22,.47,.51)
panels=mat('Saddle leather',(.124,.028,.011),g=.72)
plum=mat('Undyed linen shadow',(.113,.007,.009),g=.69)
terra=mat('Burnished red clay',(.787,.212,.045),.04,.24,.21)
terra2=mat('Fired clay',(.53,.126,.032),.02,.32,.43)
olive=mat('Olive leaf',(.117,.125,.05))
oil=glow('Lamp',(1,.366,.029),7)
glint=glow('Reflected sun',(1,.91,.573),3.3)
milk=mat('Bone white',(.99,.91,.761),.36,.32,.12)
def post(x,y,z,h,r,m,t=None,n=12):pole((x,y,z),(x,y,z+h),r,m,t,n)
def cov(x,y,z,r,d,m,n=16):pole((x,y,z),(x,y-d,z),r,m,n=n)
def line(p,q,w,m):pole(p,q,w,m,n=7)
def loop(v,w,m,closed=True):
    for a,b in zip(v,v[1:]+([v[0]] if closed else [])):line(a,b,w,m)
def cutxz(v,y,m,d=.018):
    n=len(v)
    add([(x,i,z) for i in (y,y+d) for x,z in v],[tuple(range(n)),tuple(range(n*2-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)],m)
def sack(x,y,r,z=0):
    for a,h,w,t,ma in [(0,.22,.744,.98,bone),(.22,.67,.98,1,bone),(.89,.82,1,.71,bone),(1.71,.15,.71,.45,bone),(1.86,.19,.46,.38,walnut),(2.05,.29,.38,.59,bone)]:
        post(x,y,z+a*r,h*r,r*w,ma,r*t,n=9)
    post(x,y,z+2.322*r,.014,.497*r,walnut)
    for i in (-1,1):line((x,y-.39*r,z+1.9*r),(x+.26*i*r,y-.99*r,z+1.28*r),.025,walnut)
def strand(points,w,m):loop(points,w,m,False)
def oval(x,y,z,rx,rz,w,m,n=24):
    loop([(x+rx*cos(tau*i/n),y,z+rz*sin(tau*i/n)) for i in range(n)],w,m)
def lash(x,y,z,r=.111,wraps=5):
    for i in range(wraps):
        pole((x,y,z+.043*i),(x,y,z+.034+.043*i),r*(1+.04*sin(i*2)),cord,n=13)
    line((x-.8*r,y-.79*r,z-.014),(x+.72*r,y-.84*r,z+.043*wraps),.022,oak)
def pin(x,y,z,r=.053):
    cov(x,y,z,r,.038,bright)
    cov(x,y-.039,z,r*.66,.019,bronze)
def shaft(x,y,h,tilt,m,broken=False):
    reset(tr(x,y,.03)@rot(0,tilt,0))
    post(0,0,0,h,.092,m,.066)
    post(0,0,.096,.316,.109,bronze)
    if broken:
        cutxz([(-.065,h-.05),(-.061,h+.243),(0,h+.165),(.045,h+.309),(.055,h-.025)],-.047,oak,.086)
        return done('Splintered dory',.006)
    post(0,0,h-.065,.247,.098,bronze,.059)
    for i in range(3):post(0,0,h-.122+i*.042,.025,.104,brass)
    for s in (-1,1):
        add([(0,-.053,h+.109),(.15*s,0,h+.233),(.146*s,0,h+.412),(0,0,h+.97),(0,-.089,h+.342)],
            [(0,1,4),(4,1,2),(2,3,4)],brass if s==1 else bright)
    done('Repurposed spear',.004)
def aspis(x,y,z,r,field,detail=True):
    reset(tr(x,y,z)@scale(r))
    cov(0,.133,0,1,.131,bronze,n=56)
    cov(0,.024,0,.983,.071,brass,n=56)
    oval(0,-.042,0,.981,.981,.029,bright,52)
    oval(0,-.059,0,.811,.811,.031,bronze,52)
    oval(0,-.078,0,.766,.766,.022,bright,52)
    for j in range(18):
        a=j*tau/18
        pin(.896*sin(a),-.052,.896*cos(a),.033)
    # Shallow convex face with metal inlay rising off the curve.
    n=48
    def surf(x,z):return -.221+.23*(x*x+z*z)
    vs1=[]
    for i in range(9):
        for j in range(n):
            X=.795*i/8*sin(j*tau/n);Z=.795*i/8*cos(j*tau/n)
            vs1.append((X,surf(X,Z),Z))
    add(vs1,[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(8) for j in range(n)],field)
    for side in (-1,1):
        pts=[]
        for i in range(14):
            u=i/13
            for px,pz in [(u*.591,.623-u*1.062),(.414*u,.306-u*.745)]:
                pts.append((px*side,surf(px,pz)-.032,pz))
        add(pts,[(2*i,2*i+2,2*i+3,2*i+1) for i in range(13)],bright if detail else bronze)
    if detail:
        strand([(.958*cos(i*.074+.31),-.073,.958*sin(i*.074+.31)) for i in range(10,21)],.014,glint)
    done('Convex hoplite shield')

group('10 · Lance frame and windbreak')
for x in [-3.27,3.27]:
    for y in [.03,1.31]:
        line((x,y,.024),(x*.966,y,5.313),.119,woods[1])
        post(x,y,0,.31,.186,bronze)
        for h in [1.37,4.64,5.064]:lash(x*.971,y,h,.142)
        line((x,.08,4.071),(x*.704,.08,5.184),.09,walnut)
box(0,1.29,5.236,6.82,.22,.231,mid)
box(0,.024,5.234,6.82,.241,.231,walnut)
# A patched sail acts as a reflector behind the shopkeeper.
for i in range(32):
    x=-2.771+i*.174
    def pleat(a,b):
        return a,1.255+.082*sin(5*a+b*.141),b
    add([pleat(x,.58),pleat(x+.176,.58),pleat(x+.176,5.39),pleat(x,5.39)],[(0,1,2,3)],bone2)
for side in [-1,1]:
    for j in range(3):
        box((2.55+j*.259)*side,.967,2.811,.24,.2,4.79,woods[j])
    box(2.853*side,.786,3.253,1.044,.224,.21,mid)
    for j in range(3):pin((2.55+j*.259)*side,.657,3.242)
    line((side*2.437,.861,3.181),(side*3.125,.861,2.14),.07,walnut)
done('Reclaimed split timber',.017)
shaft(-3.985,.345,5.828,.004,mid)
shaft(3.768,.472,5.081,-.077,woods[2],True)
shaft(3.419,.856,4.972,.111,walnut)
# Upper edge of a weathered cloak on a rising ridge.
group('20 · Frayed cloak awning')
def awning(x,v):
    t=x/3.786
    depth=.85-2.13*v+.042*sin(8*x+v*1.8)
    high=6.412-.131*t-.389*abs(t+.388)+.126*sin(3.8*t+.5)
    low=5.163+.319*t*t+.061*sin(t*6.78)
    z=high*(1-v)+low*v-.147*sin(v*pi)+.054*cos(4.89*x-v*2.02)+.031*sin(11*x+1.9*v)
    return (x,depth,z)
Ncl=92
def seam(i):return (2*i/Ncl-1)*3.756
for j in range(Ncl):
    a,b=seam(j),seam(j+1)
    m=linen if j%24!=0 else scarlet
    for i in range(8):
        add([awning(a,i/8),awning(a,(i+1)/8),awning(b,(i+1)/8),awning(b,i/8)],[(0,1,2,3)],hem if i==6 and j%24==0 else m)
    # Back slope.
    va=awning(a,0);vb=awning(b,0)
    add([va,vb,(b,1.81,4.97),(a,1.81,4.97)],[(0,1,2,3)],wine)
    # Shorter torn edge above the head, thrown lower at the sides.
    def rag(i):
        x=seam(i);q=abs(x)/3.756
        X,Y,Z=awning(x,1)
        depth=.167+q**3*.61+.112*sin(4*x)**2+.021*sin(22*x)
        damage={2:.44,5:.22,7:.34,9:.25,19:.18,26:.136,61:.091,66:.201,78:.29,81:.42,85:.37,90:.36}
        return (X,Y-.061,Z-depth+damage.get(i,0))
    aa=rag(j);bb=rag(j+1)
    add([awning(a,1),aa,bb,awning(b,1)],[(0,1,2,3)],linen)
    def hempt(p):return p[0],p[1]-.019,p[2]+.049
    line(hempt(aa),hempt(bb),.016,hem)
    if j%4==0 and j>=8 and j<84:
        p=awning(a,.985)
        pin(p[0],p[1]-.036,p[2]+.02,.028)
for v in [.038,.91,.948]:
    strand([(a,b-.027,c+.021) for a,b,c in [awning(seam(j),v) for j in range(Ncl+1)]],.016,hem)
for j in [0,11,35,52,81,92]:
    strand([(a,b-.02,c+.012) for a,b,c in [awning(seam(j),t/12) for t in range(13)]],.018,wine)
for side in [-1,1]:
    x=3.756*side
    strand([awning(x,0),awning(x,1),(3.459*side,.073,4.11)],.034,cord)
    line((3.166*side,-.016,4.642),awning(x,1),.064,oak)
    pin(x,-1.376,awning(x,1)[2],.089)
    line((x,-1.389,awning(x,1)[2]),(x,-1.489,4.325),.027,cord)
    for j in range(6):line((x,-1.489,4.38),(x+R(-.083,.092),-1.527,R(4.022,4.19)),.028,wine)
    orb((x,-1.499,4.373),.073,brass,1.24)
# Stitches repairing a cut on the left.
for j in range(8):
    p=-2.452-.036*j;v=.316+.061*j
    a=V(awning(p-.08,v));b=V(awning(p+.076,v+.033))
    line(a+V((0,-.035,.044)),b+V((0,-.035,.064)),.017,bone)
done('Cape canopy and seamwork')
group('25 · Supplies')
# Broken wheel and a stone wedge behind the counter.
X,Y,Z=3.111,.13,1.124
for r,m,d in [(1.134,walnut,.105),(1.213,bronze,.028)]:
    oval(X,Y,Z,r,r,d,m,32)
for i in range(10):
    a=tau*i/10
    line((X,Y,Z),(X+1.09*cos(a),Y,Z+1.09*sin(a)),.046,oak)
cov(X,Y,Z,.229,.291,woods[1])
cov(X,Y-.29,Z,.146,.061,brass)
for x,y,r in [(-3.637,-.53,.525),(-3.967,-1.33,.319),(3.684,-1.001,.483)]:sack(x,y,r)
for x,y,z,w in [(-3.512,-1.619,.188,.361),(-3.967,.081,.104,.322),(3.871,-1.456,.163,.36)]:chip(x,y,z,w,black)
done('Beach rubble, spokes and sackcloth',.009)
aspis(-3.319,.572,1.014,.888,walnut,False)
# Tackle salvaged from the landing beach.
for i in range(5):
    pts=[]
    for j in range(24):
        a=tau*j/24
        pts.append((2.324+(.323+.016*i)*cos(a)+sin(a*3+i)*.031,.321-.071*i+.023*cos(3*a),3.833+(.606+.022*i)*sin(a)))
    loop(pts,.064,[cord,cord,oak,cord,cord][i])
for i in range(3):
    line((1.89,i*.049,3.822+i*.064),(2.774,i*.056,3.794+i*.064),.047,walnut)
line((2.483,.116,3.86),(2.666,.141,3.104),.046,cord)
line((2.666,.141,3.104),(2.752,.141,3.001),.042,cord)
line((2.294,.28,4.497),(2.391,.05,5.205),.035,walnut)
orb((2.356,.03,4.559),.117,bronze)
done('Hemp cord salvaged from a beached boat')
# Hanging lamp, with a low flame and three bronze chains.
x,y,z=-2.497,-.449,3.514
for i in range(3):
    a=i*tau/3+.712
    line((x+.278*cos(a),y+.278*sin(a),z+.087),(x,y,4.608),.02,bronze)
line((x,y,4.649),(x,-.393,5.264),.035,cord)
oval(x,y,4.644,.092,.12,.022,brass,12)
post(x,y,z-.125,.175,.093,bronze,.29,n=12)
post(x,y,z+.05,.047,.317,brass,n=12)
orb((x,y,z-.152),.068,brass,1.369)
for i in range(3):
    p=x+.146*(i-1)
    orb((p,y,z+.153),.072,oil,1.51)
    pole((p,y,z+.167),(p+.071,y,z+.355+.161*(i==1)),.075,oil,.002,n=7)
d=bpy.data.lights.new('Lamp','POINT');d.energy=58;d.color=(1,.405,.093);d.shadow_soft_size=.29
obj('Lamplight',d).location=(x,y-.11,z+.426)
for j in range(5):
    a=-3.223+R(-.037,.136)
    strand([(a,.05,4.573),(a-.01,.19,4.028),(a+R(.098,.212),.094,3.751)],.018,bronze)
    for h in (4.212,3.996,3.753):
        p=V((a+.202*(4.5-h),-.136,h))
        off=V((R(-.28,.28),-.09,-.314))
        add([p,p+off*.48+V((.117,0,0)),p+off,p+off*.42-V((.064,.026,0))],[(0,1,2),(0,2,3)],pick([olive,olive,oak]))
done('Olive bough and hanging lamp')

group('30 · Trade table')
for side in (-1,1):
    for y in (-1.76,-.48):
        x=side*3.179
        line((x,y,.05),(x-.616*side,y,1.354),.122,woods[1])
        line((x-.68*side,y,.05),(x,y,1.354),.108,mid)
        lash(x-.332*side,y,.521,.158,7)
for i in range(19):
    box((i-9)*.338,-1.643,.738,.33,.108,.977+R(-.118,.048),pick(woods))
for z in (.289,1.162):box(0,-1.714,z,6.741,.131,.134,walnut)
for j in range(5):box(0,-1.764+j*.32,1.307,6.941+R(-.08,.06),.309,.147,pick(woods[1:]))
box(0,-1.955,1.32,6.958,.103,.163,oak)
for x,m in [(-2.161,plum),(0,panels),(2.161,plum)]:
    box(x,-1.162,1.398,1.719,1.662,.041,m)
    cutxz([(x-.86,1.396),(x+.86,1.396),(x+.86,.403),(x+.63,.294),(x,.193),(x-.86,.403)],-2.039,m)
    for s in (-1,1):
        line((x+.811*s,-2.067,1.395),(x+.811*s,-2.067,.448),.015,hem)
        line((x+.811*s,-2.067,.448),(x,-2.067,.264),.018,hem)
        pin(x+.748*s,-2.088,1.295,.048)
        for j in range(6):
            xx=x+s*(.025+.117*j);zz=.313+.029*j
            line((xx,-2.074,zz),(xx,-2.074,zz+.043),.015,hem)
    for z,h,w,d,ma in [(1.415,.093,1.567,1.127,walnut),(1.504,.055,1.477,1.066,bronze),(1.561,.086,1.407,.985,mid),(1.639,.023,1.454,1.048,brass),(1.665,.056,1.381,.991,m)]:
        box(x,-1.201,z,w,d,h,ma)
done('Display planks and wool runners',.016)
group('40 · Clay flask')
x,y,z=-2.161,-1.201,1.722
goods=[(x,y,2.327),(0,y,2.367),(2.161,y,2.396)]
# High contrast silhouette and paired handles.
rings=[(0,.231,deep),(.079,.315,terra),(.155,.264,deep),(.287,.383,terra),(.408,.423,terra),(.462,.434,deep),(.484,.435,hem),(.64,.436,deep),(.664,.432,hem),(.703,.429,deep),(.839,.393,terra),(.982,.229,terra),(1.012,.158,deep),(1.188,.159,terra),(1.221,.219,brass),(1.283,.214,deep),(1.293,.153,hem),(1.405,.165,cork)]
for (lo,r,ma),(hi,r2,mb) in zip(rings,rings[1:]):post(x,y,z+lo,hi-lo,r,mb,r2,n=24)
for j in range(24):
    a=tau*j/24;b=a+tau/48
    line((x+.445*cos(a),y+.445*sin(a),z+.51),(x+.445*cos(b),y+.445*sin(b),z+.61),.019,hem)
for side in [-1,1]:
    strand([(x+side*a,y,z+b) for a,b in [(.141,1.146),(.344,1.162),(.508,1.069),(.543,.899),(.413,.646)]],.061,deep)
    orb((x+.426*side,y-.017,z+.677),.067,brass)
orb((x-.204,y-.321,z+.814),.022,glint,2.31)
done('Black slip pilgrim flask',.004)
group('41 · Display • malleable edge')
for x in [-.328,.329]:
    box(x,-1.117,1.839,.122,.208,.234,brass)
    box(x,-1.117,2.001,.122,.208,.134,walnut)
box(0,-1.109,1.787,.964,.404,.12,walnut)
done('Cradle',.019)
reset(tr(-.29,-1.304,1.796)@rot(0,.642,0))
for d in [-1,1]:
    cutxz([(0,.441),(.156*d,.483),(.204*d,1.346),(0,1.76)],-.109,bright if d<0 else brass,.123)
    cutxz([(.111*d,.631),(.163*d,.512),(.207*d,1.344),(0,1.76),(.109*d,1.322)],-.119,milk if d<0 else oak)
    cutxz([(0,.506),(.406*d,.576),(.442*d,.679),(.481*d,.512),(.402*d,.437),(0,.372)],-.16,brass,.225)
    cov(.39*d,-.183,.509,.053,.044,bright)
post(0,0,.053,.42,.084,walnut,n=10)
for i in range(4):post(0,0,.114+i*.073,.023,.088,bright)
orb((0,0,.046),.13,bright,.83)
cov(0,-.17,.472,.15,.053,bright)
cov(0,-.23,.472,.085,.029,red)
cutxz([(0,.627),(.024,.797),(0,1.418),(-.025,.797)],-.132,milk)
done('02 · Golden leaf blade',.007)
group('42 · Hoplite shield')
for s in [-1,1]:
    box(2.161+s*.338,-1.103,1.785,.134,.191,.129,mid)
    box(2.161+s*.338,-1.32,1.817,.095,.25,.191,brass)
done('Aspis cradle',.013)
aspis(2.161,-1.261,2.419,.703,red)

group('50 · Merchant • original two-dimensional drawing')
# The ink card and the scarf share a camera-facing plane. No 3D body mesh.
merchant=obj('Billboard',None);merchant.empty_display_type='PLAIN_AXES'
merchant.location=(-.804,.367,3.542)
height=4.793
mm=startmat('Project character • original ink',(1,1,1))
tex=node('ShaderNodeTexImage',-661,121)
tex.image=bpy.data.images.load(str(base.parent/'Protagonist.png'))
tex.image.pack()
em=node('ShaderNodeEmission',200,251);bind(em.inputs[0],tex.outputs[0]);bind(em.inputs[1],4.6)
tp=node('ShaderNodeBsdfTransparent',200,19)
mx=node('ShaderNodeMixShader',605,208)
bind(mx.inputs[0],tex.outputs[1]);bind(mx.inputs[1],tp.outputs[0]);bind(mx.inputs[2],em.outputs[0])
bind(out.inputs[0],mx.outputs[0])
q=[(0,0),(1,0),(1,1),(0,1)]
add([((u-.489)*height*.5,(v-.771)*height,0) for u,v in q],[(0,1,2,3)],mm)
ink=done('Original Protagonist.png')
uv=ink.data.uv_layers.new()
for j,u in enumerate(q):uv.data[j].uv=u
ink.visible_shadow=False;ink.visible_diffuse=False;ink.visible_glossy=False;ink.parent=merchant
outline=glow('Washed ink',(.005,.01,.015),1)
scarf=glow('Red scarf',(.516,.008,.011),1)
scarfhi=glow('Woven edge',(.934,.263,.072),1)
hat=glow('Straw hat',(.85,.466,.133),1)
cane=glow('Wheat',(.619,.261,.046),1)
golden=glow('Hat rim',(1,.797,.397),1.4)
def flat(points,d,m,edge=.034):
    a=sum(x for x,y in points)/len(points);b=sum(y for x,y in points)/len(points)
    def face(f,z,ma):
        add([(a+(x-a)*f,b+(y-b)*f,z) for x,y in points],[tuple(range(len(points)))],ma)
    if edge>0:face(1+edge,d-.001,outline)
    face(1,d,m)
flat([(.123,-.879),(.439,-.847),(.693,-1.078),(.939,-1.091),(.736,-1.185),(.842,-1.346),(.466,-1.195)],.012,scarf,.123)
flat([(-.309,-.723),(-.018,-.767),(.301,-.717),(.391,-.86),(.168,-.944),(-.123,-.97),(-.37,-.851)],.015,scarf,.116)
flat([(-.289,-.793),(-.101,-.862),(.298,-.812),(.039,-.914),(-.143,-.908)],.016,scarfhi,0)
flat([(.246,-.773),(.345,-.849),(.274,-.931),(.174,-.851)],.018,golden,.113)
flat([(-.66,.405),(-.47,.773),(-.369,.843),(.224,.886),(.383,.816),(.586,.441)],.012,hat,.066)
flat([(-.635,.459),(-.544,.633),(.454,.686),(.559,.512)],.015,scarf,.024)
flat([(-.602,.511),(-.587,.557),(.492,.608),(.513,.578)],.016,scarfhi,0)
flat([(-1.011,.331),(-.868,.42),(-.291,.515),(.482,.564),(.898,.537),(.988,.472),(.591,.375),(-.664,.288)],.021,hat,.046)
flat([(-.931,.361),(-.682,.365),(.787,.48),(.916,.484),(.662,.418),(-.599,.309)],.022,cane,0)
flat([(-.759,.401),(-.259,.499),(.601,.544),(.36,.502)],.024,golden,0)
flat([(.243,.549),(.33,.604),(.524,.872),(.617,.84),(.552,.714),(.72,.753),(.625,.655),(.405,.564)],.021,scarfhi,.087)
paper=done('Flat scarf and straw hat')
paper.parent=merchant;paper.visible_shadow=False;paper.visible_glossy=False;paper.visible_diffuse=False

group('60 · Portrait and map lenses')
draft='draft' in sys.argv
layout={}
def compose(name,angle,yaw,w,h):
    cam=camera(name,(0,-35,3+35*tan(radians(angle))),(0,0,3),50)
    cam.data.type='ORTHO'
    cam.location=tr(0,0,3)@rot(0,0,radians(yaw))@tr(0,0,-3)@cam.location
    cam.rotation_euler=(V((0,0,3))-cam.location).to_track_quat('-Z','Y').to_euler()
    merchant.rotation_euler=cam.rotation_euler
    bpy.context.view_layer.update()
    view=cam.matrix_world.inverted()
    points=[view@o.matrix_world@v.co for o in S.objects if o.type=='MESH' for v in o.data.vertices]
    x0,x1=min(p.x for p in points),max(p.x for p in points)
    y0,y1=min(p.y for p in points),max(p.y for p in points)
    cam.location+=cam.matrix_world.to_3x3()@V(((x0+x1)*.5,(y0+y1)*.5,0))
    cam.data.ortho_scale=1.052*max(x1-x0,(y1-y0)*w/h)
    S.camera=cam
    S.render.resolution_x=w;S.render.resolution_y=h;S.render.resolution_percentage=55 if draft else 100
    bpy.context.view_layer.update()
    def uv(p):
        u,v,_=world_to_camera_view(S,cam,V(p))
        return [round(u*w),round((1-v)*h)]
    prefix='' if name=='Shop' else 'map'
    layout['shopSize' if name=='Shop' else 'mapSize']=[w,h]
    layout['merchant' if name=='Shop' else 'mapMerchant']=uv(merchant.location)
    layout['goods' if name=='Shop' else 'mapGoods']=[uv(p) for p in goods]
    print(name, str(layout),flush=True)
    S.render.filepath=str(base/('Pass'+name+'.png'))
    bpy.ops.render.render(write_still=True)
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(dev.type=='OPTIX' for dev in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for dev in prefs.devices:dev.use=dev.type=='OPTIX'
    S.cycles.device='GPU'
S.cycles.samples=4 if draft else 18
S.cycles.use_denoising=True
bpy.context.preferences.filepaths.save_version=0
compose('Stall',19,-6,720,596)
compose('Shop',10,0,1400,1100)
if not draft:
    for a in bpy.context.screen.areas:
        if a.type=='VIEW_3D':
            a.spaces.active.region_3d.view_perspective='CAMERA'
            a.spaces.active.overlay.show_overlays=False
            a.spaces.active.shading.color_type='MATERIAL'
    S.render.filepath='//PassShop.png'
    bpy.ops.wm.save_as_mainfile(filepath=str(base/'PassStall.blend'),compress=True)
    (base/'pass_shop_layout.json').write_text(json.dumps(layout,ensure_ascii=False,indent=2),encoding='utf8')
