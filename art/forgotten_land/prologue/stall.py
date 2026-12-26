"""The Peaceful Peddler. Offline build: blender -b --factory-startup -P stall.py"""
from pathlib import Path
import json
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf8').split("include('world')")[0]
exec(compile(src.replace("root=Path(__file__).resolve().parent","root=base.parent"),'studio.py','exec'),globals())
from bpy_extras.object_utils import world_to_camera_view
for ob in (main,detail,route):bpy.data.objects.remove(ob,do_unlink=True)
random.seed(716)
S.name='遗忘之地 · 和平主义者的小摊'
S.render.image_settings.color_mode='RGBA'
S.render.film_transparent=True
S.cycles.transparent_max_bounces=14
S.view_settings.exposure=.11
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.27,.367,.535,1)
sunlight=next(o for o in S.objects if o.type=='LIGHT')
sunlight.data.energy=3.31;sunlight.data.angle=.18
sun((-5,-5,8),4.52,.15,(1,.816,.582))
sun((6,-7,2),1.27,.32,(.774,.872,1))
def mat(name,c,m=.0,r=.59,g=.27):return stone(name,c,r,m,False,g)
brass=mat('Old brass',(.916,.444,.096),.73,.32,.12)
bronze=mat('Copper',(.53,.196,.045),.62,.295,.12)
bright=mat('Gold leaf',(1,.668,.211),.57,.29,.03)
bone=mat('Oatmeal canvas',(.973,.812,.54))
duck=mat('Green duck cloth',(.008,.228,.2))
blue=mat('Patina at dusk',(.004,.091,.103))
deep=mat('Deep indigo',(.006,.021,.038))
red=mat('Lacquer',(.684,.011,.009),.12,.24,.08)
wine=mat('Rust satin',(.259,.016,.019))
oak=mat('Honey maple',(.617,.304,.096))
woods=[mat('Cypress %d'%i,shade((.385,.122,.036),.72+.145*i)) for i in range(6)]
walnut=mat('Heartwood',(.124,.038,.016))
mid=mat('Cedar',(.294,.095,.036))
cork=mat('Cork',(.471,.202,.085))
aqua=mat('Chrysocolla',(.018,.51,.531),.22,.22,.03)
milk=mat('Milk',(.954,.88,.75))
lamp=glow('Tallow',(1,.425,.052),6)
sunhit=glow('Specular flecks',(1,.89,.51),3.95)
def post(x,y,z,h,r,m,t=None,n=12):pole((x,y,z),(x,y,z+h),r,m,t,n)
def cov(x,y,z,r,d,m,n=16):pole((x,y,z),(x,y-d,z),r,m,n=n)
def line(p,q,w,m):pole(p,q,w,m,n=7)
def loop(v,w,m,closed=True):
    for a,b in zip(v,v[1:]+([v[0]] if closed else [])):line(a,b,w,m)
def cutxz(v,y,m,d=.018):
    n=len(v)
    add([(x,i,z) for i in (y,y+d) for x,z in v],[tuple(range(n)),tuple(range(n*2-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)],m)
def lantern(x,y,z):
    post(x,y,z,.09,.217,brass)
    post(x,y,z+.091,.491,.194,lamp,.182,8)
    post(x,y,z+.585,.055,.247,bronze)
    post(x,y,z+.641,.17,.234,brass,.056,8)
    for j in range(4):
        a=tau*(j+.5)/4
        post(x+.203*cos(a),y+.203*sin(a),z+.07,.54,.016,walnut)
    post(x,y,z-.04,.059,.174,walnut)
    orb((x,y,z-.119),.072,bronze,1.32)
    d=bpy.data.lights.new('Candle','POINT');d.energy=16;d.color=(1,.416,.066);d.shadow_soft_size=.238
    obj('Candleglow',d).location=(x,y-.24,z+.27)
def potion(x,y,z,tint,scale1):
    for a,h,r,t,m in [(0,.06,.168,.179,brass),(.061,.146,.173,.215,tint),(.207,.14,.215,.195,tint),(.347,.178,.195,.083,tint),(.525,.102,.083,.09,brass),(.63,.095,.075,.09,cork)]:
        post(x,y,z+a*scale1,h*scale1,r*scale1,m,t*scale1)
def jar(x,y,z,r,m):
    for a,h,w,t,ma in [(0,.14,.57,.82,m),(.14,.7,.82,1,m),(.84,.27,1,.97,m),(1.11,.43,.97,.4,m),(1.54,.11,.434,.48,brass),(1.65,.1,.49,.49,m)]:
        post(x,y,z+a*r,h*r,r*w,ma,r*t,n=14)
    post(x,y,z+1.733*r,.025,.43*r,deep)
def sack(x,y,r,z=0):
    for a,h,w,t,ma in [(0,.22,.744,.98,bone),(.22,.67,.98,1,bone),(.89,.82,1,.71,bone),(1.71,.15,.71,.45,bone),(1.86,.19,.46,.38,walnut),(2.05,.29,.38,.59,bone)]:
        post(x,y,z+a*r,h*r,r*w,ma,r*t,n=9)
    post(x,y,z+2.322*r,.014,.497*r,walnut)
    for i in (-1,1):line((x,y-.39*r,z+1.9*r),(x+.26*i*r,y-.99*r,z+1.28*r),.025,walnut)
def rosette(x,y,z,r,m):
    seq=[(x+sin(j*pi/4)*r*(.42 if j%2 else .85),z+cos(j*pi/4)*r*(.48 if j%2 else 1.18)) for j in range(8)]
    cutxz(seq,y,m)
group('10 · Cypress joinery')
# Joinery under the awning.
for side in (-1,1):
    x=side*3.24
    for y in (-.276,1.306):
        box(x,y,2.842,.226,.252,5.684,pick(woods))
        box(x,y,.137,.379,.379,.274,walnut)
        box(x,y,.328,.299,.299,.127,bronze)
        for h in (1.63,4.75,5.17,5.42):
            box(x,y,h,.275,.303,.067,brass)
        line((x,y,4.60),(x-.94*side,y,5.57),.1,mid)
        for h in (1.64,4.60,5.26):cov(x,y-.125,h,.058,.069,bright,9)
    box(x,.5,5.541,.306,2.966,.225,mid)
box(0,-.241,5.60,7.614,.293,.257,walnut)
box(0,1.363,5.39,6.661,.291,.258,walnut)
# Pale curtain behind the sprite to keep the black ink legible.
for i in range(25):
    x=(i-12)*.26
    box(x,1.303+sin(i*.84)*.023,2.94,.268,.075,4.99,bone)
for s in (-1,1):
    x=2.489*s
    for j in range(8):box(x+(j-3.5)*.219,1.171,2.336,.207,.081,4.022,pick(woods))
    for z in [.77,1.54,2.53,3.47]:
        box(x,.637,z,1.531,.93,.125,mid)
        box(x,.143,z,.082,.091,.165,brass)
        for i in (-1,1):box(x+.694*i,.141,z,.082,.091,.165,bronze)
    for i in range(3):potion(x+(i-1)*.48,.39,2.592,pick([blue,duck,red,brass]),R(.75,1.14))
    jar(x,.746,3.531,.466,pick([duck,oak]))
    for i in range(3):box(x+(i-1)*.447,.66,1.66,.412,.534,.77,pick([oak,walnut,blue]))
    box(x,1.064,4.528,1.57,.162,.119,walnut)
    box(x,1.064,4.459,1.57,.175,.044,brass)
done('Cypress frame and shelves',.019)
group('20 · Teal and oat striped canvas')
for j in range(13):
    x=(j-6)*.601
    cloth=duck if j%2==0 else bone
    lo,hi=x-.3005,x+.3005
    coords=[]
    for edge in [lo,x-.206,x,x+.206,hi]:
        crown=max(0,1-abs(edge-x)/.3005)
        coords.extend([(edge,y,z+.037*crown) for y,z in [(1.92,5.76),(1.084,6.49),(.93,6.53),(.31,6.115),(-.22,5.967),(-1.293,5.775),(-1.48,5.758)]])
    add(coords,[(7*i+n,7*i+n+1,7*i+n+8,7*i+n+7) for i in range(4) for n in range(6)],cloth)
    curve=[(x+.299*cos(pi*i/14),5.537-.273*sin(pi*i/14)) for i in range(15)]
    cutxz([(lo,5.775),(hi,5.775)]+curve,-1.491,cloth,.029)
    loop([(a,-1.514,b+.027) for a,b in curve],.015,bright,False)
    if j%2==0:rosette(x,-1.52,5.511,.112,bright)
for y,z in [(1.075,6.502),(-1.491,5.76)]:
    line((-3.96,y,z),(3.96,y,z),.046,brass)
    for side in (-1,1):orb((3.97*side,y,z),.081,bright)
for j in (-1,1):
    x=3.911*j
    cutxz([(x-.01,5.738),(x+.01,5.738),(x,5.751)],-.21,duck)
    add([(x,1.919,5.758),(x,1.08,6.48),(x,.927,6.49),(x,.31,6.112),(x,-.21,5.938),(x,-1.47,5.74)],[(0,1,2,3,4,5)],blue)
    line((x,-1.447,5.69),(x,-1.447,5.084),.032,brass)
    orb((x,-1.447,5.17),.109,brass)
    post(x,-1.447,4.821,.322,.095,red2,.061)
awning=done('Split-lap sailcloth')
awning.location.z=.065;awning.scale.y=.73
for side in (-1,1):
    x=side*2.709
    line((x,-.744,5.691),(x,-.744,4.875),.022,bronze)
    lantern(x,-.744,4.083)
    for i in range(5):
        a=R(-.7,.7)
        y=-.033+R(-.08,.09)
        c=V((side*3.402,y,5.178))
        v=V((side*R(.02,.48),-.16,-R(.22,.81)))
        line(c,c+v,.018,blue)
        for t in (.36,.61,.87):
            p=c+v*t
            d=V((R(-.17,.19),-.037,-.205))
            add([p,p+d*.46+V((.091,0,0)),p+d,p+d*.46-V((.091,0,0))],[(0,1,2),(0,2,3)],pick([duck,blue,oak]))
done('Lights and herbs',.007)
group('30 · Counter')
for side in (-1,1):
    for y in (-1.76,-.48):
        x=side*3.179
        box(x,y,.693,.208,.21,1.38,mid)
        box(x,y,.189,.251,.25,.239,bronze)
for i in range(19):box((i-9)*.338,-1.643,.737,.33,.108,.984,pick(woods))
for z in (.283,1.162):box(0,-1.714,z,6.741,.131,.134,walnut)
for j in range(5):box(0,-1.764+j*.32,1.307,6.941,.309,.147,pick(woods[1:]))
box(0,-1.955,1.32,6.958,.103,.163,oak)
for x,m in [(-2.161,wine),(0,blue),(2.161,duck)]:
    box(x,-1.162,1.398,1.719,1.662,.041,m)
    cutxz([(x-.86,1.396),(x+.86,1.396),(x+.86,.403),(x,.193),(x-.86,.403)],-2.039,m)
    for side in (-1,1):
        line((x+.811*side,-2.074,1.395),(x+.811*side,-2.074,.448),.018,bright)
        line((x+.811*side,-2.074,.448),(x,-2.074,.264),.018,bright)
    rosette(x,-2.079,.354,.049,bright)
    for z,h,w,d,ma in [(1.415,.093,1.584,1.127,walnut),(1.504,.053,1.477,1.066,brass),(1.56,.087,1.407,.985,mid),(1.639,.043,1.454,1.048,bright),(1.681,.042,1.381,.99,m)]:
        box(x,-1.201,z,w,d,h,ma)
done('Three plinths and velvet runners',.019)
sack(-3.639,-.499,.483);sack(-3.561,.435,.604)
jar(-3.83,-1.338,0,.394,duck)
jar(3.724,-.521,0,.604,blue)
sack(3.631,-1.525,.421)
for j in range(6):
    x,y=3.71+R(-.19,.15),-.535+R(-.18,.19)
    line((x,y,.478),(x+.114*j-.22,y,R(1.43,1.98)),.067,oak)
done('Stockpiles',.014)

group('40 · Display • ruby tonic')
x,y,z=-2.161,-1.201,1.719
goods=[(x,y,2.317),(0,y,2.405),(2.161,y,2.367)]
for a,h,w,t,m in [(0,.076,.213,.294,brass),(.081,.117,.261,.414,red),(.198,.283,.414,.449,red),(.481,.202,.449,.374,red),(.683,.15,.374,.167,red),(.833,.192,.167,.179,red),(.904,.062,.202,.209,brass),(.99,.094,.201,.222,bright),(1.074,.146,.17,.202,cork)]:
    post(x,y,z+a,h,w,m,t,14)
post(x,y,z+.374,.031,.461,bronze,n=14)
post(x,y,z+.406,.042,.461,bright,n=14)
cov(x,y-.448,z+.437,.144,.038,brass)
rosette(x,y-.503,z+.438,.089,milk)
orb((x-.169,y-.34,z+.678),.045,sunhit,1.883)
orb((x-.077,y-.371,z+.723),.024,sunhit,1.22)
line((x-.134,y-.104,z+.918),(x-.43,y-.194,z+.82),.017,brass)
line((x-.43,y-.194,z+.82),(x-.472,y-.194,z+.531),.017,brass)
orb((x-.472,y-.194,z+.478),.062,aqua,1.4)
done('01 · Sealed vermilion bottle',.006)
# Gold short sword on a walnut cradle. Its tip is offset from the figure's face.
group('41 · Display • malleable edge')
for x in [-.328,.329]:
    box(x,-1.117,1.839,.122,.208,.234,brass)
    box(x,-1.117,2.001,.122,.208,.134,walnut)
box(0,-1.109,1.787,.964,.404,.12,walnut)
done('Cradle',.019)
reset(tr(-.29,-1.304,1.796)@rot(0,.69,0))
for d in [-1,1]:
    cutxz([(0,.441),(.149*d,.483),(.144*d,1.346),(0,1.61)],-.109,bright if d<0 else brass,.123)
    cutxz([(.111*d,.631),(.163*d,.512),(.145*d,1.344),(0,1.61),(.109*d,1.322)],-.119,milk if d<0 else oak)
    cutxz([(0,.506),(.406*d,.576),(.442*d,.679),(.481*d,.512),(.402*d,.437),(0,.372)],-.16,brass,.225)
    cov(.39*d,-.183,.509,.053,.044,bright)
post(0,0,.053,.42,.084,walnut,n=10)
for i in range(4):post(0,0,.114+i*.073,.023,.088,bright)
orb((0,0,.046),.13,bright,.83)
cov(0,-.17,.472,.15,.053,bright)
cov(0,-.23,.472,.085,.029,red)
cutxz([(0,.627),(.024,.797),(0,1.418),(-.025,.797)],-.132,milk)
done('02 · Golden leaf blade',.007)
group('42 · Display • sea charm')
x=2.161
# Teardrop jewel, surrounded by an engraved copper solar ring.
reset(tr(x,-1.202,2.294))
for r,w,d,m in [(.451,.051,0,bronze),(.377,.018,-.05,bright),(.504,.016,.012,bright)]:
    loop([(r*sin(j*tau/32),d,r*cos(j*tau/32)) for j in range(32)],w,m)
for j in range(12):
    a=j*tau/12
    tf=rot(0,a,0)
    add([(0,-.069,.412),(.073,-.045,.508),(0,-.039,.652 if j%3==0 else .551),(-.073,-.045,.508)],[(0,1,2,3)],brass if j%2 else bright,tf)
    if j%3==0:orb((.468*sin(a),-.092,.468*cos(a)),.057,bright)
loop([(.104*sin(j*tau/16),.02,.679+.11*cos(j*tau/16)) for j in range(16)],.032,bronze)
for i in (-1,1):
    line((i*.178,.055,-.57),(i*.27,.069,-.204),.041,walnut)
    box(i*.195,.054,-.541,.216,.283,.059,bronze)
cyan=glow('Electric opal',(.029,.827,.946),1.8)
spark=glow('North glow',(.467,.983,1),2.6)
seq=[(0,.438),(.234,.094),(.243,-.063),(.16,-.242),(0,-.331),(-.16,-.242),(-.243,-.063),(-.234,.094)]
for i,(a,b) in enumerate(zip(seq,seq[1:]+seq[:1])):
    add([(a[0],-.08,a[1]),(b[0],-.08,b[1]),(-.041,-.327,-.076)],[(0,1,2)],[aqua,duck,aqua,cyan,aqua,cyan,spark,cyan][i])
    line((a[0],-.09,a[1]),(b[0],-.09,b[1]),.021,bright)
done('03 · Sea glass amulet')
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
scarf=glow('Blue scarf',(.002,.153,.155),1)
scarfhi=glow('Woven edge',(.034,.373,.323),1)
hat=glow('Straw hat',(.928,.498,.117),1)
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
    S.render.filepath=str(base/(name+'.png'))
    bpy.ops.render.render(write_still=True)
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(dev.type=='OPTIX' for dev in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for dev in prefs.devices:dev.use=dev.type=='OPTIX'
    S.cycles.device='GPU'
S.cycles.samples=5 if draft else 16
S.cycles.use_denoising=True
bpy.context.preferences.filepaths.save_version=0
compose('Stall',23,-6,720,596)
compose('Shop',10,0,1400,1100)
if not draft:
    for a in bpy.context.screen.areas:
        if a.type=='VIEW_3D':
            a.spaces.active.region_3d.view_perspective='CAMERA'
            a.spaces.active.overlay.show_overlays=False
            a.spaces.active.shading.color_type='MATERIAL'
    S.render.filepath='//Shop.png'
    bpy.ops.wm.save_as_mainfile(filepath=str(base/'Stall.blend'),compress=True)
    (base/'shop_layout.json').write_text(json.dumps(layout,ensure_ascii=False,indent=2),encoding='utf8')

