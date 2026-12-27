"""Last train / split-level station. Blender 4.4 background, no game or UI layer."""
from pathlib import Path
import json
station=Path(__file__).with_name('station.py').read_text(encoding='utf-8-sig')
exec(compile(station.split("group('12  |")[0],'station.py','exec'),globals())
exec(station[station.index('def bulb'):station.index('clock=fragment')],globals())
S.name='末班车站 · 暴雨前的天桥'
random.seed(147)
angle=math.radians(31)
yaw=math.radians(14)
center=V((0,0,3.1))
cam=camera('03 | Transfer from the concourse',center+V((-sin(yaw)*cos(angle),-cos(yaw)*cos(angle),sin(angle)))*140,center,50)
cam.data.type='ORTHO';cam.data.ortho_scale=1920/45;S.camera=cam
S.view_settings.exposure=.15
for o in S.objects:
    if o.type=='LIGHT':o.data.energy*=.315
S.world.node_tree.nodes.get('Background').inputs[0].default_value=(.031,.068,.135,1)
sun((-1.5,5,9),2.13,.16,(.25,.64,1))
navy=stone('Painted iron',(.022,.074,.089),.29,.42,False,.24)
zinc=stone('Steel edges',(.18,.263,.275),.17,.62,False,.26)
brick=stone('Glazed red earth',(.347,.067,.03),.31,.21,False,.31)
copper=stone('Brass frames',(.75,.376,.062),.21,.7,False,.18)
plank=stone('Varnish',(.62,.208,.061),.24,.12,False,.26)
window=glow('Distant blue hour',(.102,.523,.722),1.4)
tangerine=glow('Signal vermilion',(1,.063,.021),5.7)
brass=glow('Backlit brass',(1,.39,.108),1.65)
tube=glow('Sodium locker',(1,.599,.258),10)
neon=glow('Blue phosphor',(.12,.765,1),5.3)
void=stone('Tar',(.01,.013,.018),.32,.2,False,.15)
rose=glow('Terminal red',(1,.027,.123),2.43)
S.render.resolution_x=1920;S.render.resolution_y=1080;S.render.resolution_percentage=100
bpy.context.view_layer.update()
def xy(p):
    q=world_to_camera_view(S,cam,V(p))
    return [round(1920*q.x),round(1080*(1-q.y))]
def site(x,y,z=0):return xy((x,y,z))
def mark(x,y,z=0,off=74):
    i,j=site(x,y,z)
    return [i,j+off]
start=[(-18.9,.26,0),(-14.1,.28,0),(-10.81,.21,0)]
final=[(12.91,.32,0),(16.53,.55,0)]
h=5.55
up=start+[(-9.32,1,0),(-2.48,1,h),(1.4,1,h),(5.05,1,h),(11.9,1,0)]+final
lo=start+[(-8.31,-3.87,0),(-5.1,-4.45,0),(-.48,-4.68,0),(5.3,-4.49,0),(9.5,-3,0)]+final
data=dict(upper=list(map(xy,up)),lower=list(map(xy,lo)),stops=[[5],[4,6]],
    commonIndex=1,commonLabel=mark(-14.1,.28,0,92),goalLabel=mark(16.53,.55,0,102),
    labels=[[mark(1.4,1,h,76)],[mark(-5.1,-4.45,0,80),mark(5.3,-4.49,0,83)]])
print(data,flush=True)
(output/'station_path.json').write_text(json.dumps(data,indent=2),encoding='utf-8')

def lamp(x,y,z,height=3.35,c=cream,b=95):
    pole((x,y,z),(x,y,z+height),.075,navy,.044,n=8)
    pole((x,y,z),(x,y,z+.56),.163,zinc,.092,n=10)
    for H in (height-.18,height-.08,height):pole((x,y,z+H),(x,y,z+H+.067),.133,copper)
    pole((x,y,z+height),(x,y,z+height+.68),.181,c,.244,8)
    pole((x,y,z+height+.68),(x,y,z+height+.94),.327,navy,.023,8)
    for j in range(5):
        t=tau*j/5
        pole((x+.18*cos(t),y+.18*sin(t),z+height),(x+.25*cos(t),y+.25*sin(t),z+height+.7),.017,metal,n=5)
    bulb('Pool of lamp light',(x,y-.37,z+height+.06),b)
def guard(x1,x2,y,z,hei=.79,mat=metal,n=4):
    for j in range(n+1):
        x=x1+(x2-x1)*j/n
        box(x,y,z+hei*.5,.071,.076,hei+.04,mat)
    for t in (.28,.93):
        pole((x1,y,z+hei*t),(x2,y,z+hei*t),.047,mat,n=6)
def wire(p,q,d,r=.019,ma=void):
    a=V(p);b=V(q);prev=a
    for i in range(1,19):
        t=i/18;cur=a*(1-t)+b*t-V((0,0,d*4*t*(1-t)))
        pole(prev,cur,r,ma,n=5);prev=cur
def track(x1,x2,y,z):
    box((x1+x2)/2,y,z-.45,x2-x1,4.31,.47,tar)
    for x in range(int(x1*2),int(x2*2)):
        box(x*.5,y,z-.183,.23,3.37,.16,ebony)
    for sy in (y-1.13,y+1.13):
        box((x1+x2)/2,sy,z-.073,x2-x1,.155,.17,zinc)
        box((x1+x2)/2,sy,z+.024,x2-x1,.166,.04,zinc)

group('10  |  Under the elevated lines')
sky=glow('Far mist',(.044,.174,.294))
box(0,0,-64,300,440,.03,sky)
background=done('Blue mist from below');background.visible_shadow=False
for n in range(3):
    mat=glow('Distance '+str(n),[(.023,.124,.218),(.011,.063,.12),(.005,.024,.057)][n])
    windows=[[glow('Window '+str(n)+str(i),col) for i,col in enumerate([(.13,.45,.58),(.06,.217,.33),(.624,.334,.157),(.15,.22,.321)])]][0]
    x=-46
    while x<51:
        w=R(2.66,6.71);y=[57,40,23][n]+R(-3,4);z=[-19,-12,-5.5][n]+R(-5,6)
        box(x,y,z-23,w,w*.78,46,mat)
        box(x+.35,y,z+.1,w*.7,w*.56,R(.4,2),mat)
        if R(0,1)>.5:box(x-.42,y,z+.22,.11,.11,5,mat)
        for j in range(18):
            for i in range(int(w/.65)-1):
                if R(0,1)<.61:continue
                box(x-w*.5+.55+i*.65,y-.39*w-.03,z-1-j*.871,.214,.04,.31,pick(windows))
        x+=w+R(.17,.6)
for i in range(135):
    x=R(-29,29);y=R(-8,34);z=R(-27,-15)
    box(x,y,z,R(.074,.4),.12,.09,pick(windows))
far=done('After dark');far.visible_shadow=False;far.visible_diffuse=False
group('20  |  Long steel platform')
track(-38,38,6.18,-.72)
track(-38,38,11.32,-.82)
track(-39,41,-10.3,-1.08)
# Main platform with an inset maintenance pit under the stair.
box(0,-1.8,-.674,58,11.48,.92,dark)
for j in range(10):
    y=-6.926+j*1.14
    for i in range(-19,20):
        x=i*1.47+.735*(j%2)
        box(x,y,-.122,1.456,1.128,.236,pick(wet))
for edge in [-7.46,3.84]:
    box(0,edge,-.47,57,.311,.849,metal)
    box(0,edge,-.16,57,.34,.23,zinc)
    dy=1 if edge<0 else -1
    box(0,edge+dy*.55,.015,57,.165,.033,orange)
    box(0,edge+dy*.73,.014,57,.043,.03,paper)
    for i in range(-66,67):
        box(i*.398,edge+dy*.27,.014,.304,.174,.03,paper)
        if i%6==0:box(i*.398,edge+dy*.89,.017,.57,.106,.026,orange)
for i in range(-10,11):
    x=i*2.8
    box(x,-7.63,-.53,2.76,.147,.74,navy)
    if i%2==0:box(x,-7.739,-.48,.7,.069,.111,cold)
    box(x,-7.56,-1.59,.2,.43,2.5,metal)
    pole((x,-7.58,-1.94),(x+2.8,-7.58,-.91),.076,zinc)
    pole((x,-7.58,-1),(x+2.8,-7.58,-1.94),.076,metal)
box(0,-7.62,-2.02,57,.29,.35,void)
done('Paving and striped edges',.009)
for i in range(-2,6):
    x=3.21*i
    if not -9<x<11:continue
    for y in (-.42,2.56):
        box(x,y,h*.5-.32,.21,.23,h-.63,navy)
        box(x,y,.26,.49,.53,.57,zinc)
        for q in (-1,1):
            pole((x,y,h-2.1),(x+q*1.49,y,h-.57),.087,metal)
        for z in (.48,.65,2.41):box(x,y,z,.32,.34,.11,orange if z==.65 else zinc)
# Service pipes behind the platform
for z in (.48,.82,1.39):pole((-4,2.91,z),(7,2.91,z),.093,navy)
done('Columns of the bridge',.029)
group('25  |  The pedestrian overpass')
reset()
for j in range(8):
    box(1.29,-.188+j*.526,h-.12,7.81,.504,.24,pick(wet))
for y in [-.422,3.69]:
    box(1.29,y,h-.31,7.9,.21,.58,navy)
    box(1.29,y-.132,h-.269,7.9,.061,.058,neon if y<0 else copper)
    box(1.29,y+.13,h+.013,7.76,.084,.037,orange)
    guard(-2.58,5.14,y,h,.58 if y<0 else 1.25,zinc,9)
for k in range(11):
    x=-2.59+k*.704
    pole((x,-.595,h-.089),(x+.68,-.595,h-.48),.034,zinc)
    pole((x,-.595,h-.48),(x+.68,-.595,h-.089),.034,zinc)
for sign,x0 in ((1,-9.32),(-1,11.9)):
    for i in range(21):
        x=x0+sign*(i+.5)*6.84/21
        top=h*(i+1)/21
        box(x,1.09,top-.236,.327,2.95,.472,navy)
        box(x,1.09,top+.01,.34,2.95,.056,pick(wet))
        box(x-sign*.147,1.09,top+.024,.041,2.96,.043,paper)
        if i%4==1:box(x-sign*.172,1.09,top-.13,.042,2.44,.057,cream)
    for y in (-.43,2.59):
        for j in range(8):
            x=x0+sign*6.84*j/7;z=h*j/7
            pole((x,y,z-.14),(x,y,z+.93),.049,zinc,n=6)
        for z,m,r in [(-.19,metal,.19),(.03,orange,.043),(.93,zinc,.055)]:
            pole((x0,y,z),(x0+6.84*sign,y,z+h),r,m,n=6)
    for t in (.24,.58,.88):
        bulb('Step light',(x0+sign*6.84*t,1,h*t+.81),31,(.42,.73,1))
done('Two flights of steps and the high road',.016)
lamp(-2.37,3.45,h,2.55,cream,141);lamp(4.96,3.48,h,2.55,cream,141)
done('Lamps of the overpass',.008)
# Red call box
reset(tr(1.62,2.636,h)@rot(0,0,-.194)@scale(.456))
box(0,0,4.25,4,3.32,8.5,red)
for side in [-1,1]:
    box(0,side*1.68,4.4,3.28,.131,5.26,glazing)
    box(side*2.02,0,4.4,.142,2.59,5.26,glazing)
    for z in [2.41,3.89,5.43,6.97]:
        box(0,1.8*side,z,3.44,.15,.142,red)
        box(2.12*side,0,z,.147,2.74,.142,red)
    box(2.11*side,0,4.4,.16,.129,5.4,red)
    box(1.02*side,-1.82,4.4,.139,.175,5.4,red)
box(0,0,8.47,4.72,3.962,.38,metal)
box(0,0,8.89,4.16,3.49,.641,red)
box(0,-1.69,7.68,3.35,.161,.79,cream)
box(0,0,.183,4.621,3.72,.38,metal)
box(-.25,-1.86,4.89,1.15,.32,1.81,metal)
box(-.58,-2,4.98,.31,.41,1.67,onyx)
for z in [4.34,5.611]:box(-.58,-2.01,z,.681,.474,.44,onyx)
for i in range(3):
    for j in range(3):box(.03+i*.153,-2.048,4.53+j*.162,.092,.07,.099,cream)
done('Disconnected call box',.026)
bulb('Telephone light',(1.38,1.38,h+1.83),187,(1,.24,.13))
group('30  |  Ticket office and iron shed')
# One edge of a nineteenth-century platform hall. 
for i in range(4):
    x=-25+i*4.89
    for y in (1.1,8.48):
        box(x,y,3.52,.21,.26,7.23,navy)
        box(x,y,.43,.43,.48,.96,zinc)
        for sign in (-1,1):
            pole((x,y,4.63),(x+1.81*sign,y,6.76),.069,navy)
        for z in (.79,.97,4.55,6.45):box(x,y,z,.35,.4,.105,copper)
    for sign in (-1,1):
        pole((x,4.77,8.36),(x,4.77+4.5*sign,6.86),.147,metal)
        pole((x,4.77,6.47),(x,4.77+4.5*sign,6.86),.078,metal)
    for y in (2.75,4.78,6.47):box(x,y,7.23,.155,.124,1.27,zinc)
for i in range(32):
    x=-25+i*.482
    for j in (-1,1):
        t=tr(x,4.77+2.273*j,7.62)@rot(-j*.321,0,0)
        box(0,0,0,.461,4.79,.147,navy if i%6!=1 else metal,t)
        box(.205,0,.09,.062,4.82,.093,zinc,t)
for y,z in ((.22,6.82),(4.77,8.36),(9.26,6.82)):
    box(-17.51,y,z,15.69,.25,.217,metal)
box(-17.51,.15,6.69,15.42,.082,.069,neon)
for x in (-21,-17,-12.08):
    box(x,1.8,6.42,2.72,.52,.18,cream)
    bulb('Sheltered warm air',(x,1.73,5.34),386)
for i in range(26):
    x=-25+i*.594
    pole((x,.24,6.1),(x+.584,.24,6.76),.038,metal)
    pole((x,.24,6.76),(x+.584,.24,6.1),.038,metal)
box(-17.51,.24,6.09,15.59,.132,.098,zinc)
done('West train shed',.017)
# Enamel station clock at the broken end of the canopy.
reset(tr(-11.27,.01,5.04)@rot(0,0,-.196))
box(0,0,1.06,.12,.18,.69,metal)
pole((0,.19,0),(0,-.21,0),.895,metal,n=36)
pole((0,-.211,0),(0,-.267,0),.845,copper,n=36)
pole((0,-.274,0),(0,-.29,0),.794,glazing,n=36)
for j in range(12):
    theta=j*tau/12
    pole((.603*cos(theta),-.33,.603*sin(theta)),(.739*cos(theta),-.33,.739*sin(theta)),.026,navy,n=6)
pole((0,-.35,0),(-.31,-.35,.45),.038,void,n=8)
pole((0,-.35,0),(.37,-.35,.21),.045,void,n=8)
orb((0,-.39,0),.062,void)
done('Ten before two',.012)
reset(tr(-14.12,2.6))
box(0,0,1.89,4.83,2.68,3.81,navy)
box(0,-1.36,2.22,4.5,.083,1.96,glazing)
for j in range(5):
    x=-2.21+j*1.107
    box(x,-1.46,2.24,.082,.115,2.16,copper)
    if j in (0,2,4):box(x,-1.47,1.64,.14,.166,3.24,metal)
for z in (1.29,2.82,3.18):box(0,-1.53,z,4.8,.112,.101,metal)
for x in (-1.06,1.06):
    box(x,-1.56,1.98,.517,.114,.714,tar)
    for j in range(3):box(x,-1.63,2.2-j*.125,.386,.043,.029,cream)
box(0,-1.58,1.29,5.24,.78,.12,plank)
for j in range(10):box(-2.141+j*.48,-1.41,.623,.451,.136,1.03,verd)
box(0,0,3.83,5.21,2.94,.28,metal)
box(0,-1.51,3.54,4.97,.34,.71,copper)
box(0,-1.76,3.54,4.75,.23,.481,cream)
for j in (-1,1):
    box(j*1.91,-1.92,3.53,.43,.06,.49,rose)
    box(j*1.51,-1.92,3.53,.12,.06,.49,red)
for j in range(9):
    box(-.91+.23*j,-1.91,3.53,.1,.03,.31,navy)
done('Art deco ticket windows',.022)
bulb('Box office amber',(-14.26,.43,2.17),242)
for i in range(5):
    x=-19.62+i*.55
    box(x,.45,.75,.285,1.89,1.47,metal)
    box(x,.42,1.500,.291,1.95,.084,zinc)
    box(x,-.499,1.24,.147,.047,.135,tangerine if i!=1 else cold)
box(-18.54,2.24,2.07,3.64,.17,3.43,navy)
for i in range(3):box(-19.63+i*1.06,2.13,2.53,.95,.11,1.83,[window,rose,brass][i])
done('Entry gates',.031)
group('35 | Way below the bridge')
reset(tr(-5.13,-2.49)@rot(0,0,-.13)@scale(.488))
for bx,by,bz,w,H,m,t in [(-1.39,.06,0,5,2.91,orange,-.17),(-1.42,.04,2.98,4.4,2.67,red,.17),(-1,.05,5.66,3.47,1.99,paper,-.22),(2.88,-.5,0,3.5,4.44,verd,-.23),(1.24,-2.59,0,3.21,1.94,orange,.12)]:
    T=tr(bx,by,bz)@rot(0,0,t)
    box(0,0,H*.5,w,1.84,H,m,T)
    box(0,0,H*.58,w+.073,1.908,.124,metal,T)
    for side in [-1,1]:
        box(w*.321*side,0,H*.5,.277,1.967,H+.092,tar,T)
        box(w*.321*side,-1,H*.58,.316,.138,.406,paper,T)
        box(side*.53,0,H+.22,.16,.19,.54,metal,T)
    box(0,0,H+.47,1.24,.21,.181,metal,T)
    box(0,-1,H*.58,.55,.19,.42,paper,T)
for j in range(13):
    p0=R(-4,-.55);q=R(-3.58,-1.81)
    pole((p0,q,.03),(p0,q,R(.144,.696)),.32,pick([orange,glazing]),n=14)
done('Suitcases',.032)
bulb('Lost property',(-6.84,-4,2.76),168)
lamp(-7.69,-2.3,0,3.34,cream,194)
done('Lost luggage lamp',.014)
reset(tr(5.35,-2.49)@rot(0,0,-.09)@scale(.596))
for j in range(5):
    box(0,-1.12+j*.58,1.59,8.11,.49,.274,plank)
    box(0,1.35+j*.108,2+j*.53,8.11,.261,.482,orange)
for side in [-1,1]:
    box(side*3.32,1.79,2.24,.344,.49,4.5,verd)
    box(side*3.32,-1.12,.77,.422,.421,1.55,verd)
    box(side*3.32,-1.17,2.04,.342,.371,1,verd)
    box(side*3.32,.11,2.53,.494,3.15,.343,verd)
box(-2,0,2.21,2.23,1.49,.91,red)
box(-2,-1,1.25,2.21,.34,2.17,red)
done('Bench with a lost scarf',.027)
lamp(8.05,-1.5,0,3.31,cream,269)
bulb('Waiting',(5.99,-3.67,3),129)
for x in (-1.54,-.33,.88):
    box(x,-1.42,1.54,1.15,.96,3.02,red if x<0 else verd)
    box(x,-1.92,1.94,.987,.046,1.73,window)
    for j in range(5):
        box(x,-1.966,1.1+.326*j,.997,.061,.051,void)
        for k in range(4):
            box(x-.35+k*.234,-1.977,1.26+.325*j,.117,.087,.231,pick([paper,navy,verd,red]))
    box(x,-1.963,.66,.61,.062,.245,metal)
    box(x+.25,-1.963,.876,.11,.062,.139,cold)
bulb('Vending machine',(-.74,-2.95,1.81),116,(.12,.65,1))
done('Soda machines and a lamp',.009)
group('38 | Bank of light beyond the footbridge')
for x in range(-30,31,6):
    box(x,14.4,1.8,.36,.45,6.92,metal)
    for s in (-1,1):pole((x,14.4,2.46),(x+2.81*s,14.4,5.58),.087,metal)
    box(x+1,14.83,1.29,5.21,.43,3.18,metal)
    for i in range(7):
        box(x-1.22+i*.726,14.553,1.44,.606,.18,2.16,pick([brass,window,metal]))
    box(x,14.42,5.31,3.36,.183,.117,window)
    box(x,15.4,-1.29,6,3.19,1.36,navy)
box(0,14.4,5.77,61,.45,.31,metal)
for x in (-19,-8,5.2,19):
    box(x,12.4,5,.193,.211,12,navy)
    box(x,11.2,8.43,.172,2.8,.22,zinc)
for x,u in [(-19,-8),(-8,5.2),(5.2,19)]:
    for y in (11,11.85):wire((x,y,8.41),(u,y,8.41),.69)
done('Opposite bank and high wires',.011)
# Reuse the exact carriage model from the front-facing battle, without its floating plinth.
car=fragment("group('32  /","done('Scarlet interurban'").replace("tr(-.86,.43,0)@rot(0,0,-.22)","tr(16.61,6.2,-.72)@scale(1.51)")
exec(car,globals())
for s in (-1,1):
    for i in range(10):
        x=(i-4.5)*.945
        box(x,s*1.431,3.23,.038,.044,1.23,metal)
        box(x,s*1.44,3.74,.885,.044,.119,metal)
    for k in range(2):box(0,s*1.421,2.52+k*1.346,9.72,.034,.065,metal)
for x in (-4.23,4.23):
    box(x,-1.55,2.45,1.04,.085,2.84,red)
    for sign in (-1,1):
        box(x+.242*sign,-1.6,2.51,.46,.04,2.54,brick)
        box(x+.242*sign,-1.635,3,.345,.044,1.17,cream)
        box(x+.141*sign,-1.657,2,.024,.064,.41,copper)
    box(x,-1.57,1.03,1.19,.29,.092,paper)
done('Scarlet interurban',.041)
for x in (10.9,14.5,19.6,22.38):
    bulb('Light in the carriage',(x,3.13,3.82),266)
bulb('Waiting by the train',(16.8,.34,3.36),307,(.39,.846,1))
lamp(21.3,2.16,0,3.41,cream,229)
lamp(13.01,2.76,0,3.67,cream,159)
done('Arrival lamps',.01)
for x in (10.31,23.11):
    box(x,8.5,4,.122,.164,10.74,metal)
    box(x,7.04,8.57,.173,3.8,.124,zinc)
    pole((x,8.48,6.45),(x,5.23,8.57),.066,metal)
for y in (5.74,6.44):
    wire((10.31,y,8.63),(23.11,y,8.63),.316)
    wire((10.31,y,8.63),(-6.91,y,8.61),.456)
done('Arrival wires')
group('55  |  Foreground')
for x in (-16,-8,2.5,12.63,22.11):
    box(x,-13.64,-.42,.284,.42,8.44,navy)
    for j in range(7):
        box(x,-13.64,-1.257+j*.811,.363,.511,.093,metal)
    box(x,-13.65,3.7,.63,.91,.74,navy)
    box(x,-13.661,3.74,.71,.961,.141,orange)
    box(x,-13.61,3.43,.732,1.05,.11,void)
for a,b in [(-16,-8),(-8,2.5),(2.5,12.63),(12.63,22.11)]:
    for z in (3.21,2.74,1.32):wire((a,-13.38,z),(b,-13.38,z),.72,.032,void)
for i in range(370):
    x=R(-29,29);y=R(-15,10);z=R(.3,9)
    pole((x,y,z),(x-.053,y,z-.24),R(.002,.007),window,n=4)
done('Copper and drizzle')
S.use_nodes=True
tree=S.node_tree;tree.nodes.clear()
layers=tree.nodes.new('CompositorNodeRLayers')
blur=tree.nodes.new('CompositorNodeGlare');blur.glare_type='FOG_GLOW';blur.quality='HIGH'
if blur.inputs.get('Strength'):blur.inputs['Strength'].default_value=.34
if blur.inputs.get('Threshold'):blur.inputs['Threshold'].default_value=1.4
final=tree.nodes.new('CompositorNodeComposite')
tree.links.new(layers.outputs['Image'],blur.inputs['Image'])
tree.links.new(blur.outputs['Image'],final.inputs['Image'])
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for d in prefs.devices:d.use=d.type=='OPTIX'
    S.cycles.device='GPU'
draft='draft' in sys.argv
S.cycles.samples=4 if draft else 11
S.render.resolution_percentage=62 if draft else 100
S.render.filepath='//Station-route.png'
bpy.context.preferences.filepaths.save_version=0
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.shading.color_type='MATERIAL'
if not draft:
    bpy.ops.wm.save_as_mainfile(filepath=str(output/'Station-route.blend'),compress=True)
S.render.filepath=str(output/'Station-route.png')
bpy.ops.render.render(write_still=True)
