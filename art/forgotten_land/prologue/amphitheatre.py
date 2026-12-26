"""The sand • a complete elliptical amphitheatre for the random duel event.
Blender 4.4 background rebuild: blender -b -t 8 --python amphitheatre.py
Pass -- draft to render a small lighting proof in .preview-tmp/roman.
Actors and reward controls belong to the game layer.
"""
from pathlib import Path
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf8').split("include('world')")[0]
exec(compile(src.replace("root=Path(__file__).resolve().parent","root=base.parent"),'studio.py','exec'),globals())
for o in (main,detail,route): bpy.data.objects.remove(o,do_unlink=True)
random.seed(72)
S.name='角斗场 · 沙场上的决斗'
S.render.image_settings.color_mode='RGB'
S.view_settings.exposure=.09
cam=camera('Duel • sand level',(0,-15,4.5),(0,4.0,4.35),21)
S.camera=cam
sunlight=next(o for o in S.objects if o.type=='LIGHT')
sunlight.data.energy=8.75
sunlight.data.color=(1,.745,.455)
sunlight.data.angle=.056
sunlight.rotation_euler=(-V((.65,-.38,1))).to_track_quat('-Z','Y').to_euler()
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.263,.385,.557,1)
def rock(name,c,g=1): return stone(name,c,.83,0,False,g)
def metal(name,c): return stone(name,c,.38,.64,False,.22)
ash=rock('Shadow • arch soffit',(.155,.115,.082))
ochre=rock('Earth • tile',(.225,.129,.066))
wheat=rock('Seat • marble',(.609,.441,.247))
cap=rock('Stone • cornice',(.635,.544,.415))
bone=rock('Parchment travertine',(.431,.355,.276))
light=rock('Masonry • ivory',(.657,.50,.348))
pale=rock('Pumice • white',(.792,.693,.501))
stones=[rock('Arcade • %02d'%i,shade((.442,.328,.208),i*.071+.78)) for i in range(7)]
red=rock('Madder',(.36,.011,.006),.22)
blood=rock('Wine',(.128,.004,.005),.32)
flame=rock('Scarlet',(.608,.023,.006),.25)
gold=metal('Gilding',(.972,.544,.108))
suncloth=rock('Saffron',(.956,.434,.035),.18)
canvas=rock('Linen',(.783,.557,.277),.28)
hull=rock('Beams',(.052,.018,.007))
void=rock('Darkness',(.004,.003,.003),0)
strap=metal('Bronze',(.21,.081,.026))
rope=rock('Cordage',(.218,.12,.053))
group('01  •  Above the cornice')
sky=startmat('Sirocco',(.66,.77,.86))
v=node('ShaderNodeTexCoord',-1850,330).outputs['Window']
xyz=node('ShaderNodeSeparateXYZ',-1620,620)
bind(xyz.inputs[0],v)
xx,yy=xyz.outputs[:2]
n=node('ShaderNodeVectorMath',-1600,150)
n.operation='MULTIPLY'
bind(n.inputs[0],v)
bind(n.inputs[1],(3.9,6.5,0))
cloud=noise(n.outputs[0],2.4,6,.64,-1380,225)
airflow=mapn(yy,.81,1,.134,-.095,-1350,560)
thickness=mathn('ADD',cloud,airflow,-1080,225)
basecolor=mix(mapn(xx,.2,.9,0,.97,-1080,650),(.132,.361,.62,1),(1.19,1.06,.795,1),-795,650)
saffron=mix(mapn(xx,.25,.83,0,1,-855,100),(.987,1.186,1.32,1),(4.57,3.2,1.74,1),-502,65)
em=node('ShaderNodeEmission',860,80)
bind(em.inputs[0],mix(mapn(thickness,.416,.67,0,.90,-819,414),basecolor,saffron,20,181))
bind(out.inputs[0],em.outputs[0])
add([(-220,161,-52),(220,161,-52),(220,161,195),(-220,161,195)],[(0,1,2,3)],sky)
m=done('Dust and clouds')
m.visible_shadow=m.visible_diffuse=m.visible_glossy=False

# Each rise, fascia and bank is lofted on the same oval. The axial portals
# are actual holes. Stairs occupy the gaps between blocks of seats.
def P(a,d,z):return ((25+d)*sin(a),(39+d)*cos(a),z)
def sector(a,b,d,D,z,Z,m):
    prism([P(a,d,0)[:2],P(b,d,0)[:2],P(b,D,0)[:2],P(a,D,0)[:2]],z,Z,m)
def belt(d,D,z,Z,m,n=168):
    for i in range(n):sector(tau*i/n,tau*(i+1)/n,d,D,z,Z,m)
def point(a,d,z,dx=0,dy=0):
    p=P(a,d,z)
    t=atan2((39+d)*sin(a),(25+d)*cos(a))
    return (p[0]+dx*cos(t)+dy*sin(t),p[1]-dx*sin(t)+dy*cos(t),z)
def column(a,d,z,Z,r):
    p=lambda h:point(a,d,h)
    pole(p(z),p(Z),r,light,.84*r,12)
    for t,h,w,m in [(z,.13,1.43,cap),(z+.13,.19,1.25,bone),(z+.32,.07,1.31,light),(Z-.37,.18,1.16,bone),(Z-.19,.14,1.48,light),(Z-.05,.08,1.59,cap)]:
        pole(p(t),p(t+h),r*w,m,n=10)
def arch(a,d,z,w,h,trim,m,depth=.95,closed=False):
    # Radial wedge stones with a crown key and inset dark passage.
    r=w/2
    for j in range(13):
        a0=pi*j/13+.004
        a1=pi*(j+1)/13-.004
        R0=r+trim*(1.24 if j==6 else 1)
        coords=[(ri*cos(t),h+ri*sin(t)+z) for ri,t in [(r,a0),(R0,a0),(R0,a1),(r,a1)]]
        add([point(a,d,Z,x,y) for y in (0,depth) for x,Z in coords],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],light if j==6 else (m or pick(stones)))
    for i in (-1,1):
        n=max(3,int(h/.43))
        for j in range(n):
            x=i*(r+trim/2)
            coords=[point(a,d,0,x+u,y)[:2] for u,y in [(-trim/2,0),(trim/2,0),(trim/2,depth),(-trim/2,depth)]]
            prism(coords,z+j*h/n,z+(j+1)*h/n-.009,m or pick(stones))
    if closed:
        add([point(a,d,z,-r-.1,depth),point(a,d,z,r+.1,depth)]+[point(a,d,z+h+(r+.11)*sin(pi*i/16),(r+.11)*cos(pi*i/16),depth) for i in range(17)],[tuple(range(19))],void)
def folds(a,d,z,w,h,cl=red,tip=0):
    # Full-height rippled vexilla, stitched edging and gilt diamond.
    def p(x,y):
        f=.105*sin(13*x)+.058*sin(22*x+3*y)
        return point(a,d,z-h*y-tip*(1-abs(x))*y,x*w/2,f-.07*y)
    def panel(x,u,y,v,c):
        add([p(x,y),p(x,v),p(u,v),p(u,y)],[(0,1,2,3)],c)
    for k in range(16):
        for j in range(9):
            panel(-1+2*k/16,-1+2*(k+1)/16,j/9,(j+1)/9,suncloth if j==7 or k in [1,14] else cl)
    pole(p(-1,0),p(1,0),.06,gold)
    for x in [-1,1]:orb(p(x,0),.12,gold,n=8)
    med=[point(a,d,z-h*y,w*x,-.255) for x,y in [(0,.171),(.296,.4),(0,.63),(-.296,.4)]]
    for i in range(4):pole(med[i],med[(i+1)%4],.043,suncloth,n=6)
    orb(point(a,d,z-h*.40,0,-.24),w*.08,gold,1.52,8)
group('02  •  Podium and animal gates')
n=72
for i in range(n):
    a=(i+.5)*tau/n
    k=min(i%36,35-i%36)
    if k<=0: continue
    for j in range(8):
        for h in range(2):
            a0=(i+h*.5)*tau/n
            a1=a0+.5*tau/n
            sector(a0+.00028,a1-.00028,0,1.6,-.03+j*.63,.59+j*.63,pick(stones))
    if k%3==1:
        sector(a-.012,a+.012,-.164,.31,0,4.64,cap)
        sector(a-.019,a+.019,-.28,.31,4.57,4.94,light)
        sector(a-.019,a+.019,-.28,.31,0,.42,light)
    if k%6==4:
        arch(a,-.36,0,1.85,1.76,.285,light,.30,True)
        for dx in range(-3,4):
            pole(point(a,-.17,.01,dx*.231),point(a,-.17,2.53-dx*dx*.03,dx*.231),.038,strap,n=6)
    for y,z,Z,c in [(-.11,.03,.29,bone),(-.16,.29,.44,ash),(-.10,.44,.54,light),(-.145,3.89,4.47,red),(-.24,4.47,4.59,gold),(-.30,4.65,4.89,light)]:
        sector(i*tau/n,(i+1)*tau/n,y,.08,z,Z,c)
for a in [0,pi]:
    arch(a,-.512,0,4.40,2.69,.58,None,4.67,True)
    for j in range(-6,7):
        pole(point(a,1.8,0,j*.318),point(a,1.8,4.92-j*j*.031,j*.318),.064,strap,n=8)
    for z in [.91,2.23,3.09]:pole(point(a,1.81,z,-2.23),point(a,1.81,z,2.23),.11,hull)
    for sign in [-1,1]:
        column(a+.133*sign,-.35,.02,5.08,.345)
        folds(a+.20*sign,-.53,4.89,1.75,3.37,flame,.43)
belt(-.34,3.4,4.94,5.13,bone)
belt(-.42,3.4,5.13,5.31,cap)
belt(-.32,.05,5.31,5.58,red)
belt(-.38,.09,5.58,5.69,light)
done('Walls • travertine, vermilion and gold',.016)
group('03  •  Cavea / stepped seating')
# Each section has a pair of steps for every ring of seats. Leave the axial
# sector of the first bank vacant for the projecting tribune.
def seats(count,d,z,run,rise,reserved=False):
    for i in range(24):
        a=tau*i/24
        if i in (0,12) and reserved:continue
        for j in range(count):
            y=d+j*run
            h=z+j*rise
            cut=.76/(25+y)
            l=a-pi/24+cut
            u=a+pi/24-cut
            c=pick(stones)
            for t in range(5):
                x=l+t*(u-l)/5
                X=x+(u-l)/5
                sector(x,X,y,y+run,h-.06,h+rise,c)
                sector(x,X,y-.038,y+run,h+rise-.105,h+rise,cap if j in [0,count-1] else light)
            for k in [0,1]:
                sector(u,a+pi/24+cut,y+run*k/2,y+run*(k+1)/2,h,h+rise*(k+1)/2,bone)
        if i%3==0:
            done('Cavea • bay %02d · elevation %.1f'%(i,z))
    done('Cavea • end bay · elevation %.1f'%z)
seats(8,2,5.16,.78,.44,True)
seats(13,11.5,13.06,.79,.455)
seats(13,25.2,23.61,.75,.46)
group('04  •  Vaulted galleries')
for d,z,n,w,h in [(8.13,8.61,48,2.96,2.25),(21.7,18.88,64,3.06,2.39)]:
    belt(d-1.12,d+4,z-.18,z,cap)
    belt(d+1.64,d+3.15,z,z+h+2,ash)
    belt(d+.35,d+3.15,z+h+1.03,z+h+1.87,pick(stones))
    belt(d-.34,d+4,z+h+1.84,z+h+2.06,light)
    belt(d-.26,d+4,z+h+2.06,z+h+2.44,bone)
    belt(d-.39,d+.21,z+h+2.44,z+h+2.53,cap)
    for j in range(n):
        a=tau*j/n
        a1=a+pi/n
        arch(a,d,z,w,h,.34,light,1.57,True)
        sector(a1-.014,a1+.014,d,d+1.81,z,z+h+1.92,pick(stones))
        column(a1,d-.133,z,z+h+1.88,.312)
        if j%(n//8)==1:folds(a1,d-.633,z+h+2.52,1.76,4.12,red,.42)
        if j%(n//8)==n//8-2:folds(a1,d-.633,z+h+2.52,1.76,4.12,red,.42)
        if j%16==15:done('Ambulatory · level %.1f · %02d'%(z,j))
    done('Gallery floor %.1f'%z)
belt(33.4,39.2,29.31,29.59,light)
belt(38.87,39.1,29.59,34.92,bone)
belt(33.4,39.45,34.6,35,light)
belt(33.27,39.46,35,35.14,cap)
belt(33.52,39.35,35.14,35.46,ochre)
for j in range(112):
    a=tau*j/112
    column(a,34.0,29.59,34.61,.381)
    if j%4==0:folds(a,33.43,34.62,1.44,3.75,flame,.33)
done('Porticus • upper colonnade')
group('05  •  Box of honour')
for a in [0,pi]:
    for j in range(9):
        d=1.3+.8*j
        sector(a-.139,a+.139,d,d+.805,5.05,5.42+.33*j,bone)
    sector(a-.16,a+.16,-1.06,1.96,5.09,5.59,light)
    sector(a-.163,a+.163,-1.11,-.53,5.57,6.32,ochre)
    sector(a-.167,a+.167,-1.18,-.35,6.31,6.46,cap)
    for sign in [-1,1]:
        for i in range(3):
            column(a+.137*sign,-.50+3.05*i,5.61+i*1.10,10.7,.285)
        folds(a+sign*.289,1.31,8.4,1.82,3.31,red,.37)
    for j in range(-4,5):
        pole(point(a,-1.14,5.59,j*.88),point(a,-1.14,6.27,j*.88),.06,gold)
    folds(a,-1.24,6.46,2.15,1.33,blood,.25)
    sector(a-.175,a+.175,-1.1,6,10.68,10.92,gold)
    sector(a-.173,a+.173,-1.07,5.8,10.91,11.44,red)
    sector(a-.181,a+.181,-1.27,6,11.44,11.58,gold)
    for d in [-1.38,5.99]:
        add([point(a,d,11.57,-4.51),point(a,d,11.57,4.51),point(a,d,13.32)],[(0,1,2)],blood)
        for sign in [-1,1]:pole(point(a,d,11.57,sign*4.51),point(a,d,13.32),.137,gold)
    for sign in [-1,1]:
        add([point(a,d,z,x) for x,z,d in [(0,13.3,-1.38),(0,13.3,5.99),(sign*4.5,11.56,5.99),(sign*4.5,11.56,-1.38)]],[(0,1,2,3)],red)
    orb(point(a,-1.51,12.32),.533,gold,.94)
    for k in range(-4,5):
        dx=k*.87
        for i in range(6):
            def kx(u): return point(a,-1.24,10.73-.37*sin(pi*u),dx+(u-.5)*.87)
            p=kx(i/6)
            q=kx((i+1)/6)
            add([p,q,(q[0],q[1],10.93),(p[0],p[1],10.93)],[(0,1,2,3)],red)
            pole(p,q,.033,suncloth,n=5)
done('Pulvinar • imperial canopy',.017)
group('06  •  Velarium')
for i in range(48):
    a=tau*i/48
    b=tau*(i+1)/48
    d=35.77
    pole(P(a,d,30),P(a,d,40.5),.134,hull,.09)
    orb(P(a,d,40.52),.168,gold)
    # A few bays are furled above the central entrance. Outer canvas on
    # either side forms a strong, irregular frame around the sky.
    k=min(i,47-i)
    l=34.42 if k<=2 else 23.3 if k==3 else 12.6 if k==4 else 5.15+R(-2.5,1.7)
    def sheet(u,v):
        t=a+(b-a)*u
        return P(t,d*(1-v)+l*v,36.6-5.35*v-.97*sin(pi*u)-.42*sin(pi*v))
    pole(P(a,d,40.47),sheet(0,1),.047,rope,n=5)
    pole(P(b,d,40.47),sheet(1,1),.047,rope,n=5)
    for j in range(9):
        u=j/9
        U=(j+1)/9
        for v,V1 in [(0,.5),(.5,.93),(.93,.958),(.958,1)]:
            c=red if v==.93 or j==8 else canvas if i%4 in (0,1) else pale
            add([sheet(u,v),sheet(U,v),sheet(U,V1),sheet(u,V1)],[(0,1,2,3)],c)
        pole(sheet(u,1),sheet(U,1),.047,rope,n=6)
    pole(P(a,d,40.25),P(b,d,40.25),.05,rope,n=5)
done('Velarium • 48 individual flights')
group('07  •  Harena / raked sand')
sand=startmat('Ocher and powdered shells',(.52,.328,.175))
pos=node('ShaderNodeNewGeometry',-1600,250).outputs[0]
grit=noise(pos,34,3,.79,-1250,180)
grain=noise(pos,4.23,3,.63,-1250,490)
patch=noise(pos,.261,4,.71,-1250,825)
splotch=mathn('ADD',patch,mathn('MULTIPLY',grain,.6,-915,503),-712,695)
dye=mix(mapn(splotch,.512,1.081,0,1,-476,712),(.216,.096,.035,1),(.844,.579,.285,1),-212,711)
sh=node('ShaderNodeBsdfPrincipled',633,300)
bind(sh.inputs[0],mix(mapn(grit,.23,.44,.68,0,-682,324),dye,(.16,.054,.021,1),145,451))
bump=node('ShaderNodeBump',226,30)
bump.inputs['Strength'].default_value=.416
bump.inputs['Distance'].default_value=.028
bind(bump.inputs['Height'],grit)
bind(sh.inputs['Normal'],bump.outputs[0])
bind(out.inputs[0],sh.outputs[0])
box(0,0,-.38,72,95,.76,sand)
for j in range(75):
    a=R(0,tau)
    length=R(.199,1.01)
    d=R(-4.6,-.53)
    r=R(.012,.093)
    m=pick([wheat,light,ochre,bone])
    for k in range(32):
        sector(a+k*length/32,a+(k+1)*length/32,d,d+r*sin((k+1)*pi/33),0,.005,m)
for k in range(475):
    x=R(-22,22)
    y=R(-8,34)
    a=R(0,tau)
    for j in range(random.randint(1,5)):
        xx=x+R(-.44,.44)
        yy=y+R(-.44,.44)
        l=R(.08,.48)
        if k%4:
            chip(xx,yy,.004,R(.008,.059),pick([ochre,bone,ash,pale,wheat]))
        else:
            box(0,0,0,l,R(.007,.035),.002,pick([wheat,light,bone]),tr(xx,yy,.002)@rot(0,0,a))
# A worn line raked into the sand marks the one-on-one fighting ground.
# Arc lengths vary and break up irregularly like repeated passes of a broom.
dust=rock('Chalk dust',(.914,.723,.462))
score=rock('Scuffed earth',(.214,.101,.039))
for ring,width,colour,skip in [(10.8,.038,ochre,.19),(11.02,.064,dust,.18),(11.27,.024,ochre,.34),(11.67,.138,dust,.11),(11.78,.058,ochre,.26),(12.14,.025,score,.43)]:
    for k in range(300):
        if random.random()<skip:continue
        a=k*tau/300
        b=a+tau/300*R(.58,1.04)
        q=ring+R(-.04,.04)
        def trace(t,r):
            f=(r+.047*sin(t*17)+.021*cos(t*7))
            return f*sin(t),9.35+f*cos(t),.004+R(0,.002)
        add([trace(a,q),trace(b,q),trace(b,q+R(.42,1.54)*width),trace(a,q+R(.34,1.17)*width)],[(0,1,2,3)],colour)
for k in range(220):
    a=R(0,tau)
    r=R(6.8,12.17)
    x=r*sin(a)
    y=9.35+r*cos(a)
    for j in range(random.randint(2,9)):
        l=R(.044,.48)
        w=R(.004,.024)
        xx=x+R(-.17,.17)
        yy=y+R(-.22,.22)
        add([(-l/2,0,0),(l/3,-w/2,0),(l/2,0,0),(0,w,0)],[(0,1,2,3)],pick([ochre,light,wheat,ash]),tr(xx,yy,.003)@rot(0,0,-a+R(-.2,.2)))
done('The arena • hoof marks and sand')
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
S.cycles.samples=3 if draft else 18
S.render.resolution_percentage=50 if draft else 100
S.render.filepath='//Amphitheatre.png'
bpy.context.preferences.filepaths.save_version=0
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(base/'Amphitheatre.blend'),compress=True)
S.render.filepath=str((base/'.preview-tmp'/'roman' if draft else base)/'Amphitheatre.png')
bpy.ops.render.render(write_still=True)
