"""The last train. Two cameras share a single broken station. Blender 4.4.1."""
from pathlib import Path
from bpy_extras.object_utils import world_to_camera_view
output=Path(__file__).resolve().parent
base=output.parent
src=(base/'studio.py').read_text(encoding='utf-8-sig').split("include('world')")[0].replace("root=Path(__file__).resolve().parent","root=base")
exec(compile(src,'studio.py','exec'),globals())
rail=(base/'rail.py').read_text(encoding='utf-8-sig')
def fragment(a,b):
    return rail[rail.index(a):rail.index(b,rail.index(a))]
for ob in (main,detail,route):bpy.data.objects.remove(ob,do_unlink=True)
S.name='末班车站'
random.seed(1523)
for ob in S.objects:
    if ob.type=='LIGHT':
        ob.rotation_euler=V((7,-6,-10)).to_track_quat('-Z','Y').to_euler()
        ob.data.color=(.32,.67,1);ob.data.energy=4.9
sun((0,-6,9),1.6,.36,(.51,.76,.89))
S.view_settings.exposure=.14
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.11,.229,.348,1)
cam=camera('01  |  Platform',(0,-68,17.74),(0,0,3.16),50)
cam.data.type='ORTHO';cam.data.ortho_scale=27.5;S.camera=cam
mini=camera('02  |  Fragment',(13,-47,29),(0,.4,.75),45)
mini.data.type='ORTHO'
exec(fragment('def paint','group(\'00  /  Canyon'),globals())
metal=stone('Blue steel',(.025,.073,.109),.26,.52,False,.23)
tar=stone('Sleepers',(.042,.056,.077),.42,.28,False,.16)
verd=stone('Teal enamel',(.037,.291,.282),.39,.26,False,.25)
paper=stone('Old ivory',(.88,.691,.374),.32,.42,False,.17)
orange=stone('Signal ochre',(.884,.316,.028),.35,.25,False,.2)
dark=stone('Deep stratum',(.032,.069,.105),.75,.2,False,.19)
red=stone('Vermilion',(.978,.027,.012),.23,.32,False,.24)
glazing=glow('Night carriage',(1,.463,.135),2.4)
cream=glow('Electric amber',(1,.627,.216),6.4)
cold=glow('Cold spark',(.34,.861,1),3.4)
onyx=stone('Clock hands',(.017,.024,.03),.25,.38,False,.34)
wet=[stone('Rain puddles '+str(i),(.128+i*.012,.218+i*.009,.247+i*.012),.16+i*.025,.26,False,.32) for i in range(4)]
group('12  |  Fracture')
outline=[(-16,-2.6),(-12.67,-5.02),(-9.5,-5.35),(-6,-4.78),(-3,-5.31),(3,-5.85),(8.45,-4.97),(10,-4.52),(14.1,-4.21),(15.44,-2.46),(14.18,3.7),(15.24,9.9),(10.74,11.12),(6,10.34),(3.1,11.34),(-6.86,11),(-13.85,11.44),(-16,7.4)]
prism(outline,-1.7,-.23,dark)
prism(outline,-.36,-.14,B)
for i,(x,y) in enumerate(outline):
    u,v=outline[(i+1)%len(outline)];n=ceil(hypot(u-x,v-y)/.8)
    for j in range(n):
        a=(j+.5)/n;p=x+(u-x)*a;q=y+(v-y)*a
        w=R(.56,1.22);z=R(-5.96,-2.08)+abs(p)*.044
        pole((.88*p,.87*q,z), (p,q,-.38-.62*(q<0)), .33*w,pick([dark,metal,B,F]),w,5)
        if j%2:chip(p+R(-.82,.82),q-1,z-R(.45,1.83),R(.06,.33),pick([D,B,F,tar]))
for i in range(35):
    x=R(-11,12);y=R(-3,7)
    pole((x*.68,y*.69,R(-7,-5)),(x,y,-2.13),R(.26,.82),dark,R(1,2.81),5)
done('Cleft below the viaduct',.021)
group('17  |  Platform')
for j in range(7):
    for i in range(-9,10):
        x=i*1.52+(.68 if j%2 else 0)
        if j==0 and abs(x)>10.32:continue
        if j==1 and abs(x)>12.9:continue
        box(x,-4.45+j*1.12,-.106,1.504,1.099,.209,pick(wet))
for y in (2.65,-3.49):
    box(0,y,.011,25.9,.168,.022,orange)
    box(0,y+.181,.011,25.9,.041,.022,paper)
for j in range(63):
    x=-12.5+j*.4
    box(x,2.29,.009,.238,.257,.025,paper)
    if j%4==0:box(x,-3.8,.007,.84,.069,.019,tar)
for i in range(27):
    x=(i-13)*.938
    box(x,-4.748,-.427,.926,.42,.78,dark)
    box(x,-4.982,-.57,.917,.17,.1,metal)
    if i%4==0:box(x,-4.995,-.378,.42,.07,.086,cold)
done('Washed flagstone',.012)
# Reuse the red streetcar mesh from the old city, with the lights on.
car=fragment("group('32  /","done('Scarlet interurban'").replace("tr(-.86,.43,0)@rot(0,0,-.22)","tr(-1.03,6.28,-.04)@rot(0,0,-.144)@scale(1.13)")
exec(car,globals())
for j in (-1,1):
    for i in range(10):
        x=(i-4.5)*.945
        box(x,j*1.431,3.23,.038,.044,1.23,metal)
        box(x,j*1.44,3.74,.885,.044,.119,metal)
    for k in range(2):
        box(0,j*1.421,2.52+k*1.346,9.72,.034,.065,metal)
for sign in (-1,1):
    for j in range(7):
        x=sign*(6.61+j*.94)
        for side in (-1,1):box(x,side*.75,.05,1,.111,.19,metal)
        box(x,0,.016,.24,1.98,.1,ebony)
done('Scarlet interurban',.039)
group('40  |  Pavilion and clock')
def bulb(name,location,watts,tint=(1,.42,.117)):
    l=bpy.data.lights.new(name,type='POINT');l.energy=watts;l.color=tint;l.shadow_soft_size=.55
    o=obj(name,l);o.location=location
clock=fragment("reset(tr(15.9,8.1))","done('Clock'").replace("tr(15.9,8.1)","tr(10.41,6.89,1.5)@scale(.58)").replace('2.44,9),1.32,paper','2.44,9),1.32,glazing').replace('metal','onyx').replace('ebony','onyx')
exec(clock,globals())
done('Late hour',.036)
box(10.41,6.89,2.92,2.26,2.41,6.11,metal)
for j in (-1,1):
    box(10.41+1.08*j,5.702,2.91,.162,.166,6.16,M)
    pole((10.41+j*.82,5.53,4.91),(10.41+j*.82,5.53,5.42),.06,cream)
for z in (.3,.65,3.54,4.08,5.81,6.11):
    box(10.41,6.87,z,2.47,2.57,.123,verd)
for x in (9.96,10.41,10.86):
    box(x,5.63,4.86,.19,.116,1.1,glazing)
    for z in (1.41,2.42):box(x,5.63,z,.24,.116,.67,amber)
done('Patinated tower',.026)
# Shelter, enamel canopy and timber seating
for x in (-13.28,-9.34):
    for y in (3.01,6.95):
        box(x,y,2.19,.177,.177,4.61,verd)
        box(x,y,.174,.38,.4,.59,metal)
        for a in (-1,1):pole((x,y,3.21),(x+a*.97,y,4.22),.068,verd,n=6)
for j in range(14):
    x=-14.41+.47*j
    for sign in (-1,1):
        box(0,0,0,.469,2.91,.185,verd,tr(x,4.96+sign*1.39,4.57)@rot(-sign*.231,0,0))
        box(0,0,0,.062,2.93,.13,metal,tr(x+.207,4.96+sign*1.39,4.685)@rot(-sign*.231,0,0))
box(-11.365,2.107,4.18,6.6,.12,.26,metal)
box(-11.365,2.022,4.17,6.33,.048,.066,cold)
for x in (-13.11,-9.32):
    box(x,2.88,3.82,.98,.649,.106,cream)
    bulb('Shelter',(x,2.72,3.49),353)
for x in (-12.9,-10.13):
    for z in (.3,.73):box(x,4.22,z,1.22,.85,.405,buff)
    for i in (-1,1):box(x+i*.42,4.22,.49,.053,.91,.975,metal)
for i in range(4):
    box(9.29,2.46,.61+i*.166,3.12,.133,.134,buff)
    box(9.29,2.23-i*.16,.51,3.12,.155,.133,ebony)
for x in (8.18,10.4):box(x,2.01,.22,.14,.81,.47,metal)
done('Shelter',.026)
group('52  |  Wire and rain')
for x in (-7.15,6.84):
    pole((x,7.4,-.2),(x,7.4,7.4),.138,metal,.086,8)
    box(x,6.43,7.01,.116,3.91,.125,onyx)
    pole((x,7.4,5.25),(x,4.82,7.0),.066,metal)
    for y in (4.72,5.65,7.4):pole((x,y,6.87),(x,y,7.36),.101,M,n=6)
def wire(a,b,d,m):
    p=V(a);q=V(b)
    prev=p
    for i in range(1,23):
        t=i/22
        cur=p*(1-t)+q*t-V((0,0,4*t*(1-t)*d))
        pole(prev,cur,.018,m,n=5);prev=cur
for y in (4.72,5.65):
    wire((-7.15,y,7.1),(6.84,y,7.1),.38 if y<5 else .22,onyx)
    for x,s in ((-7.15,-1),(6.84,1)):wire((x,y,7.1),(s*14.1,y+6.11,6.34),.32,onyx)
for x in (-11.44,11.88):
    y=.15
    pole((x,y,-.06),(x,y,4.41),.11,metal,.064)
    pole((x,y,-.09),(x,y,.61),.224,verd,.163)
    pole((x,y,4.34),(x,y,4.57),.37,verd,.19)
    pole((x,y,4.56),(x,y,5.35),.27,cream,.36,8)
    pole((x,y,5.37),(x,y,5.68),.48,metal,.091,8)
    pole((x,y,5.67),(x,y,5.89),.072,M,.025,6)
    for j in range(5):
        t=j*tau/5
        pole((x+.28*cos(t),y+.28*sin(t),4.51),(x+.38*cos(t),y+.38*sin(t),5.4),.035,metal)
    bulb('Amber beacon',(x,y-.37,4.73),403)
for x in (-5.25,1.8,3.71):bulb('Light in the carriage',(x,3.69,2.71),133)
bulb('Pale reflection',(0,-1.2,4.9),700,(.365,.753,1))
done('Cable network')
pieceparts=[o for o in S.objects if o.type=='MESH']
back=group('80  |  Blue-hour skyline')
# Perspective layers of distant windows in moistened air
sky=glow('Cyan horizon',(.045,.217,.325))
box(0,56,-4,125,.12,90,sky)
moon=glow('Silt moon',(.84,1.1,1.22),2.14)
pole((2.92,51,-1.98),(2.92,51.1,-1.98),1.28,moon,n=56)
for j in range(56):
    box(R(-15,15),51,R(-3,4),.03,.03,.035,moon)
done('Dusk')
windows=[glow('Distant lamps',v) for v in [(.22,.54,.62),(.42,.68,.81),(1,.608,.239)]]
for i in range(3):
    block=glow('Depth %s'%i,[(.023,.107,.192),(.009,.06,.119),(.006,.031,.069)][i])
    x=-24
    while x<24:
        y=[40,31,21][i];w=R(1.13,3.32)
        h=[2.02,1.57,1.02][i]+R(-1.95,.34)
        if abs(x-2)<4:h-=3.4
        h-=.5
        if abs(x)>6:h+=.97
        box(x,y,h-11,w,.9,22,block)
        box(x+.21,y,h,.68*w,.7,R(.31,1.15),block)
        if R(0,1)<.35:box(x-.12,y,h+.55,.05,.11,1.91,block)
        for k in range(10):
            for b in range(ceil(w/.48)-1):
                if R(0,1)<.64:continue
                box(x-w/2+.4+b*.45,y-.51,h-.71-k*.68,.165,.04,.317,pick(windows))
        x+=w+R(.013,.41)
    done('Sleeping city')
for i in range(105):
    x=R(-16,16);y=R(-2,18);z=R(-1,9.74)
    pole((x,y,z),(x-.039,y,z-.19),R(.002,.008),windows[1],n=4)
done('Rain')
for o in back.objects:o.visible_diffuse=False;o.visible_shadow=False
for o in pieceparts:
    assert not o.data.validate(),o.name
bpy.context.view_layer.update()
for frac in (.33,.67):
    xy=world_to_camera_view(S,cam,V(((frac-.5)*27.5,0,.02)))
    print('Foot',xy.x*1920,(1-xy.y)*1080,flush=True)
# Fit the isolated miniature to the same physical set, around the projected bounds.
view=mini.matrix_world.inverted()
p=[view@(o.matrix_world@v.co) for o in pieceparts for v in o.data.vertices]
xmin,xmax=min(t.x for t in p),max(t.x for t in p)
ymin,ymax=min(t.y for t in p),max(t.y for t in p)
mini.location+=mini.matrix_world.to_3x3()@V(((xmin+xmax)/2,(ymin+ymax)/2,0))
mini.data.ortho_scale=1.045*max(xmax-xmin,(ymax-ymin)*900/640)
print('Fragment ratio', (xmax-xmin)/(ymax-ymin),flush=True)
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for d in prefs.devices:d.use=d.type=='OPTIX'
    S.cycles.device='GPU'
draft='draft' in sys.argv
S.cycles.samples=5 if draft else 18
S.render.resolution_percentage=53 if draft else 100
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.shading.color_type='MATERIAL'
if not draft:
    S.render.filepath='//Station.png'
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(output/'Station.blend'),compress=True)
S.render.filepath=str(output/('Station-draft.png' if draft else 'Station.png'))
bpy.ops.render.render(write_still=True)
S.camera=mini
back.hide_render=True
S.render.film_transparent=True
S.render.image_settings.color_mode='RGBA'
S.render.resolution_x=900;S.render.resolution_y=640
S.view_settings.exposure=.53
S.render.filepath=str(output/('Station-piece-draft.png' if draft else 'Station-piece.png'))
bpy.ops.render.render(write_still=True)
