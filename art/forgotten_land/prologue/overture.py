"""Overture • The threshold. Blender 4.4 background script, no actors or UI."""
from pathlib import Path
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf8').split("include('world')")[0]
exec(compile(src.replace("root=Path(__file__).resolve().parent","root=base.parent"),'studio.py','exec'),globals())
from bpy_extras.object_utils import world_to_camera_view
for o in (main,detail,route):bpy.data.objects.remove(o,do_unlink=True)
random.seed(721)
S.name='序幕 · 穹顶之下'
S.render.image_settings.color_mode='RGB'
S.view_settings.exposure=.045
Fpx=2340
pitch=atan(151/Fpx)
depth=19.6
camZ=depth*tan(pitch+atan(150/Fpx))
cam=camera('Overture · 690',(0,-depth,camZ),(0,0,camZ-depth*tan(pitch)),Fpx*36/1920)
S.camera=cam
bpy.context.view_layer.update()
for x in [-470,0,470]:
    p=V((x*((depth*cos(pitch)+camZ*sin(pitch))/Fpx),0,0))
    u,v,_=world_to_camera_view(S,cam,p)
    assert abs((1-v)*1080-690)<.02 and abs(u*1920-960-x)<.02
    print('Foot',960+x,690,tuple(p),flush=True)
skey=next(o for o in S.objects if o.type=='LIGHT')
skey.data.energy=7.2;skey.data.color=(1,.795,.493);skey.data.angle=.089
skey.rotation_euler=(-V((8.1,7.1,4.53))).to_track_quat('-Z','Y').to_euler()
sun((-3,-6,6),.52,.36,(.641,.805,1))
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.249,.34,.494,1)
def rock(name,c,grain=.36):return stone(name,c,.752,0,False,grain)
chalk=rock('Weathered limestone',(.79,.708,.56))
rust=rock('Iron veins',(.31,.124,.045))
soot=rock('Ashen slate',(.056,.098,.141))
slate=rock('Cerulean ash',(.147,.203,.268))
dusk=rock('Wet basalt',(.026,.062,.088))
sand=rock('Warm sandstone',(.49,.355,.227))
pearl=rock('Sunlit marble',(.853,.781,.647))
gilt=stone('Antique gold',(.884,.495,.095),.28,.76,False,.051)
pale=stone('Shell mosaic',(.943,.762,.435),.38,.32,False,.044)
vermilion=rock('Ochre scarlet',(.712,.024,.008))
madder=rock('Red velvet',(.29,.004,.008))
dry=rock('Autumn moss',(.49,.25,.055))
seaweed=rock('Laurel',(.224,.217,.049))
spruce=rock('Old leaves',(.068,.103,.047))
lightLeaf=rock('Gilded reeds',(.939,.627,.165))
def matL(m):
    m.visible_shadow=False;m.visible_diffuse=False;m.visible_glossy=False
    return m
def xyz():
    pos=node('ShaderNodeNewGeometry',-1560,0)
    sep=node('ShaderNodeSeparateXYZ',-1320,0);bind(sep.inputs[0],pos.outputs[0])
    return sep.outputs[:]
def emit(c):
    em=node('ShaderNodeEmission',690,100);bind(em.inputs[0],c);bind(out.inputs[0],em.outputs[0])
def lightfield(name,a,b,z0,z1,right=(1.69,.83,.41,1),power=.55):
    m=startmat(name,(.66,.835,.97))
    X,Y,Z=xyz()
    f=mapn(Z,z0,z1,0,1,-1040,200)
    f=mathn('POWER',f,.61,-844,204)
    c=mix(f,(*a,1),(*b,1),-532,208)
    glowX=mapn(X,-34,31,0,power,-840,-150)
    emit(mix(glowX,c,right,-34,150,'ADD'))
    return m
def wedge(seq,y,t,m):
    n=len(seq)
    add([(x,Y,z) for Y in (y,y+t) for x,z in seq],[tuple(range(n)),tuple(range(n*2-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)],m)
group('10 · Beyond the sea of fog')
sky=lightfield('Apricot dawn',(.246,.681,1.012),(.643,1.27,1.737),-12,1,(3.83,1.61,.389,1),.97)
box(0,134,0,270,.26,202,sky)
matL(done('Horizon'))
faint=lightfield('Pale in the haze',(.176,.452,.63),(.762,1.11,1.368),-13,10)
nearFog=lightfield('Spines in mist',(.09,.241,.374),(.212,.453,.681),-7,12,(1.3,.641,.213,1),.58)
sunFog=lightfield('Far shore',(.273,.72,.961),(.518,.961,1.176),-8,8,(2.71,1.16,.32,1),.63)
def tower(x,y,z,w,tilt,mat):
    reset(tr(x,y,z)@rot(0,tilt,.211))
    box(0,0,-19,w,w*.76,38,mat)
    for j in range(5):
        dz=w*R(-.33,.287)
        a=(j-2)*w*.196
        box(a,0,dz-w*.38,w*.185,w*R(.64,.87),w*.91,mat)
        if j%2:pole((a,0,dz),(a,0,dz+w*R(.11,.61)),.066*w,mat,.003,5)
    for k in [-1,1]:box(k*w*.48,0,-4*w,.117*w,.89*w,6.48*w,mat)
    for j in [1.32,1.42,2.72]:box(0,0,-j*w,w*1.13,w*.934,.072*w,mat)
    matL(done('Distant broken spire'))
for i in range(34):
    x=R(-54,53);y=R(71,92);z=R(-2,7)
    tower(x,y,z,R(1.43,5.0),R(-.36,.39),faint)
for i in [(-18,47,6.9,4,-.28),(-16,49,7.2,2.2,.023),(-12,52,2.5,3,.22),(-7,56,4.03,2.71,.16),(-5.4,56,3.21,.98,-.19),(14,52,2.37,3,-.11),(18,51,6.92,4.19,-.18),(23,47,7.13,2.81,.31)]:
    tower(*i,nearFog)
def aqueduct(x,y,z,w,n,angle,m):
    reset(tr(x,y,z)@rot(0,0,angle))
    for i in range(n+1):
        u=w*i
        box(u,0,-21,w*.155,w*.265,42,m)
        box(u,0,-3.23,w*.191,w*.302,.36,m)
        box(u,0,-3.7,w*.207,w*.34,.281,m)
        if i==n:break
        box(u+w*.5,0,0,w,w*.21,.34,m)
        seq=[(u+w*.5+w*.429*cos(j*pi/22),-w*.818+w*.782*sin(j*pi/22)) for j in range(23)]
        wedge(seq+[(u,0),(u+w,0)],-.26,1,m)
    matL(done('Bridge receding'))
aqueduct(-51,38,1.507,7.84,6,-.15,sunFog)
aqueduct(7.5,45,-.099,8.77,4,.21,sunFog)
aqueduct(-35,62,-3.573,8.41,8,-.04,nearFog)
for x,y,z,w in [(-21,28,6,.7),(-8.4,41,4,.55),(23,39,7,.431),(-1.72,61,6,.334),(8,40,3,.461),(-19,57,-3,.917),(10,46,-1,.512)]:
    for i in range(11):
        a,b,c=R(-4,4),R(-2,2),R(-1.7,1.7);r=w*(1 if i==0 else R(.043,.363))
        box(0,0,0,r,.707*r,1.53*r,pick([sunFog,nearFog]),tr(x+a,y+b,z+c+.58*a)@rot(R(-.4,.5),R(-.89,.99),.47))
matL(done('Last stones afloat'))
group('20 · Great gate')
def archrow(x,y,z,r,t,oc,d,n,mats,split=False):
    for j in range(n):
        if split and j in [6,7]:continue
        a,b=(j+.017)*pi/n,(j+.983)*pi/n
        uneven=R(-.014,.016)
        v=[(x+cos(q)*Rr,z+sin(q)*(Rr-r+r*oc)) for q,Rr in [(a,r),(b,r),(b,r+t),(a,r+t)]]
        wedge(v,y+uneven,d,pick(mats))
z0=-.565
Rarch=8.133
for y0,r,w,d,mats,split in [(7.513,Rarch,.394,1.3,[chalk,C,W],True),(7.273,Rarch+.354,.13,.948,[M],True),(7.59,Rarch+.47,.873,1.05,[D,B,C],False),(7.526,Rarch+1.28,.235,1.267,[W],False),(8.947,Rarch-.144,.302,.841,[chalk],True)]:
    archrow(0,y0,z0+(r-Rarch)*.36,r,w,.675,d,33,mats,split)
for j in range(29):
    x=(j-14)*.88
    top=sqrt(max(0,1-(x/(Rarch+.493))**2))*5.931-.42
    box(x,8.361,top+3.9,.874,1.057,7.8,pick([D,B,slate]))
for z,m,w in [(6.5,soot,.249),(6.64,gilt,.034),(6.79,C,.264),(6.98,slate,.17)]:
    box(0,7.41,z,23,1.98,w,m)
for side in (-1,1):
    box(side*9.09,8.13,-9.4,2.08,2.14,18.28,B)
    for z,w,h,m in [(-.26,2.33,.49,W),(-.539,2.255,.11,gilt),(-.724,2.2,.256,C)]:
        box(side*9.09,8.13,z,w,2.4,h,m)
done('Limestone voussoirs',.014)
# A narrower, gilded archivolt at the far end of the gallery.
archrow(.1,14.66,-1.46,10.32,.53,.662,1.25,29,[F,C],True)
archrow(.1,14.78,-1.39,10.86,.11,.662,1.1,29,[M],True)
done('Farthest archivolt',.02)
def pillar(x,y,h,r,tilt):
    reset(tr(x,y,0)@rot(0,tilt,.17))
    for z,w,d,m in [(.21,1.397,.44,slate),(.529,1.276,.187,W),(.684,1.239,.121,gilt),(.916,1.139,.328,C)]:
        box(0,0,z,w*2*r,w*2*r,d,m)
    for z,w,d,m in [(1.089,1.236,.14,W),(1.196,1.141,.093,D),(1.319,1.101,.17,C)]:
        pole((0,0,z-d/2),(0,0,z+d/2),w*r,m,n=17)
    pole((0,0,1.375),(0,0,h),.951*r,chalk,.764*r,19)
    for j in range(16):
        a=j*tau/16;u,v=cos(a),sin(a)
        pole((.951*r*u,.951*r*v,1.375),(.764*r*u,.764*r*v,h),.076*r,slate,.071*r,8)
    for z,w,h1,m in [(h,.972,.221,W),(h+.236,1.055,.254,gilt),(h+.494,1.206,.268,B)]:
        pole((0,0,z-h1/2),(0,0,z+h1/2),w*r,m,n=20)
    done('Border column',.017)
for j in [-1,1]:
    pillar(j*8.243,3.96,8.21,1.03,.035*j)
    pillar(j*7.013,-1.2,8.01,.841,.025*j)
def curtain(x,y,z,w,h,k):
    def pt(u,v):
        return (x+(u-.5)*w+.15*v*k+.175*k*sin(v*4),y+.068*sin(13*u+v*1.68)-.24*sin(pi*v),z-h*v+(.494*abs(u-.5)+.121*cos(u*47))*v**5)
    n=25
    for i in range(n):
        for j in range(31):
            add([pt(a/n,b/31) for a,b in [(i,j),(i,j+1),(i+1,j+1),(i+1,j)]],[(0,1,2,3)],gilt if i in [1,23] or j in [2,28] else madder)
    done('Old banner')
for side in (-1,1):curtain(6.414*side,.41,6,1.17,4.749,side)

group('30 · First light')
palette=[rock('Floor %02d'%i,shade((.531,.469,.324),.724+.067*i),.528) for i in range(7)]
box(0,-1.489,-.286,24,15,.374,soot)
for j in range(13):
    y=4.337-j*1.261;x=-10.6+R(-.847,.14)
    while x<10:
        w=R(1.329,2.823)
        m=pick(palette) if y>-.722 else pick([slate,D,B])
        h=R(-.014,.002)
        dx,dy=R(.013,.176),R(.034,.23)
        prism([(x+.009,y-.622),(x+w-.023-dx,y-.622),(x+w-.011,y-.622+dy),(x+w-.01,y+.618),(x+.019+dy*.427,y+.618),(x+.009,y+.618-dx)],h-.24,h,m)
        if R(0,1)<.26:
            a=x+w*R(.13,.87);b=y+R(-.37,.39)
            r=.043
            prism([(a-r,b),(a+r,b),(a+.12,b+.112),(a+.008,b+.214)],.001,.004,pick([B,C,D]))
        x+=w
done('Worn marble and fractured joints',.012)
inlay=glow('Rays on brass',(.99,.549,.138),1.021)
for y in [-1.434,1.382]:
    for h,w,m in [(0,.118,slate),(.105,.038,inlay),(-.105,.034,gilt)]:
        box(0,y+h,.009,19,w,.015,m)
    for i in range(-13,14):
        x=i*.692
        prism([(x-.189,y),(x,y+.05),(x+.189,y),(x,y-.05)],.015,.019,inlay)
for side in [-1,1]:
    for i in range(3):
        x=side*(5.64+i*.08)
        box(x,0,.004,.025,6,.015,gilt)
done('Gilded axial inlay')
for side in [-1,1]:
    for j in range(16):
        q=R(.04,.342)
        x=side*R(5.212,7.052);y=R(1.24,4.42)
        box(0,0,0,q*1.21,q*1.53,q*.741,pick([B,C,W,D]),tr(x,y,.13*q)@rot(R(-.22,.62),R(-.14,.39),R(-2.6,2.6)))
    for j in range(6):
        x=side*R(5.68,7.471);y=R(-1.513,.214)
        box(0,0,0,R(.415,.88),R(.4,.9),R(.21,.46),pick([B,C,D]),tr(x,y,.115)@rot(R(-.4,.77),R(-.414,.551),R(-2.6,2.6)))
    for i in range(156):
        x=side*R(4.938,7.483);y=R(-3.453,3.622)
        chip(x,y,.039,R(.021,.225),pick([C,W,D,B]))
    for i in range(92):
        chip(R(-6.447,6.512),R(3.021,4.691),.032,R(.018,.138),pick([D,C,B,W]))
done('Masonry at the margins',.008)
def laurel(x,y,s):
    for i in range(47):
        a=R(0,tau);L=R(.3,1)*s
        p=V((x+R(-.25,.25),y+R(-.222,.23),-.042))
        v=V((cos(a)*L,sin(a)*L,L*R(.87,1.831)))
        w=V((-sin(a)*.128*L,cos(a)*.128*L,0))
        q=p+v*.421+V((0,0,.076))
        add([p,q-w,p+v,q+w,q+V((0,-.018,.021))],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],pick([seaweed,dry,spruce,lightLeaf]))
for side in [-1,1]:
    for x,y,s in [(5.844,2.619,.434),(5.471,3.413,.238),(6.149,.421,.54),(5.182,-1.191,.361),(5.441,-1.922,.464),(5.142,-2.64,.182),(2.8,4.311,.112)]:
        laurel(side*x,y,s)
done('Autumn laurel')
for i in range(89):
    x=R(-8,8);y=R(-.3,6.939);z=R(.1,5.541)
    w=R(.004,.014)
    chip(x,y,z,w,pick([gold,frost]))
done('Specks in the rafters')
# Backlit dust in the space between the ceiling and the stage. The shaft
# range falls off smoothly at the ends of the old stone floor.
def shafts(d,origin,slant,width,intensity,sky):
    m=startmat('Aperture wash',(.96,.742,.331))
    uv=node('ShaderNodeTexCoord',-1940,0)
    s=node('ShaderNodeSeparateXYZ',-1710,0);bind(s.inputs[0],uv.outputs['Window'])
    u,v=s.outputs[:2]
    axis=mathn('MULTIPLY_ADD',v,slant,-1450,204)
    bind(axis.node.inputs[2],origin)
    dx=mathn('SUBTRACT',u,axis,-1193,244)
    ax=mathn('ABSOLUTE',dx,0,-943,239)
    dx1=mapn(ax,0,width,1,0,-744,255)
    dx1=mathn('POWER',dx1,2,-531,236)
    edge1=mapn(v,.289,.6,0,1,-949,-114)
    edge2=mapn(v,.664,.819,1,0,-956,-304)
    coverage=mathn('MULTIPLY',dx1,intensity,-284,84)
    coverage=mathn('MULTIPLY',coverage,edge1,-127,56)
    coverage=mathn('MULTIPLY',coverage,edge2,60,-67)
    lite=node('ShaderNodeEmission',225,144);bind(lite.inputs[0],sky)
    white=node('ShaderNodeBsdfTransparent',243,-137)
    mixsh=node('ShaderNodeMixShader',615,55);bind(mixsh.inputs[0],coverage);bind(mixsh.inputs[1],white.outputs[0]);bind(mixsh.inputs[2],lite.outputs[0])
    bind(out.inputs[0],mixsh.outputs[0])
    add([(-.5*d,-.26*d,-d),(.5*d,-.26*d,-d),(.5*d,.26*d,-d),(-.5*d,.26*d,-d)],[(0,1,2,3)],m,cam.matrix_world)
    matL(done('Sun breaks through'))
shafts(24,.196,.608,.258,.642,(3.441,1.831,.673,1))
shafts(23,.063,.59,.057,.264,(3.441,1.831,.673,1))
shafts(22,.194,.044,.469,.213,(.873,1.661,2.063,1))
# A transparent dark gauze in front of the lens. Keep title and captions readable.
group('40 · Falloff')
vignette=startmat('Ink on glass',(.03,.046,.072))
uv=node('ShaderNodeTexCoord',-1650,0)
ch=node('ShaderNodeSeparateXYZ',-1410,0);bind(ch.inputs[0],uv.outputs['Window'])
xx,yy=ch.outputs[:2]
x1=mathn('SUBTRACT',xx,.5,-1300,-210)
x2=mathn('ABSOLUTE',x1,0,-1150,-210)
sides=mapn(x2,.343,.517,0,.56,-1000,-320)
top=mapn(yy,.783,1,0,.81,-1050,215)
basefog=mapn(yy,.34,.155,0,.977,-1050,-12)
k=mathn('MAXIMUM',basefog,top,-641,179)
inv=mathn('SUBTRACT',1,k,-476,290)
edge=mathn('MULTIPLY',inv,sides,-280,-184)
mask=mathn('ADD',k,edge,4,108)
em=node('ShaderNodeEmission',213,234);bind(em.inputs[0],(.003,.008,.018,1))
trans=node('ShaderNodeBsdfTransparent',376,-72)
mixnode=node('ShaderNodeMixShader',695,194);bind(mixnode.inputs[0],mask);bind(mixnode.inputs[1],trans.outputs[0]);bind(mixnode.inputs[2],em.outputs[0]);bind(out.inputs[0],mixnode.outputs[0])
add([(-.88,-.6,-1),(.88,-.6,-1),(.88,.6,-1),(-.88,.6,-1)],[(0,1,2,3)],vignette,cam.matrix_world)
matL(done('Gauze'))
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
S.cycles.samples=5 if draft else 10
S.render.resolution_percentage=51 if draft else 100
S.render.filepath='//Overture.png'
bpy.context.preferences.filepaths.save_version=0
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(base/'Overture.blend'),compress=True)
S.render.filepath=str(base/'Overture.png')
bpy.ops.render.render(write_still=True)

