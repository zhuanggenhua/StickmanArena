"""Blender 4.4 • The voyage of the last chart. Act III / choices before boarding."""
from pathlib import Path
import json
src_path=Path(__file__).resolve().parent/'sea.py'
exec(compile(src_path.read_text('utf8').split('for a in bpy.context.screen.areas:')[0],str(src_path),'exec'),globals())
for o in list(bg.objects): bpy.data.objects.remove(o,do_unlink=True)
for o in (battle,piece):bpy.data.objects.remove(o,do_unlink=True)
S.name='纸海尽头 / 最后一页海图'
pitch=radians(32)
k=22
def XY(x,y,z=0):return ((x-960)/k,((540-y)/k-z*cos(pitch))/sin(pitch))
def P(x,y,z=0):return V((*XY(x,y,z),z))
def post(x,y,z,h,r,m,r2=None,n=10):pole((x,y,z),(x,y,z+h),r,m,r if r2==None else r2,n)
def ico(a,b,r,m):pole(a,b,r,m,n=6)
start=(148,547);finish=(1655,580)
# Retain the stage hero's actual ship, re-rigged for the long shot.
for o in list(S.objects):
    if o.type=='MESH':
        if o.name=='Two sails':
            for j,t in enumerate(o.data.materials):
                if t==cloud:o.data.materials[j]=vermilion
                if t==straw:o.data.materials[j]=vermdeep
        o.location+=P(*finish)
cam=camera('航向 · Unfurl the final page',(0,-99,99*tan(pitch)),(0,0,0),40)
cam.data.type='ORTHO';cam.data.ortho_scale=1920/k;cam.data.clip_end=500
S.camera=cam
S.view_settings.exposure=.08
random.seed(1213)
group('55 · Brigantine • broadside')
reset(tr(*P(*finish)))
for x,y,t,w in [(1.34,2.48,13.9,5.95),(7.78,2.18,8.91,3.25)]:
    post(x,y,0,t,.156,timber,.078)
    for h in [.52,.89,1]:
        post(x,y,h*t,.13,.19,brass)
    for j in range(6):
        low=t*(.27+j*.103)
        hi=low+t*.1017
        a=w*(1-(j/7)**2*.79)
        b=w*(1-((j+1)/7)**2*.79)
        v=[(x-a,y,low+.29),(x-a*.37,y-1.08,low-.22),(x+a*.43,y-.89,low),(x+a*.77,y,low+.55)]
        u=[(x-b,y,hi+.29),(x-b*.37,y-1.08,hi-.22),(x+b*.43,y-.89,hi),(x+b*.77,y,hi+.55)]
        for i in range(3):
            folded(v[i],v[i+1],u[i+1],u[i],[vermdeep,vermilion,vermilion][i],[vermdeep,vermilion,vermdeep][i])
        ribbon(v,.038,brass)
    rope((x,y,t-.7),(x-5.68,1.82,.14),.51,.041)
    rope((x,y,t-.63),(x+2.94,1.79,.24),.4,.041)
    cut([(x,t),(x+.88,t+.34),(x+2.54,t-.19),(x+4.81,t+.06),(x+3.66,t-.45),(x+4.24,t-.74),(x+1.72,t-.9),(x+.8,t-.42),(x,t-.58)],y-.04,vermilion)
done('Tensioned vermilion sails and gilded spars')
group('60 · A copper dawn')
# Screen-plane layered paper sky. Cutouts in front of it do not cast on the horizon.
def bgpoint(u,v,y):return ((u-960)/k,((540-v)/k-y*sin(pitch))/cos(pitch))
def silhouette(seq,y,m):
    cut([bgpoint(x,v,y) for x,v in seq],y,m,.032)
def patch(seq,z,m):
    prism([XY(x,y,z) for x,y in seq],z-.06,z,m)
rose=glow('Cloud plum',(.79,.193,.084),1)
fawn=glow('Glare',(.998,.52,.141),1.35)
strawGold=glow('Bright sunlight',(1,.628,.266),3.06)
sky2=startmat('Apricot wash',(1,.45,.19))
geo=node('ShaderNodeNewGeometry',-750,100)
sep=node('ShaderNodeSeparateXYZ',-550,100);bind(sep.inputs[0],geo.outputs[0])
f=mapn(sep.outputs[2],bgpoint(0,213,61)[1],bgpoint(0,-30,61)[1],0,1,-350,110)
col=mix(f,(3.13,1.59,.582,1),(.808,.099,.046,1),-70,100)
em=node('ShaderNodeEmission',330,50);bind(em.inputs[0],col);bind(out.inputs[0],em.outputs[0])
silhouette([(-12,-8),(1940,-8),(1940,355),(-12,355)],61,sky2)
for w,y,m in [(175,59,apricot),(158,58,golden)]:
    x,z=bgpoint(1080,149,y)
    oval(x,y,z,w/k,w/k/cos(pitch),m,98)
for i in range(35):
    x=R(0,1920);u=R(-14,201);w=R(13,213);h=R(2,13)
    silhouette([(x-w,u),(x,u-h),(x+w,u),(x+.1*w,u+.24*h)],57-i*.008,pick([apricot,skyline,fawn]))
for i in range(3):
    m=glow('Distant shore %d'%i,[(.756,.259,.132),(.351,.169,.137),(.091,.121,.136)][i],1.1)
    for side in [0,1]:
        mountainPts=[(x if side==0 else 1920-x,187+i*8-(R(54,145)-i*19)*(1-x/960)) for x in range(-66,840-i*65,74)]
        mountainPts.extend([(935 if side==0 else 1220,219),(935 if side==0 else 1220,278),(-65 if side==0 else 1990,278)])
        silhouette(mountainPts,56-i,m)
for i in range(17):
    x=R(660,1490);v=R(28,161);w=R(5,23)
    silhouette([(x-w,v-w*.24),(x-w*.36,v-w*.19),(x,v),(x+w*.42,v-.41*w),(x+w,v-.36*w),(x+.48*w,v-.201*w),(x,v+.14*w),(x-.4*w,v-.06*w)],51,ink)
shadowless(done('Wings over the copper disc'))
group('62 · Hand-cut ocean')
ripple=[paper('Marine shade %02d'%i,shade((.008,.174,.207),.37+.083*i)) for i in range(13)]
for j in range(37):
    y=203+j*26
    level=-8.18+j*.093
    pts=[(-42+i*44,y+R(-.38,.38)*(10+j)) for i in range(47)]
    patch(pts+[(2005,y+100),(-42,y+100)],level,pick(ripple[max(0,8-j//2):max(5,13-j//3)]))
    for i in range(14):
        x=R(-9,1938);w=R(9,140);u=y+R(1,27)
        patch([(x,u),(x+w*.46,u-1),(x+w,u),(x+w*.32,u+R(.91,3.7))],level+.013,pick([navy,sea,teal,foam]))
    if y<550:
        for i in range(8):
            x=1080+R(-124,124);w=R(11,153);u=y+R(1,24)
            patch([(x-w*.56,u),(x,u-1),(x+w*.44,u),(x+w*.22,u+R(1,4.3))],level+.018,pick([strawGold,golden,straw,brass]))
done('Descending cutaways')
# Layered rollers, with separate strands and whitecaps.
def wavelet(u,v,w,h,m,n,q,z=-4.9):
    x,y=XY(u,v,z)
    crest(x,y,z,w/k,h/k/cos(pitch),m,n,q)
    for i in range(12):
        t=R(.21,.82);sz=R(1.4,4.3)/k
        orb((x+w*t/k,y-.49,z+h/cos(pitch)/k*(t-.28+R(.09,.18))),sz,pick([cloud,foam]),1.4,5)
    done('Drifting salt flecks')
for u,v,w,h in [(-307,420,776,392),(-164,469,458,261),(2030,312,-521,278),(2067,432,-469,264),(661,238,209,76),(1448,286,-249,105),(-195,879,365,280),(2050,851,-237,291)]:
    wavelet(u,v,w,h,sea,teal,jade)
for u,v,w,h in [(-121,488,282,237),(1956,469,-284,213),(-134,1050,516,288),(2159,1150,-954,425),(1576,1179,-735,294),(974,1245,-530,239),(2048,1114,-524,283),(1209,995,298,129)]:
    wavelet(u,v,w,h,navy,sea,teal,-3.3)
# Breaking curl in the gap between paths.
wavelet(286,656,431,192,sea,teal,jade)
wavelet(312,672,305,129,navy,sea,jade)
wavelet(943,624,-252,111,navy,teal,sea)
group('70 · The voyage on the chart')
upper=[start,(252,533),(344,476),(433,386),(553,340),(654,347),(761,363),(849,409),(947,466),(1050,492),(1186,518),(1293,533),(1392,548),(1472,576),finish]
lower=[start,(252,533),(278,629),(349,729),(432,787),(535,814),(672,818),(761,799),(846,749),(913,693),(1028,641),(1092,576),(1186,518),(1293,533),(1392,548),(1472,576),finish]
params=dict(upper=upper,lower=lower,stops=[[5],[4,9]],labels=[[[685,444]],[[472,910],[943,817]]],commonIndex=[10,12],commonLabel=[1270,615],goalLabel=[1660,738])
sheet=paper('Ivory chart',(.76,.562,.331))
ochre=paper('Contour',(.465,.197,.053))
soft=paper('Fold',(.681,.388,.17))
def path(seq,widths,zs):
    # Widths in scene units, tangential cross sections. Z varies to catch the light.
    bands=[]
    for i,((u,v),w,z) in enumerate(zip(seq,widths,zs)):
        a=P(*seq[max(0,i-1)]); b=P(*seq[min(len(seq)-1,i+1)])
        offset=V((a.y-b.y,b.x-a.x,0)).normalized()*.5*w
        c=P(u,v,z)
        bands.append([c+q*offset for q in (-1,-.92,-.862,0,.862,.92,1)])
    for i,(a,b) in enumerate(zip(bands,bands[1:])):
        for j,mat in enumerate([sheet,ochre,sheet,sheet,ochre,sheet]):
            if j in (2,3) and i%3==1:mat=cloud
            f=[a[j],b[j],b[j+1],a[j+1]]
            add(f,[(0,1,2),(0,2,3)],mat)
        for j in [0,6]:
            p,q=a[j],b[j]
            add([p,q,q-V((0,0,.208)),p-V((0,0,.208))],[(0,1,2,3)],soft)
        for j in range(1,8):
            for r,s in [(0,1),(6,5)]:
                e=a[r].lerp(b[r],j/8)
                f=a[s].lerp(b[s],j/8)
                z=V((0,0,.012))
                ico(e+z,e.lerp(f,.83 if j%2==0 else .47)+z,.016,timber)
        if i and i < len(seq)-2:
            for j in (1,2,3,4):
                u=j/5
                p=a[2].lerp(b[2],u);q=a[4].lerp(b[4],u)
                for side in (0,1):
                    v0=p.lerp(q, .002 if not side else .75);v1=p.lerp(q,.28 if not side else .995)
                    ico(v0+V((0,0,.026)),v1+V((0,0,.026)),.009,soft)
            for band in (2,4):
                depth=R(.11,.29)
                a0=a[band].lerp(a[3],depth);b0=b[band].lerp(b[3],depth)
                ico(a0+V((0,0,.018)),b0+V((0,0,.018)),.011,ochre)
        if i%4==2:
            p=a[2].lerp(a[3],.32).lerp(b[2].lerp(b[3],.32),.4)+V((0,0,.024))
            for j in range(8):
                phi=j*tau/8
                arm=.51 if j%2==0 else .26
                add([p,p+V((.11*cos(phi+.87),.11*sin(phi+.87),.001)),p+V((arm*cos(phi),arm*sin(phi),.001))],[(0,1,2)],ochre)
    done('The shifting parchment')
path([(29,567)]+upper,[11,11,9,6,7,8,8,7,5,5,5.4,8,8,5,4,3],[-.27,0,.12,.81,-.66,.26,0,-.13,.73,.05,-.53,0,.25,-.12,.12,-.02])
path(lower[1:13],[8.6,5.1,5.8,7,7,5,5.4,6,8,6,6,7],[.088,.69,-.76,0,-.1,.8,.14,-.36,0,-.13,-.55,-.067])
# Rolled parchment at the starting end, loose sheets at the harbours.
x,y=XY(54,560)
pole((x,y-5.71,.89),(x,y+5.71,.89),1.06,cloud,n=20)
for i in range(4):pole((x,y-5.74-.02*i,.89),(x,y-5.7,.89),1.03-.223*i,ochre if i%2==0 else sheet,n=20)
for r,m in [(4.09,ochre),(3.94,sheet)]:
    post(*XY(165,548),.19,.014+(4.09-r)*.16,r,m,n=48)
for i in range(16):
    a=i*tau/16
    r=3.68 if i%4==0 else 2.89 if i%2==0 else 1.71
    for f,m in [(-1,ochre),(1,brass)]:
        prism([(0,0),(.84,.38*f),(r,0)],.239,.261,m,tr(*P(166,548))@rot(0,0,a))
done('Compass at the rolled edge')
def mooring(x,y,r,h):
    # Each paper landmark opens out from folded chart corners.
    c=P(x,y)
    for j,m in [(0,soft),(1,sheet)]:
        t=.26+.15*j
        v=[(-r,-h*.1),(-r*.74,-h*.84),(-r*.23,-h),(.78*r,-h*.68),(r,.53*h),(.19*r,h),(-.68*r,.69*h)]
        prism(v,t-.21,t,m,tr(c.x,c.y,0)@rot(0,0,.13*j-.12))
        for a,b in zip(v,v[1:]+v[:1]):
            if j==0:
                q=[V((c.x+p[0],c.y+p[1],t-.18)) for p in (a,b)]
                add(q+[c+V(((a[0]+b[0])*.31,(a[1]+b[1])*.31,R(-4.8,-2.05)))],[(0,1,2)],pick([ochre,soft,straw]))
    done('Fold-out promontory')
for x,y,w,h in [(689,336,5.6,5.6),(471,768,4.37,4.89),(971,684,5.92,5.36),(1262,507,6.29,6.32)]:
    mooring(x,y,w,h)
group('80 · Landmarks')
x,y=XY(700,333)
for z,h,w,r,m in [(0,.5,2.39,2.23,navy),(.5,.28,2.17,2.12,brass),(.78,1.79,1.98,1.67,cloud),(2.57,1.38,1.67,1.42,vermilion),(3.95,1.57,1.42,1.08,cloud),(5.52,.42,1.87,1.87,navy),(5.94,.21,1.92,1.92,brass),(6.15,1.83,1.26,1.26,lantern),(7.98,.32,1.54,1.54,navy),(8.3,1.36,1.86,.05,vermilion),(9.67,.6,.088,.087,brass)]:
    post(x,y,z,h,w,m,r,12)
for i in range(6):
    a=i*tau/6
    post(x+1.32*cos(a),y+1.32*sin(a),6.14,1.8,.081,navy)
box(x,y-1.89,1.49,.89,.213,1.74,navy)
oval(x,y-1.441,4.65,.36,.38,navy)
oval(x,y-1.479,4.65,.2,.23,lantern)
done('Lighthouse')
x,y=XY(1271,485)
for side in [-1,1]:
    post(x+side*3.52,y,0,6.47,.201,timber)
    post(x+side*3.52,y,6.46,.32,.264,brass,.01)
box(x,y-1.29,1.03,7.12,1.95,2.06,hull)
box(x,y-1.29,2.05,7.73,2.13,.26,oak[3])
for j in range(9):
    a=x+(j-4)*.93
    m=straw if j in [1,4,7] else vermilion
    for d in [-1,1]:
        box(0,0,0,.94,3.31,.13,m,tr(a,y+1.286*d,6.14)@rot(.645*-d,0,0))
    box(a,y-2.56,4.88,.921,.151,.83,m)
    oval(a,y-2.64,4.52,.454,.39,m)
    post(a,y-1.57,2.19,R(.32,.81),.371,pick([jade,brass,straw,vermilion]))
post(x-3.71,y-2.63,3,1.13,.422,lantern)
done('Red striped awning',.025)
x,y=XY(490,774)
glass=paper('Bottle',(.008,.671,.318))
for z,h,w,r,m in [(0,.5,1.76,2,teal),(.5,4.22,2,2,glass),(4.72,1.48,2,.92,glass),(6.2,1.13,.92,.92,glass),(7.33,.48,1.17,1.17,jade),(7.81,.77,.76,.878,oak[4])]:
    post(x,y,z,h,w,m,r,12)
for z,h,w,m in [(1.33,2.59,2.027,cloud),(1.63,.2,2.055,vermilion),(6.56,.25,1,brass)]:
    post(x,y,z,h,w,m,w,12)
oval(x,y-2.051,2.53,.649,.666,vermdeep)
oval(x-.86,y-1.905,4.3,.135,.79,cloud)
oval(x-.61,y-1.69,5.21,.135,.175,cloud)
done('Message in a bottle')
x,y=XY(982,685)
for i in [-1,1]:
    box(x+3.39*i,y,2.44,.52,.68,4.88,hull)
    box(x+3.39*i,y,4.87,.61,.75,.41,brass)
    box(x+3.39*i,y,.24,.95,3.07,.48,timber)
for z in [1.11,3.81]:
    box(x,y,z,8.23,.59,.52,timber)
for i in [-1,0,1]:
    a=x+i*2.44
    h=8.61-abs(i)*1.3
    post(a,y-.59,0,2.71,.202,vermdeep)
    box(a,y-.59,2.41,2.16,.53,.47,brass)
    for j,m in [(-1,foam),(1,cloud)]:
        cut([(a,2.63),(a+.69*j,2.63),(a+.69*j,h-1.51),(a,h)],y-.799,m,.305)
    oval(a,y-.927,2.41,.278,.319,vermilion)
done('Sword rack')
group('85 · Tiny drift')
def skiff(u,v,s,heading):
    reset(tr(*P(u,v,-4.5))@rot(0,0,heading)@scale(s))
    for side in (-1,1):
        folded((-2.1,0,1.36),(-.87,side*.52,0),(.87,side*.52,0),(2.1,0,1.36),cloud,straw)
        add([(-.87,side*.51,.26),(0,0,1.73),(.87,side*.51,.26)],[(0,1,2)],pick([sheet,straw]))
    done('Paper skiff')
skiff(1159,792,.94,.26);skiff(1371,748,.59,-.41)
skiff(505,248,.51,.05)

bpy.context.view_layer.update()
for P in upper+lower:
    u,v,_=world_to_camera_view(S,cam,V((*XY(*P),0)))
    print('FEET',u*1920,(1-v)*1080,flush=True)
    assert abs(u*1920-P[0])+abs((1-v)*1080-P[1])<.01
for a in bpy.context.screen.areas:
    if a.type=='VIEW_3D':
        a.spaces.active.region_3d.view_perspective='CAMERA'
        a.spaces.active.overlay.show_overlays=False
        a.spaces.active.shading.color_type='MATERIAL'
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for d in prefs.devices:d.use=d.type=='OPTIX'
    S.cycles.device='GPU'

draft='draft' in sys.argv
S.cycles.samples=4 if draft else 10
S.render.resolution_percentage=58 if draft else 100
S.render.filepath='//Sea-route.png'
bpy.context.preferences.filepaths.save_version=0
(base/'sea_path.json').write_text(json.dumps(params,ensure_ascii=False,indent=2),encoding='utf8')
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(base/'Sea-route.blend'),compress=True)
S.render.filepath=str(base/'Sea-route.png')
bpy.ops.render.render(write_still=True)

