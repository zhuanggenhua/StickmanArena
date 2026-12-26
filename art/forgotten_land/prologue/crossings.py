"""A physical third road. Local pixels align with the two junctions, not the browser viewport."""
from pathlib import Path
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf8').split("include('world')")[0]
exec(compile(src.replace("root=Path(__file__).resolve().parent","root=base.parent"),'studio.py','exec'),globals())
for o in (main,detail,route):bpy.data.objects.remove(o,do_unlink=True)
S.render.film_transparent=True
S.render.image_settings.color_mode='RGBA'
S.render.resolution_x=1440
S.render.resolution_y=312
S.cycles.samples=12
S.name='遗忘之地 · 渡桥'
pitch=radians(27)
px=21
cam=camera('Project at native scale',(0,-160,160*tan(pitch)),(0,0,0),40)
cam.data.type='ORTHO';cam.data.ortho_scale=1440/px;S.camera=cam
key=next(o for o in S.objects if o.type=='LIGHT')
key.data.energy=6.3;key.data.color=(1,.801,.553);key.data.angle=.115
key.rotation_euler=(-V((4,6,7))).to_track_quat('-Z','Y').to_euler()
sun((-5,-8,6),1.28,.43,(.71,.78,1))
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.237,.246,.26,1)
bpy.context.preferences.filepaths.save_version=0
random.seed(91)
oak=[stone('Weathered cedar',(i,i*.554,i*.269),.78,0,False,.74) for i in (.16,.21,.26,.32,.235)]
chain=stone('Forged steel',(.064,.064,.061),.56,.52,False,.32)
rail=stone('Worn bronze',(.492,.273,.085),.4,.55,False,.27)
rope=stone('Coir',(.325,.201,.1),.74,0,False,.45)
paint=stone('Lacquer',(.357,.021,.012),.66,0,False,.43)
fire=glow('Lanterns',(1,.395,.092),4)
pick=random.choice
rf=random.uniform
# Top of the board projects to y=156 at both ends, sagging 23 px at midfield.
for metal in (False,True):
    name='SteelWalk' if metal else 'RopeWalk'
    group(name)
    width=63.33333
    def z(x):return -1.228*(1-(x*2/width)**2)
    for j in range(47):
        dx=width/47
        x=-width/2+(j+.5)*dx
        y=rf(-.12,.12)
        wood=pick(oak)
        box(x,y,z(x)-.165,dx-.068,rf(8.22,8.72),.33,wood)
        for i in (-1,1):
            pole((x,i*3.11,z(x)),(x,i*3.11,z(x)+.06),.095,rail if metal else chain,n=6)
        for _ in range(3):
            box(x+rf(-.53,.53),rf(-3.1,3.1),z(x)+.001,.019,rf(.25,1.86),.008,oak[0])
    done('Slats and dogs',.051)
    for side in (1,-1):
        for q in range(8):
            a=width*(-.5+q/8)
            b=a+width/8
            y=side*3.97
            for d in (-.48,-.93):
                pole((a,y,z(a)+d),(b,y,z(b)+d),.187,chain if metal else oak[0])
            if metal:
                pole((a,y,z(a)-.44),(b,y,z(b)-1.26),.121,rail)
                pole((a,y,z(a)-1.26),(b,y,z(b)-.44),.12,chain)
                pole((a,y,z(a)+.17),(b,y,z(b)+.17),.135,rail)
            if side==1:
                for j in range(10):
                    def c(f):
                        x=a+(b-a)*f
                        return (x,y,z(x)+1.75-(0 if metal else 2.23*f*(1-f)))
                    pole(c(j/10),c((j+1)/10),.095,rail if metal else rope)
        for j in range(9):
            x=width*(-.5+j/8)
            h=1.92 if side==1 else .51
            if j in (0,8):h+=.77
            for d,t,m in [(-1.41,h,chain if metal else pick(oak)),(h-.66,h-.22,paint if not metal else chain),(h-.14,h+.08,rail)]:
                pole((x,y,z(x)+d),(x,y,z(x)+t),.36 if d!=-1.41 else .295,m,n=8)
            if j in (0,8) and side==1:
                pole((x,y,z(x)+h),(x,y,z(x)+h+.67),.32,fire)
                pole((x,y,z(x)+h+.67),(x,y,z(x)+h+1.11),.6,chain,.065,8)
    objCurrent=done('Trusses, posts and ropes',.024)
    S.render.filepath='//'+name+'.png'
    bpy.ops.wm.save_as_mainfile(filepath=str(base/(name+'.blend')),compress=True)
    S.render.filepath=str(base/(name+'.png'))
    bpy.ops.render.render(write_still=True)
    if not metal:
        for o in list(S.objects):
            if o.type=='MESH':bpy.data.objects.remove(o,do_unlink=True)
