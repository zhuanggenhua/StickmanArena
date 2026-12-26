"""Arena of the Unremembered, an empty stage and its miniature, Blender 4.4."""
from pathlib import Path
from mathutils import Matrix
import sys
from bpy_extras.object_utils import world_to_camera_view
folder = Path(__file__).resolve().parent
shared = folder.parent/'studio.py'
sys.path.insert(0,str(folder.parent))
exec(compile(shared.read_text(encoding='utf-8-sig').partition("include('world')")[0],'studio.py','exec'),globals())
for o in (main,detail,route):bpy.data.objects.remove(o,do_unlink=True)
S.name='无人的角斗场  /  暮光'
random.seed(220)
cam=camera('From the sand',(0,-25,8),(0,0,8-25*tan(radians(11))),35)
tiny=camera('Drifting fragment',(9,-53,27.5),(0,0,0),50)
tiny.data.type='ORTHO'
S.camera=cam
S.view_settings.exposure=.13
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.415,.268,.265,1)
for o in S.objects:
    if o.type=='LIGHT':
        o.rotation_euler=(-V((2,15,5.6))).to_track_quat('-Z','Y').to_euler()
        o.data.energy=10.4;o.data.color=(1,.602,.217);o.data.angle=.068
sun((-6,-4,8),1.47,.3,(1,.83,.65))
def matter(name,c,grain=.85):
    return stone(name,c,fog=False,grain=grain)
dark=matter('Molten basalt',(.102,.062,.081))
umber=matter('Violet brown',(.203,.108,.085))
brick=matter('Terracotta',(.41,.174,.085))
rock=matter('Roman tuff',(.429,.288,.221))
loam=matter('Aged sandstone',(.63,.407,.226))
ivory=matter('Ivory',(.806,.623,.39))
sand=matter('Honey dunes',(.68,.417,.178),1.8)
rust=matter('Scuffed ring',(.361,.169,.066))
vermilion=matter('Scarlet silk',(.669,.008,.009),.22)
wine=matter('Inner silk',(.284,.002,.008),.3)
brass=stone('Glinting brass',(.883,.445,.113),.3,.57,False,.35)
flame=glow('Blaze',(1,.32,.031),6)
ember=glow('Embers',(1,.13,.026),2)
sunlit=glow('Golden leaf',(1,.606,.107),1.14)
# Radial construction: all grid stations begin at the foot of the bowl.
def xy(a,r):return (r*cos(a),r*sin(a))
def wedge(a,b,r,R,z,Z,ma):
    prism([xy(a,r),xy(a,R),xy(b,R),xy(b,r)],z,Z,ma)
def arc(a,b,r,R,z,Z,ma,n):
    for i in range(n):wedge(a+(b-a)*i/n,a+(b-a)*(i+1)/n,r,R,z,Z,ma)
group('10  |  The suspended fault')
# Facets taper inward below the broken apron.
sectors=56
for i in range(sectors):
    a=tau*i/sectors;b=a+tau/sectors
    k=1 if sin((a+b)*.5)>-.28 else 0
    r=R(16.94,17.59) if k else R(12.15,13.45)
    wedge(a,b,.06,r,-1.11,-.11,pick([umber,brick,rock]))
    wedge(a,b,r-.71,r+.18,-1.03,-.69,pick([loam,rock,umber]))
    for j in range(3):
        side=r-j*2.27;u=(a+b)*.5
        h=R(1.24,2.7)+j*1.07
        p=xy(u,side-1.07)
        q=xy(u+.025,side-h*.39)
        pole((*p,-.68),(*q,-h-1.1),1.47,pick([dark,umber,rock]),R(.52,1.09),5)
for i in range(56):
    t=R(0,tau);x,y=xy(t,R(12.5,18.55))
    chip(x,y,R(-2.5,-.53),R(.07,.82),pick([brick,umber,rock]))
pole((0,0,-.7),(0,0,-6.7),11.42,dark,3.8,16)
done('Sundered strata',.023)
group('20  |  Orchestral sand')
pole((0,0,-.37),(0,0,0),12.3,sand,n=144)
for r,w,ma in [(8.97,.045,rust),(9.14,.17,rust),(9.49,.045,loam),(10.63,.062,ivory),(3.37,.046,loam),(3.56,.076,rust),(3.75,.037,ivory)]:
    arc(0,tau,r,r+w,.001,.009,ma,122)
for i in range(40):
    a=i*tau/40
    prism([xy(a,8.30 if i%5==0 else 8.69),xy(a-.016,8.85),xy(a+.016,8.85)],.003,.012,rust)
for i in range(12):
    a=i*tau/12
    prism([xy(a,.79),xy(a-.135,1.37),xy(a,3.09 if i%3==0 else 2.12),xy(a+.135,1.37)],.004,.012,loam)
for i in range(310):
    t=R(0,tau);x,y=xy(t,R(6.33,11.61))
    chip(x,y,.007,R(.017,.121),pick([rust,loam,rock]))
done('Faded sun dial')
# The surviving arc keeps the audience space empty. No people are baked in.
group('30  |  Terrace seating')
A0=radians(-18);B0=radians(198);pitch=radians(18)
for i in range(12):
    a=A0+i*pitch; b=a+pitch; mid=(a+b)/2
    if i in (5,6):continue
    wedge(a,b,11.44,16.8,-.3,.855,pick([umber,brick]))
    wedge(a,b,11.37,11.99,.68,1.06,loam)
    wedge(a,b,11.34,11.84,.12,.28,rock)
    for j in range(6):
        w=11.83+j*.642; h=1+j*.306
        wedge(a,b,w,16.65,.7,h,brick if i%3 else umber)
        for n in range(3):
            wedge(a+pitch*n/3+.001,a+pitch*(n+1)/3-.001,w-.053,w+.633,h-.14,h+.093,pick([rock,rock,loam]))
    if i in (1,4,7,10):
        for j in range(11):
            r=11.56+j*.371;h=1.06+j*.171
            wedge(mid-.035,mid+.035,r,r+.38,h-.46,h+.14,loam)
for i in range(14):
    box(0,11.72+i*.48,.048+i*.087,7.3,.483,.24,pick([rock,loam,loam]))
done('Stone terraces',.023)
# Elevation pieces with independently stepped wall ends.
def archway(width,depth,zbase,h):
    rr=width/2-.616
    for side in [-1,1]:
        xx=side*(rr+.306)
        box(xx,0,zbase+1.04,.618,depth,2.16,rock)
        box(xx,-depth*.5,zbase+1.05,.44,.37,2.1,loam)
        box(xx,-depth*.5,zbase+.19,.65,.57,.38,ivory)
        box(xx,-depth*.5,zbase+2.04,.72,.62,.28,ivory)
    for j in range(15):
        v=[]
        for y in (-depth*.55,depth*.56):
            for t,r in [(j,rr),(j+1,rr),(j+1,rr+.41),(j,rr+.41)]:
                a=pi*t/15;v.append((r*cos(a),y,zbase+2.12+r*sin(a)))
        add(v,[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)],ivory if j==7 else pick([loam,rock,loam]))
        # Fill the spandrel between the segmented arch and the ceiling.
        pts=[v[3],v[2],(v[2][0],0,zbase+h),(v[3][0],0,zbase+h)]
        w=[(x,y,z) for y in (-depth*.44,depth*.45) for x,_,z in pts]
        add(w,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],brick)
    for side in (-1,1):
        box((rr+.51)*side,0,zbase+(h+2.09)/2,.21,depth*.9,h-2.09,rock)
    for height,dep,th,ma in [(h-.33,depth+.22,.22,umber),(h-.12,depth+.36,.19,ivory),(h+.02,depth+.14,.17,loam)]:box(0,0,zbase+height,width+.056,dep,th,ma)
group('32  |  Split arcade')
heights=[1,2,2,1,1,0,0,1,2,2,1,1]
for i,levels in enumerate(heights):
    if levels==0:continue
    a=A0+pitch*(i+.5)
    reset(tr(*xy(a,16.06),.29)@rot(0,0,a-pi/2)@Matrix.Diagonal((1,1,.89,1)))
    width=2*16.06*tan(pitch/2)
    for j in range(levels):archway(width,1.32,2.61+4.81*j,4.81)
    for j in range(9):
        x=(j%5-2)*.945
        if j>=5 and R(0,1)<.5:continue
        box(x,0,2.86+levels*4.81+.37*(j//5),.91,1.31,.365,pick([loam,rock,brick]))
    done('Gallery %02d'%i,.023)
group('40  |  Imperial silk')
def standard(a,r,h,drop,w):
    reset(tr(*xy(a,r),0)@rot(0,0,a-pi/2))
    pole((0,0,.08),(0,0,h+.62),.084,brass,n=8)
    pole((0,0,h+.39),(0,0,h+1.28),.21,brass,.013,6)
    pole((-w*.64,0,h),(w*.64,0,h),.072,brass,n=8)
    box(0,0,.22,.65,.65,.61,rock)
    m=24;n=20
    def cloth(u,v,lift=0):
        x=(u-.5)*w+.32*v+.4*v*sin(5*v+a)
        y=-.07-.14*sin(tau*u*1.8+.6*v)-.26*v-.14*sin(v*8)-lift
        z=h-v*drop+.87*abs(u-.5)*v**4+.074*sin(5*u+v)*v
        return (x,y,z)
    for i in range(m):
        for j in range(n):
            vv=[cloth(u/m,v/n) for u,v in ((i,j),(i,j+1),(i+1,j+1),(i+1,j))]
            add(vv,[(0,1,2,3)],brass if i in (1,m-2) or j in (1,n-2) else vermilion)
    for i in range(8):
        ang=i*pi/4
        def radial(phi,k):
            return cloth(.5+cos(phi)*k,.41+sin(phi)*k*w/drop,.028)
        add([radial(ang,.075),radial(ang-.29,.148),radial(ang,.30),radial(ang+.29,.148)],[(0,1,2,3)],sunlit)
    done('Sun standard')
for angle,rr,h,d,w in [(24,11.21,8,5.84,2.08),(63,10.85,8.66,6.2,2.12),(117,10.99,8.34,6.14,2.05),(160,11.06,7,4.5,1.68)]:
    standard(radians(angle),rr,h,d,w)
group('44  |  Fallen wards')
for angle in [18,40,70,110,145,172,-12,193]:
    a=radians(angle)
    reset(tr(*xy(a,10.94),0)@rot(0,0,a-pi/2))
    for z,w,h,mat in [(0,1.1,.35,umber),(.35,.95,.19,ivory),(.54,.7,1.02,brick),(1.56,.91,.11,brass),(1.67,1.04,.25,ivory)]:
        box(0,0,z+h*.5,w,w,h,mat)
    pole((0,0,1.91),(0,0,2.22),.18,dark,.59,12)
    pole((0,0,2.21),(0,0,2.32),.603,brass,n=12)
    for i in range(9):
        x=R(-.26,.26);y=R(-.23,.23)
        pole((x,y,2.31),(x+.111,y,2.31+R(.31,.81)),.154,flame,.009,6)
    done('Brazier',.017)
for i in range(133):
    a=pick([R(-.45,.631),R(2.36,3.67),R(4.01,4.38),R(5.06,5.42)])
    x,y=xy(a,R(10.1,11.95));w=R(.112,.549)
    chip(x,y,.13*w,w,pick([rock,loam,brick]))
done('Tumbled stones')
# The landscape is kept in a separate collection and hidden for the piece camera.
back=group('80  |  Beyond the split')
m=startmat('Daybreak',(.82,.32,.093))
pos=node('ShaderNodeNewGeometry',-1200,240).outputs[0]
sep=node('ShaderNodeSeparateXYZ',-1000,560);bind(sep.inputs[0],pos)
X,Y,Z=sep.outputs[:]
t=mapn(Z,-5,16,0,1,-774,490)
c=mix(t,(6.7,2.85,.82,1),(.54,.081,.13,1),-500,490)
v=node('ShaderNodeVectorMath',-1000,180);v.operation='MULTIPLY';bind(v.inputs[0],pos);bind(v.inputs[1],(.12,1,1))
cloud=noise(v.outputs[0],.28,7,.58,-700,141)
cloud=mapn(cloud,.412,.723,0,.58,-480,142)
c=mix(cloud,c,(.55,.122,.102,1),-201,356)
radius=node('ShaderNodeVectorMath',-615,-250);radius.operation='DISTANCE'
bind(radius.inputs[0],pos);bind(radius.inputs[1],(2.1,55,8))
n=mapn(radius.outputs['Value'],0,16,1,0,-383,-183)
n=mathn('POWER',n,2,-123,-183)
c=mix(n,c,(19.2,8.21,1.87,1),164,196,'ADD')
disc=mapn(radius.outputs['Value'],3.28,3.32,1,0,-104,-420)
c=mix(disc,c,(56,42,18,1),362,343)
em=node('ShaderNodeEmission',633,394);bind(em.inputs[0],c);bind(out.inputs[0],em.outputs[0])
add([(-124,55,-72),(124,55,-72),(124,55,68),(-124,55,68)],[(0,1,2,3)],m)
for i in range(3):
    material=glow('Rock haze '+str(i),[(2.34,.91,.38),(1.71,.53,.247),(.98,.27,.12)][i])
    y=48-i*6
    for j in range(54):
        x=-38+j*1.45
        h=R(-.31,1.2)+1.4-i*1.1+abs(x)*.231+1.68*sin(x*.35+i)
        a=R(.5,2.4)
        add([(x-a,y,-25),(x+a,y,-25),(x+a,y,h-.7),(x+.23,y,h),(x-a,y,h-R(.27,1.76))],[(0,1,2,3,4)],material)
sky=done('A cloud break and the distant hills')
sky.visible_shadow=False;sky.visible_diffuse=False;sky.visible_glossy=False
for i in range(114):
    chip(R(-14,14),R(3.4,15),R(.1,8),R(.009,.044),pick([gold,ember]))
dust=done('Ash on the wind')
dust.visible_shadow=False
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
bpy.context.view_layer.update()
# Fit the separate orthographic camera to actual mesh bounds.
basis=tiny.matrix_world.inverted()
verts=[basis@(o.matrix_world@v.co) for o in S.objects if o.type=='MESH' and o.name not in back.objects for v in o.data.vertices]
x0,x1=min(v.x for v in verts),max(v.x for v in verts)
y0,y1=min(v.y for v in verts),max(v.y for v in verts)
print('PIECE PROPORTION',(x1-x0)/(y1-y0))
tiny.location+=tiny.matrix_world.to_3x3()@V(((x0+x1)/2,(y0+y1)/2,0))
tiny.data.ortho_scale=1.066*(x1-x0)
Wpx=960;Hpx=2*round(480*(y1-y0)/(x1-x0))
for obj in S.objects:
    if obj.type=='MESH':assert not obj.data.validate(),obj.name
print('MESH',len(verts),'VERTICES')
draft='draft' in sys.argv
S.render.resolution_percentage=50 if draft else 100
S.cycles.samples=3 if draft else 16
S.render.image_settings.color_mode='RGBA'
bpy.context.view_layer.update()
for x in (-4.58,4.58):
    p=world_to_camera_view(S,cam,V((x,0,0)))
    print('FEET',x,round(p.x*1920,1),round((1-p.y)*1080,1))
S.render.filepath='//Arena.png'
if not draft:
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(folder/'Arena.blend'),compress=True)
for short,camera_item,w,h,n in [(True,tiny,Wpx,Hpx,'Arena-piece'),(False,cam,1920,1080,'Arena')]:
    S.camera=camera_item
    S.render.resolution_x=w;S.render.resolution_y=h
    S.render.film_transparent=short
    back.hide_render=short
    S.render.filepath=str(folder/(n+('-draft' if draft else '')+'.png'))
    bpy.ops.render.render(write_still=True)
