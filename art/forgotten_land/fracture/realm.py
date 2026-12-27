"""Blender 4.4 / background. Build the between-stage space and three non-combat fragments."""
from pathlib import Path
import sys
dest = Path(__file__).resolve().parent
sys.path.insert(0,str(dest.parent))
src=(dest.parent/'studio.py').read_text(encoding='utf-8-sig').split("include('world')")[0]
exec(compile(src,'studio.py','exec'),globals())
root=dest.parent
include('world')
for old in (main,detail,route): bpy.data.objects.remove(old,do_unlink=True)
for c in S.collection.children:
    if c.name[:2] in ('20','30'):
        for ob in list(c.objects):bpy.data.objects.remove(ob,do_unlink=True)
        bpy.data.collections.remove(c)
G=group('40   |   Fragments in transit')
view=camera('The interval',(0,-21.5,6.5),(0,0,4),34)
cam=camera('Model box',(2,-21,12),(0,0,.46),44)
cam.data.type='ORTHO'
S.render.image_settings.color_mode='RGBA'
S.cycles.samples=8
S.render.threads_mode='FIXED';S.render.threads=8
bpy.context.preferences.filepaths.save_version=0
try:
    prefs=bpy.context.preferences.addons['cycles'].preferences
    if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
        prefs.compute_device_type='OPTIX'
        for d in prefs.devices:d.use=d.type=='OPTIX'
        S.cycles.device='GPU'
except Exception:pass
def draw(name,camera,w,h):
    S.render.filepath=str(dest/(name+'.png'))
    S.camera=camera;S.render.resolution_x=w;S.render.resolution_y=h
    bpy.ops.render.render(write_still=True)
random.seed(53)
for i in range(126):
    x=R(-22,22); y=R(1,22); z=R(-8,13)
    chip(x,y,z,R(.02,.14) if abs(x)<10 else R(.03,.74),pick([B,C,W,D]))
done('Splinters of other places')
wood=stone('Walnut',(.19,.065,.022))
caramel=stone('Oxide',(.52,.26,.058))
linen=stone('Sun cloth',(.93,.72,.43))
ink=stone('Midnight enamel',(.018,.093,.107),.32,.12)
fire=glow('Hearth',(1,.18,.013),5)
lemon=glow('Wax',(1,.58,.093),8)
def base(r,stone1,stone2):
    n=19
    xy=[(r*R(.9,1.03)*cos(j*tau/n),r*.71*R(.93,1.08)*sin(j*tau/n)) for j in range(n)]
    prism(xy,-.34,0,stone1)
    prism([(x*.98,y*.98) for x,y in xy],-.43,-.32,M)
    prism([(x*.94,y*.94) for x,y in xy],-.92,-.41,stone2)
    for j,(x,y) in enumerate(xy):
        dep=R(.25,1.47)
        pole((x*.69,y*.69,-.39-dep),(x*.85,y*.85,-.96),r*R(.046,.17),pick([stone2,B,D]),r*.21,n=5)
        if j%2==0:chip(x*R(1,1.23),y*1.13,R(-1.75,-.62),R(.045,.186),stone2)
    for i in range(63):
        a=R(0,tau);t=r*R(.81,.94)
        chip(t*cos(a),t*.7*sin(a),.018,R(.015,.097),pick([W,B,C,stone2]))
    done('Keel and torn stone',.024)
def column(x,y,h):
    box(x,y,.15,.82,.82,.30,C)
    pole((x,y,.26),(x,y,h),.33,W,.27,9)
    for z in [.33,.49,h-.18,h]:pole((x,y,z),(x,y,z+.084),.391,B if z==.49 else W,n=10)
    box(x,y,h+.17,.835,.835,.19,W)
def pennant(x,y,z,k,mat):
    pole((x,y,0),(x,y,z+.14),.041,M)
    orb((x,y,z+.12),.083,M)
    for j in range(14):
        u,v=j/14,(j+1)/14
        def p(t,b):
            return (x+t*k,y+.131*sin(10*t),z+.13*sin(6*t)-b*(.53-t**2*.38+.045*sin(t*17)))
        add([p(u,0),p(v,0),p(v,1),p(u,1)],[(0,1,2,3)],mat)
def lantern(x,y,z,r):
    pole((x,y,z),(x,y,z+r*1.79),r,lemon,n=8)
    pole((x,y,z+r*1.79),(x,y,z+r*2.33),r*1.32,M,.051,n=8)
    for a in range(4):
        u=x+r*cos(a*pi/2);v=y+r*sin(a*pi/2)
        pole((u,v,z),(u,v,z+r*1.89),.024,E)
start=group('50   |   Origin • 断剑峡')
base(4.91,W,D)
for j in range(-3,4):
    w=4.26*sqrt(1-(j*.26)**2)
    for k in range(-2,2):
        box((k+.5)*w/2,j*.78,.04,w/2-.024,.76,.08,pick(tile))
column(1.95,1.59,2.83);column(3.64,.48,.83);column(-3.69,-.38,.58)
pennant(2.23,1.59,3.69,1.82,red)
for i in range(3):box(-1.92,.89,.17+i*.24,2.66-i*.27,2.48-i*.27,.254,[C,W,B][i])
done('Paved approach',.022)
reset(tr(-1.92,.89,.79)@rot(0,0,.63)@scale(.464))
sculpt(lambda name,v,f,matid:add(v,f,[W,C,E,A][matid]))
done('The first winner • statue',.008)
# Low broken sword partly buried on the near edge.
reset(tr(-1.15,-2.12,.04)@rot(0,-.27,.29))
box(0,0,.73,.37,.11,1.58,W);box(0,-.065,.74,.109,.018,1.53,M)
box(0,0,1.52,1.38,.17,.17,M)
pole((0,0,1.6),(0,0,2.46),.097,E)
orb((0,0,2.5),.17,M)
done('Blade',.024)
merchant=group('60   |   Between scenes • 行商')
base(3.35,C,D)
for x in (-2.08,2.08):
    for y in (-.64,1.12):
        pole((x,y,0),(x,y,3.37+y*.37),.084,wood)
        orb((x,y,3.43+y*.37),.128,M)
    lantern(x,-.79,1.73,.212)
    pole((x,-.79,2.23),(x,-.79,2.81),.021,M)
for j in range(9):
    x=(j-4)*.55; m=red2 if j%2==0 else linen
    for y,z,t,l in ((.26,3.34,.339,2.83),(-1.066,2.654,.002,.054)):
        box(x,y,z,.55,l,.066 if l>.1 else .389,m,tr(0,y,z)@rot(t,0,0)@tr(0,-y,-z))
    orb((x,-1.07,2.455),.274,m,.61,9)
box(0,-.31,.52,3.42,1.08,.99,wood);box(0,-.31,1.07,3.67,1.31,.156,caramel)
for j in range(7):box(.458*(j-3),-.87,.57,.431,.15,.954,ink if j%2 else caramel)
for j in range(17):
    x=R(-1.41,1.41);y=R(-.53,.12);r=R(.084,.182)
    orb((x,y,1.18+r),r,pick([ink,red,M,W]),1.28)
    pole((x,y,1.26+r),(x,y,1.22+2.4*r),.067,M)
for x,y in [(-2.1,-1.17),(1.58,-1.14),(-2.48,.23)]:
    pole((x,y,.044),(x,y,1),.411,wood,.37)
    for z in (.18,.86):pole((x,y,z),(x,y,z+.083),.412,M)
pennant(1.65,1.33,4.31,1.24,red)
done('Cart • the understudy',.023)
camp=group('70   |   Between scenes • 余火')
base(3.34,B,D)
column(-1.96,.44,2.37)
for j in range(5):
    box(1.78,.49,.27+j*.36,1.26-j*.081,1.27,.36,pick([C,B,D]))
pennant(1.68,.74,3.88,1.43,ink)
for j in range(13):
    a=tau*j/13
    chip(cos(a)-.33,sin(a)-.4,.129,.35,pick([D,E,B]),.81)
for i in range(5):
    a=pi*i/5
    pole((-.33-cos(a),-.4-sin(a),.223),(-.33+cos(a),-.4+sin(a),.22),.117,wood)
for i in range(18):
    x=R(-.84,.16);y=R(-.84,-.16)
    pole((x,y,.28),(x+.34,y,R(.91,2.15)),R(.126,.246),fire if y>-.53 else lemon,.008,n=5)
for i in range(32):chip(R(-.89,.84),R(-.41,.14),R(1.03,3.08),R(.012,.062),gold)
for i in range(6):
    box(-1.18+i*.43,1.11,.49,.41,.58,.94-i*.056,wood)
done('A seat at the fire',.02)
light=bpy.data.lights.new('Firelight','POINT');light.energy=419;light.color=(1,.24,.019);light.shadow_soft_size=.47
obj('Embers',light).location=(-.26,-.46,1.08)
between=[c for c in S.collection.children if c.name.startswith('10')]
pieces=[(start,'Origin',12.45),(merchant,'Merchant',10.65),(camp,'Camp',9.23)]
def show(fragment):
    for c,_,_ in pieces:c.hide_render=c!=fragment
    for c in between:c.hide_render=bool(fragment)
    for o in Gsky:o.hide_render=bool(fragment)
    S.render.film_transparent=bool(fragment)
Gsky=[sky,ground]+[o for o in S.collection.objects if o.name=='Splinters of other places']+[o for o in bpy.data.objects if o.name=='Splinters of other places']
show(None)
if '--pieces-only' not in sys.argv:draw('Realm',view,1920,1080)
for fragment,label,size in pieces:
    show(fragment);cam.data.ortho_scale=size
    cam.data.shift_y={start:.066,merchant:.084,camp:.041}[fragment]
    draw(label+'-piece',cam,840,680)
show(None)
S.camera=view;S.render.resolution_x=1920;S.render.resolution_y=1080
S.render.filepath='//Realm.png'
bpy.ops.wm.save_as_mainfile(filepath=str(dest/'Realm.blend'),compress=True)
