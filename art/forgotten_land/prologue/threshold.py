"""B2. Three tears in the scenery, using the original B actor plane and floor.
Blender 4.4: -b --factory-startup --disable-autoexec -P threshold.py
"""
from pathlib import Path
here=Path(__file__).resolve().parent
original=(here/'overture.py').read_text('utf8')
def section(a,b):
    return original[original.index(a):original.index(b,original.index(a))]
def run(src):
    exec(compile(src,'overture.py','exec'),globals())
run(original[:original.index("group('10 ·")])
S.name='遗忘之地 · 三道裂隙'
group('20 · Torn worlds')
# Viewport coordinates keep each cut inside its own independently animated plate.
def point(p,dist):
    x,y=p
    return cam.matrix_world @ V(((x-960)*dist/Fpx,(540-y)*dist/Fpx,-dist))
def face(seq,dist,mat):
    add([point(p,dist) for p in seq],[tuple(reversed(range(len(seq))))],mat)
def wire(a,b,z,r,m):
    pole(point(a,z),point(b,z),r*z/Fpx,m,n=6)

back=lightfield('Midnight behind the curtain',(.036,.109,.145),(.004,.015,.041),-1,6,(.017,.042,.06,1),.5)
edge=glow('Morning at the breach',(.99,.736,.365),3.2)
frostline=glow('White edge',(.69,.982,1),5.5)
dull=glow('Suspended gold',(.97,.63,.229),1.27)
basalt=rock('Ink stone',(.024,.071,.092))
# Each opening has its own fault lines. Keep the upper silhouettes away from the heading.
cuts=[
([(-207,635),(-191,510),(-193,494),(-159,275),(-130,266),(-124,245)],
 [(152,635),(189,382),(185,357),(218,170),(107,196),(90,193)]),
([(-212,635),(-188,462),(-197,474),(-154,180),(-35,199),(-19,193)],
 [(146,635),(181,401),(177,384),(203,235),(107,216),(81,222)]),
([(-209,635),(-184,475),(-173,458),(-140,257),(-60,239),(-38,245)],
 [(157,635),(190,409),(187,383),(218,172),(145,185),(131,199)])]
for i,(left,right) in enumerate(cuts):
    x=[490,960,1430][i]
    l=240+480*i
    r=l+480
    L=[(x+a,b) for a,b in left]
    Rr=[(x+a,b) for a,b in right]
    outline=L+Rr[::-1]
    face([(l-1,-60),(r+1,-60),(r+1,720),(Rr[0][0],720)]+outline[::-1]+[(L[0][0],720),(l-1,720)],29,back)
    # Dark stone slivers break off at different depths. No continuous lintel.
    def expand(p,s):
        return (p[0]+(p[0]-x)*s,p[1]+(p[1]-422)*s)
    for j,(a,b) in enumerate(zip(outline,outline[1:])):
        v=R(.029,.079)
        aa=expand(a,v)
        bb=expand(b,v+.025)
        z=R(26.4,27.9)
        middle=((a[0]+bb[0])*.5,(a[1]+bb[1])*.5)
        for u,w,m in [(a,b,pick([slate,C,D])),(b,bb,soot),(bb,aa,basalt),(aa,a,pick([slate,gilt]))]:
            add([point(u,z),point(w,z),point(middle,z-.174)],[(0,1,2)],m)
        wire(a,b,26.2,2.4,frostline if j%4 else edge)
        if j%3!=0:wire(aa,bb,26.1,.82,dull)
        if j%4==2:
            tip=expand(b,v+.146)
            wire(bb,tip,26.22,.64,dull)
    done('Fracture %d'%(i+1))
    for side in [-1,1]:
        for j in range(16):
            y=R(157,594)
            off=R(195,249) if y>256 else R(170,237)
            p=point((x+side*off,y),R(22,25))
            s=R(.014,.076)*(1.83 if j%6==2 else 1)
            box(0,0,0,s*1.3,s*.641,s*R(1.3,3.9),pick([soot,basalt,gilt,dull,C]),tr(*p)@rot(R(-.8,.8),R(-.83,.83),R(-.9,.9)))
    done('Floating slate %d'%(i+1))
    light=bpy.data.lights.new('World light','POINT')
    light.color=[(1,.771,.461),(.34,.794,1),(1,.485,.244)][i]
    light.energy=147;light.shadow_soft_size=1.07
    obj('Portal light',light).location=point((x,559),24.6)
for a,b in [(-120,241),(1679,2040)]:
    face([(a,-60),(b,-60),(b,740),(a,740)],29.02,back)
done('Periphery')
box(0,5.75,-.21,20,2.4,.4,C)
done('Gallery edge',.01)
random.seed(721)
run(section('def pillar',"# Backlit dust"))
S.render.film_transparent=True
S.render.image_settings.file_format='WEBP'
S.render.image_settings.quality=98
S.render.image_settings.color_mode='RGBA'
S.cycles.samples=16
S.render.resolution_percentage=100
S.render.filepath='//Threshold.webp'
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for dev in prefs.devices:dev.use=dev.type=='OPTIX'
    S.cycles.device='GPU'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(here/'Threshold.blend'),compress=True)
S.render.filepath=str(here/'Threshold.webp')
bpy.ops.render.render(write_still=True)
