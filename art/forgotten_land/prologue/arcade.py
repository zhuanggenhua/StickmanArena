"""Three actual openings cut through the gatehouse. Reuses Overture's stage and materials.
blender -b --factory-startup --disable-autoexec -P arcade.py
"""
from pathlib import Path
here=Path(__file__).resolve().parent
original=(here/'overture.py').read_text('utf8')
def section(a,b):
    return original[original.index(a):original.index(b,original.index(a))]
def run(src):
    exec(compile(src,'overture.py','exec'),globals())
run(original[:original.index("group('10 ·")])
group('20 · Three passages')
run(section('def archrow','z0=-.565'))
# 470 px between centres at the front face. The arch is nearly parallel to the actor plane.
depthY=6.16
unit=(depth+depthY)*cos(pitch)+camZ*sin(pitch)
stride=470*unit/Fpx
spring=2.82
radius=stride*.426
crest=2.02
for i in (-1,0,1):
    cx=i*stride
    for r,delta,y,d,materials in [
            (radius,.044,6.072,.63,[pale]),
            (radius+.054,.215,6.09,.54,[C,W,chalk,sand]),
            (radius+.275,.036,6.049,.66,[gilt]),
            (radius+.32,.055,6.105,.68,[B])]:
        archrow(cx,y,spring,r,delta,(crest+r-radius)/r,d,23,materials)
    for j in range(26):
        left=cx+stride*(j/26-.5);right=left+stride/26
        def top(x):
            return spring+.22+(crest+.13)*sqrt(max(0,1-((x-cx)/(stride*.5))**2))
        wedge([(left,top(left)),(right,top(right)),(right,8.9),(left,8.9)],6.44,.36,pick([slate,soot,D,B]))
    for z,h,m in [(5.35,.19,C),(5.51,.09,gilt),(5.74,.34,slate),(5.94,.052,pale)]:
        box(cx,6.13,z,stride,.58,h,m)
    for side in (-1,1):
        box(cx+side*(radius+.17),6.38,1.25,.34,.44,3.15,B)
    for z,w,h,m in [(4.993,.19,.28,gilt),(5.056,.088,.18,pale)]:
        wedge([(cx-w,z),(cx,z-h),(cx+w,z),(cx,z+h)],5.879,.18,m)
    done('Archivolt %d'%i,.009)
for j in (-1.5,-.5,.5,1.5):
    x=stride*j
    box(x,6.46,1.26,.71,.7,3.1,slate)
    for z,w,h,m in [(-.11,1.02,.56,C),(.226,.93,.095,gilt),(.333,.79,.136,W),
                    (.469,.68,.125,slate),(2.49,.67,.099,gilt),(2.60,.8,.147,C),(2.74,.94,.085,pale),
                    (2.825,1,.084,W)]:
        box(x,5.986,z,w,.712,h,m)
    pole((x,5.945,.51),(x,5.945,2.49),.301,chalk,.259,16)
    for k in range(7):
        a=pi*(k+1)/8
        pole((x+.29*cos(a),5.945-.29*sin(a),.51),(x+.251*cos(a),5.945-.251*sin(a),2.49),.023,sand,.018,6)
    done('Twin piers',.009)
for side in (-1,1):
    box(side*10.23,6.6,3.2,5,.64,9,slate)
box(0,5.75,-.21,20,2.4,.4,C)
done('Gallery edge',.01)
run(section('def pillar',"# Backlit dust"))
S.render.film_transparent=True
S.render.image_settings.file_format='WEBP'
S.render.image_settings.quality=98
S.render.image_settings.color_mode='RGBA'
S.cycles.samples=14
S.render.resolution_percentage=100
S.render.filepath='//Arcade.webp'
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for dev in prefs.devices: dev.use=dev.type=='OPTIX'
    S.cycles.device='GPU'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(here/'Arcade.blend'),compress=True)
S.render.filepath=str(here/'Arcade.webp')
bpy.ops.render.render(write_still=True)
