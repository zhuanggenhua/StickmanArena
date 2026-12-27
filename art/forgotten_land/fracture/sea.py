"""Paper Tide: shared assets, two cameras. Blender 4.4 --background --factory-startup -P sea.py"""
from pathlib import Path
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf-8-sig').split("include('world')")[0]
src=src.replace("root=Path(__file__).resolve().parent","root=base.parent")
exec(compile(src,'studio.py','exec'),globals())
from bpy_extras.object_utils import world_to_camera_view
for o in (main,detail,route):bpy.data.objects.remove(o,do_unlink=True)
random.seed(214)
S.name='遗忘之地 / 纸海尽头'
pitch=radians(12)
focal=20.5
target=focal*9/16*.2/cos(pitch)
battle=camera('01 演出 · Paper Tide',(0,-55,target+55*tan(pitch)),(0,0,target),39)
battle.data.type='ORTHO';battle.data.ortho_scale=focal
piece=camera('02 碎片 · Drifting theatre',(13,-54,33),(0,0,2.15),45)
piece.data.type='ORTHO'
S.camera=battle
S.render.image_settings.color_mode='RGBA'
S.view_settings.exposure=.13
light=next(o for o in S.objects if o.type=='LIGHT')
light.data.energy=4.3
light.data.color=(1,.57,.26)
light.data.angle=.12
sun((-3,-6,10),2.25,.35,(1,.863,.667))
sun((2,-7,2),.91,.41,(.634,.852,1))
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.185,.29,.425,1)
def paper(name,c):return stone(name,c,.8,0,False,.18)
ink=paper('Midnight',(.009,.026,.065))
navy=paper('Hokusai',(.011,.070,.117))
sea=paper('Marine',(.009,.182,.223))
teal=paper('Peacock',(.014,.348,.351))
jade=paper('Verdigris',(.067,.494,.418))
foam=paper('Sea glass',(.352,.812,.704))
cloud=paper('Vellum',(.95,.826,.627))
straw=paper('Rice paper',(.85,.512,.215))
vermilion=paper('Scarlet',(.797,.046,.008))
vermdeep=paper('Crimson',(.34,.018,.009))
timber=paper('Cedar',(.155,.046,.024))
hull=paper('Mahogany',(.296,.067,.029))
brass=stone('Gilt',(.869,.432,.074),.37,.57,False,.07)
oak=[paper('Maple %02d'%i,shade((.506,.257,.115),.72+.085*i)) for i in range(6)]
lantern=glow('Warm lamp',(1,.393,.058),5.2)
def cut(pts,y,m,t=.069):
    # Solid upright sheets, winding oriented to viewer.
    if sum((b[0]-a[0])*(a[1]+b[1]) for a,b in zip(pts,pts[1:]+pts[:1]))>0:pts=pts[::-1]
    n=len(pts)
    add([(x,dy,z) for dy in (y,y+t) for x,z in pts],[tuple(range(n)),tuple(range(n*2-1,n-1,-1))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)],m)
def ribbon(seq,w,m):
    for a,b in zip(seq,seq[1:]):pole(a,b,w,m,n=6)
def oval(x,y,z,r,h,m,n=24):
    cut([(x+r*cos(j*tau/n),z+h*sin(j*tau/n)) for j in range(n)],y,m,.025)
def shadowless(o):
    o.visible_shadow=False;o.visible_diffuse=False;o.visible_glossy=False
# Distant print: gradient, gilded sun, thin bank of horizontal paper clouds.
bg=group('10 · Sunset cyclorama (studio camera only)')
sky=startmat('Dusk gradient',(1,.45,.19))
geo=node('ShaderNodeNewGeometry',-750,100)
sep=node('ShaderNodeSeparateXYZ',-550,100);bind(sep.inputs[0],geo.outputs[0])
f=mapn(sep.outputs[2],-4.6,3.8,0,1,-350,110)
col=mix(f,(3.13,1.31,.396,1),(.774,.087,.051,1),-70,100)
em=node('ShaderNodeEmission',330,50);bind(em.inputs[0],col);bind(out.inputs[0],em.outputs[0])
cut([(-25,-23),(25,-23),(25,16),(-25,16)],27,sky)
shadowless(done('Copper sky'))
golden=glow('Sun disc',(1,.692,.286),6.4)
apricot=glow('Sun halo',(1,.389,.097),3.1)
skyline=glow('Cloudbank',(1,.473,.175),1.86)
for r,y,ma in [(2.13,25.4,apricot),(2.01,25.15,golden)]:
    oval(2.65,y,4.36-y*tan(pitch),r,r/cos(pitch),ma,96)
shadowless(done('Sinking sun'))
for i in range(27):
    x=R(-11.5,12);z=R(2.8,8.5);w=R(.64,4.2);h=R(.022,.145)
    cut([(x-w,z),(x-.25*w,z+h),(x+w,z+h*.12),(x+.45*w,z-.17*h)],23-z*.05,skyline,.014)
shadowless(done('Narrow clouds'))
for i in range(13):
    x=R(-2.47,8.45);z=R(4.89,7.82);w=R(.21,.58)
    cut([(x-w*.55,z+w*.16),(x-w*.19,z+w*.18),(x,z+w*.035),(x+w*.19,z+w*.22),(x+w*.59,z+w*.17),(x+w*.21,z+w*.135),(x,z-w*.064),(x-.25*w,z+w*.098)],18,ink,.02)
done('Origami terns')
# Receding ocean, sliced into silhouettes and gilded horizontal reflections.
for i,ma in enumerate([sea,jade,teal,sea,foam,teal,jade,sea,navy]):
    y=17-i*.87;z=2.69-.267*i-y*tan(pitch)
    pts=[(-18+j*.48,z+R(-.034,.068)*(i+1)*.46) for j in range(76)]
    cut(pts+[(18,-8),(-18,-8)],y,ma)
    for k in range(7):
        x=R(.7,4.7);w=R(.14,1.21)
        box(x,y-.086,z-R(.05,.22),w,.04,.042,apricot)
shadowless(done('Gilded wake'))
# Waves are folded standing strips of cut paper. The curved tip rolls inward.
mainpiece=group('20 · Crest and foam')
wave=[(0,.095),(.12,.138),(.243,.213),(.345,.36),(.421,.575),(.485,.777),(.567,.922),(.669,1),(.767,.991),(.862,.934),(.944,.798),(.984,.68),(.877,.762),(.828,.718),(.874,.623),(.778,.697),(.681,.658),(.621,.525),(.629,.368),(.698,.268),(.805,.173),(.925,.127),(1,.078),(1.063,-.21),(.42,-.241),(.135,-.202)]
def crest(x,y,z,dx,dz,mat,mid,edge,lips=True):
    def T(p,u=0,v=0):return (x+dx*(p[0]+u),z+dz*(p[1]+v))
    cut([T(p) for p in wave],y,mat,.15)
    cut([T(p) for p in [(.042,.054),(.29,.183),(.397,.331),(.512,.718),(.611,.824),(.704,.853),(.595,.752),(.547,.643),(.511,.416),(.531,.263),(.581,.139),(.74,.011),(.387,-.10)]],y-.086,mid)
    cut([T(p) for p in [(.232,.059),(.359,.18),(.42,.302),(.491,.493),(.464,.296),(.473,.195),(.531,.051),(.676,-.035)]],y-.164,edge)
    if lips:
        cut([T(p) for p in wave[4:15]+[(.758,.801),(.697,.756),(.724,.855),(.637,.826),(.569,.729),(.568,.825)]],y-.21,foam)
        cut([T(p) for p in wave[5:12]+[(.797,.843),(.798,.917),(.747,.844),(.734,.942),(.663,.912),(.611,.931),(.57,.859)]],y-.29,cloud)
        for j in range(10):
            t=R(.83,1.167);h=R(.71,1.132)-.73*(t-.83)
            r=R(.009,.027)
            u,v=T((t,h))
            cut([(u-abs(dx)*r*.44,v),(u,v+dz*r*1.33),(u+abs(dx)*r*.55,v),(u,v-dz*r)],y-.24,pick([cloud,foam]))
    done('Breaking wave',.011)
crest(12.1,5.1,-1.36,-8.24,5.87,sea,teal,jade)
crest(12.21,4.3,-1.95,-6.4,4.78,navy,sea,teal)
crest(-12.3,4.45,-1.86,7.48,5.49,sea,jade,teal)
crest(-12.37,3.71,-1.72,5.04,4.18,navy,sea,jade)
# Hull: broad angular module with a gilded chine, an unbroken central walkable deck.
group('30 · Splintered brig')
for r in range(6):
    y=-3.45+.027*r
    w=10.36-.57*r
    z=-.19-.43*r
    cut([(-w,z+.37),(-w*.56,z+.135),(w*.52,z+.135),(w,z+.67),(w*.914,z-.39),(w*.4,z-.45),(-w*.7,z-.42)],y,[ink,hull,timber,hull,navy,ink][r],6.93-.05*r)
for y in [-3.56,3.25]:
    cut([(-11.4,1.02),(-8.01,.11),(-6.1,-.08),(6.86,-.08),(9.8,.58),(11.73,1.62),(10.64,-.16),(7.58,-1.12),(-6.5,-1.12),(-10.27,-.5)],y,navy,.18)
    for drop,ma in [(0,brass),(.17,vermilion),(.61,brass)]:
        path=[(-11.41,1.018),(-8.0,.124),(-6.1,-.065),(6.86,-.065),(9.8,.59),(11.73,1.62)]
        cut([(x,z-drop) for x,z in path]+[(x,z-drop-.085) for x,z in path[::-1]],y-.08-drop*.033,ma,.05)
for i in range(-6,7):
    x=i*1.23;z=-.43
    oval(x,-3.66,z,.159,.159,brass,12)
    oval(x,-3.695,z,.125,.125,ink,12)
    oval(x,-3.73,z,.082,.082,lantern,12)
done('Indigo hull and gilded gunwale',.015)
for j in range(15):
    y=-3.15+j*.45
    start=-10.08+abs(y)*.16;end=-start
    while start<end-.1:
        stop=min(end,start+R(2.05,4.2))
        if end-stop<1:stop=end
        box((start+stop)*.5,y,-.097,stop-start-.017,.436,.194,pick(oak))
        for a in [start+.112,stop-.112]:
            pole((a,y,.001),(a,y,.012),.028,timber,n=6)
        start=stop
for side in [-1,1]:
    box(0,side*2.91,.014,16.92,.052,.036,brass)
done('Planked stage',.015)
for i in range(16):
    a=i*tau/16
    r=1.83 if i%4==0 else 1.28 if i%2==0 else .815
    q=rot(0,0,a)
    prism([(.13,0),(.54,-.162),(r,0)],.005,.017,brass,q)
    prism([(.13,0),(r,0),(.54,.162)],.005,.017,timber,q)
for i in range(64):
    xx=i*tau/64
    box(0,0,0,.074 if i%4 else .151,.029,.018,brass,rot(0,0,xx)@tr(1.48,0,.015))
done('Compass rose')
group('40 · Rigging')
def rope(a,b,amount,w=.022,material=timber):
    ribbon([tuple(V(a).lerp(V(b),i/14)-V((0,0,amount*sin(pi*i/14)))) for i in range(15)],w,material)
pole((-6.43,2.19,-.14),(-6.43,2.19,8.04),.206,timber,.104,10)
for z in [.24,.54,1.68,3.78,6.66,7.45]:
    pole((-6.43,2.19,z),(-6.43,2.19,z+.12),.241 if z<2 else .18,brass,n=10)
pole((-8.46,2.14,2.52),(-1.03,2.14,2.14),.071,timber)
rope((-6.43,2.19,7.42),(-10.28,.11,.45),.94)
rope((-6.43,2.19,7.42),(-.99,2.15,2.16),.33,.02)
rope((-6.43,2.19,7.42),(8.68,2.98,1.33),1.18,.015)
rope((-6.43,2.19,6.68),(-9.47,2.9,.36),.21)
done('Raked mast')
# Faceted, tensioned sails.
def folded(a,b,c,d,ma,mb):
    add([a,b,c,d],[(0,1,2)],ma)
    add([a,b,c,d],[(0,2,3)],mb)
folded((-6.23,2.1,7.19),(-1.23,2.1,2.23),(-4.94,1.36,2.39),(-6.21,2.08,2.51),cloud,straw)
folded((-6.66,2.11,6.52),(-6.67,2.03,2.55),(-7.74,1.43,2.66),(-9.28,2.04,1.95),cloud,straw)
cut([(-6.44,7.91),(-5.25,8.19),(-3.84,7.698),(-4.36,7.62),(-3.92,7.28),(-5.36,7.55),(-6.44,7.33)],2.14,vermilion)
cut([(-6.57,7.38),(-7.33,7.26),(-8.32,6.71),(-7.24,6.99),(-6.57,7.11)],2.01,vermdeep)
for z in [0,.115]:
    ribbon([(-6.21,2.0,2.59+z),(-4.94,1.31,2.48+z),(-1.48,2.012,2.32+z)],.043,vermilion if z==0 else brass)
done('Two sails')
group('45 · Lanterns')
for side in (-1,1):
    for x,y in [(8.18,2.8),(8.62,-2.83),(9.01,.1)]:
        pole((side*x,y,0),(side*x,y,1.07),.152,timber,n=8)
        pole((side*x,y,1.07),(side*x,y,1.16),.178,brass,n=8)
    box(side*8.27,.26,.43,1.17,1.29,.91,hull)
    for p in [-1,1]:box(side*8.27+p*.47,.26,.43,.109,1.33,.962,brass)
    pole((side*8.54,2.34,0),(side*8.54,2.34,2.86),.092,timber,n=8)
    box(side*8.19,2.34,2.68,1.17,.14,.163,brass)
    pole((side*7.96,2.34,1.72),(side*7.96,2.34,2.65),.018,timber,n=5)
    for z,r,m,h in [(1.46,.27,navy,.1),(1.56,.22,lantern,.49),(2.05,.279,navy,.11),(2.16,.15,brass,.12)]:
        pole((side*7.96,2.34,z),(side*7.96,2.34,z+h),r,m,n=8)
    rope((side*8.18,2.8,1.01),(side*8.62,-2.83,1.01),.32,.051)
done('Cranes and lamps',.013)
group('50 · Paper breakers')
crest(-12.32,-3.81,-2.91,6.82,3.98,navy,teal,sea)
crest(12.34,-4.14,-2.73,-6.17,3.71,sea,jade,teal)
crest(9.52,-4.77,-3.07,-8.23,2.46,navy,teal,jade)
crest(-9,-4.94,-3.18,9.94,2.38,sea,teal,jade)
crest(-4.52,-5.31,-3.55,10.33,1.76,navy,sea,teal,False)
bpy.context.view_layer.update()
for o in S.objects:
    if o.type=='MESH':assert not o.data.validate(),o.name
for side in (-1,1):
    u,v,d=world_to_camera_view(S,battle,V((side*focal*.17,0,0)))
    print('FEET',u*1920,(1-v)*1080,flush=True)
    assert abs((1-v)*1080-756)<.02
def fit():
    inverse=piece.matrix_world.inverted()
    p=[inverse@o.matrix_world@v.co for o in S.objects if o.type=='MESH' and o not in list(bg.objects) for v in o.data.vertices]
    x0,x1=min(k.x for k in p),max(k.x for k in p)
    y0,y1=min(k.y for k in p),max(k.y for k in p)
    print('Piece extents',x0,x1,y0,y1)
    piece.data.ortho_scale=1.066*max(x1-x0,(y1-y0)*900/640)
    piece.location+=piece.matrix_world.to_3x3()@V(((x0+x1)*.5,(y0+y1)*.5,0))
fit()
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
S.cycles.samples=4 if draft else 18
S.render.resolution_percentage=55 if draft else 100
S.render.filepath='//Sea.png'
if not draft:
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(base/'Sea.blend'),compress=True)
S.render.filepath=str(base/('SeaDraft.png' if draft else 'Sea.png'))
bpy.ops.render.render(write_still=True)
S.render.resolution_percentage=100
S.render.resolution_x=900;S.render.resolution_y=640
S.render.film_transparent=True
S.camera=piece
bg.hide_render=True
S.view_settings.exposure=.52
S.render.filepath=str(base/('SeaDraft-piece.png' if draft else 'Sea-piece.png'))
bpy.ops.render.render(write_still=True)
