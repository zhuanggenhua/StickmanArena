"""雾隐山道.  Build in Blender 4.4 background mode with --python mist_pass.py."""
from pathlib import Path
import json
base=Path(__file__).resolve().parent
src=(base.parent/'studio.py').read_text(encoding='utf8').split("include('world')")[0]
exec(compile(src.replace("root=Path(__file__).resolve().parent","root=base.parent"),'studio.py','exec'),globals())
from bpy_extras.object_utils import world_to_camera_view
for o in (main,detail,route):bpy.data.objects.remove(o,do_unlink=True)
plan=json.loads((base/'passage_path.json').read_text(encoding='utf8'))
legs={q['key']:q['points'] for q in plan['legs']}
random.seed(478)
S.name='雾隐山道 · 青岚'
S.render.image_settings.color_mode='RGB'
W,H=S.render.resolution_x,S.render.resolution_y=plan['width'],plan['height']
S.view_settings.exposure=.11
px=21
pitch=radians(27)
def P(x,y,z=0):return V(((x-W/2)/px,((H/2-y)/px-z*cos(pitch))/sin(pitch),z))
cam=camera('雾山长卷',(0,-221,221*tan(pitch)),(0,0,0),40)
cam.data.type='ORTHO';cam.data.ortho_scale=W/px;S.camera=cam
bpy.context.view_layer.update()
def height(y):return (597-y)*.017
def point(x,y):return P(x,y,height(y))
for leg in legs.values():
    for x,y in leg:
        u,v,_=world_to_camera_view(S,cam,point(x,y))
        assert abs((1-v)*H-y)<.03 and abs(u*W-x)<.03
sk=next(o for o in S.objects if o.type=='LIGHT')
sk.data.energy=3.8;sk.data.color=(.53,.83,1);sk.data.angle=.14
sk.rotation_euler=(-V((-.63,7.47,8.6))).to_track_quat('-Z','Y').to_euler()
sun((3,-3,6),2.25,.43,(1,.684,.48))
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.21,.27,.34,1)
def paint(n,c,grain=.5):return stone(n,c,.77,0,False,grain)
ink=paint('Inkstone',(.008,.018,.032))
coal=paint('Stone in shade',(.016,.039,.055))
bas=paint('Cobalt shale',(.036,.074,.082))
cloud=paint('Lichen',(.081,.161,.155))
top=paint('Edge grass',(.101,.214,.166))
moss=paint('Footpath moss',(.223,.33,.144))
wood=paint('Burnt timber',(.066,.027,.019))
cedar=paint('Cedar',(.151,.062,.028))
red=paint('Scarlet',(.558,.042,.018))
lacquer=paint('Lacquer',(.201,.015,.009))
brass=stone('Cast bronze',(.696,.343,.069),.44,.57,False,.27)
white=paint('Whitewash',(.49,.47,.37))
rope=paint('Aged rope',(.34,.232,.106))
bamboos=[paint('Bamboo',t) for t in [(.035,.114,.065),(.011,.05,.036),(.072,.166,.102)]]
maples=[paint('Autumn',t) for t in [(.329,.016,.005),(.603,.051,.012),(.916,.124,.01),(.902,.251,.019)]]
slabs=[paint('Quartz',shade((.359,.392,.356),r)) for r in [.76,.82,.94,1.06,1.17]]
planks=[paint('Fir plank',shade((.537,.336,.177),r)) for r in [.76,.86,.97,1.01,1.14]]
paper=glow('Paper lamp',(1,.375,.071),2.36)
ripe=glow('Ember silk',(1,.115,.023),1.78)
beam=glow('First lights',(.934,.41,.085),3.3)
shoji=glow('Shoji',(1,.525,.188),1.074)
moon=glow('Moon',(1,.915,.643),3.8)
def far(name):
    o=done(name);o.visible_shadow=False;o.visible_diffuse=False;o.visible_glossy=False
def skyfield(name,jitter=0):
    m=startmat(name,(.121,.43,.528))
    pos=node('ShaderNodeTexCoord',-2400,370).outputs['Window']
    xyz=node('ShaderNodeSeparateXYZ',-2099,650);bind(xyz.inputs[0],pos)
    x,y=xyz.outputs[:2]
    co=node('ShaderNodeVectorMath',-2163,133);co.operation='MULTIPLY';bind(co.inputs[0],pos);bind(co.inputs[1],(5.6,4.,0.))
    n=noise(co.outputs[0],3.3,7.,.53,-1840,12)
    f=mathn('SUBTRACT',n,.5,-1630,91)
    f=mathn('MULTIPLY',f,jitter,-1360,100)
    yp=mathn('ADD',y,f,-1060,100)
    return m,x,yp
def gradient(a,arr):
    c=(*arr[0][1],1)
    for i,(v,b) in enumerate(arr[1:]):
        k=mapn(a,arr[i][0],v,0,1,-802+220*i,-250*i)
        c=mix(k,c,(*b,1),-660+220*i,200)
    return c
def emit(col):
    sh=node('ShaderNodeEmission',940,238)
    bind(sh.inputs[0],col);bind(out.inputs[0],sh.outputs[0])
def flat(points,z,m):add([P(x,y,z) for x,y in points],[tuple(range(len(points)))],m)
def polygon(points,z,m):add([P(x,y,z) for x,y in points],[(0,i,i+1) for i in range(1,len(points)-1)],m)
group('01 • Mountain dusk')
sky,X,Y=skyfield('Crescent twilight',.23)
skycolor=gradient(Y,[(0,(.13,.278,.309)),(.54,(.24,.556,.575)),(.73,(.932,.68,.428)),(.82,(.312,.57,.599)),(1,(.018,.081,.145))])
dx=mathn('SUBTRACT',X,4510/W,-1202,-970)
dx=mathn('MULTIPLY',dx,W/H,-994,-960)
dy=mathn('SUBTRACT',Y,1-148/H,-946,-1180)
q=mathn('ADD',mathn('MULTIPLY',dy,dy,-695,-1145),mathn('MULTIPLY',dx,dx,-695,-920),-446,-957)
emit(mix(mathn('POWER',mapn(q,0,.107,1,0,-170,-880),6,30,-970),skycolor,(3.14,2.31,1.14,1),541,395))
flat([(-1,1083),(6721,1083),(6721,-1),(-1,-1)],-150,sky)
polygon([(4510+103*cos(i*tau/96),148+103*sin(i*tau/96)) for i in range(96)],-148,moon)
far('Moonrise')
def ridge(x,y,w,h,m,z):
    p=[(x-w/2,y+300)]
    n=ceil(w/24)
    wave=R(0,5)
    for i in range(n+1):
        f=i/n
        dh=cos((f-.5)*pi)**1.75
        dy=dh*h*(1+.094*sin(f*22+wave)+.039*cos(f*43+wave)+R(-.046,.046))
        p.append((x+w*(f-.5),y-dy))
    p.append((x+w/2,y+300))
    flat(p,z,m)
for n,(t,b,topY,baseY) in enumerate([((.098,.272,.35),(.512,.849,.873),120,370),((.035,.115,.165),(.28,.604,.602),219,510),((.011,.057,.094),(.189,.416,.416),281,810),((.005,.022,.037),(.114,.267,.333),321,1079)]):
    m,x,y=skyfield('Mountain haze %d'%n,.22)
    emit(gradient(y,[(1-(baseY+90)/1080,b),(1-baseY/1080,shade(b,.88)),(1-topY/1080,t)]))
    z=-132+n*15
    flat([(-1,1090),(6722,1090),(6722,baseY),(-1,baseY)],z-2,m)
    x=-181
    while x<7180:
        h=R(.39,1.34)*(baseY-topY)
        if 4040<x<4990:h*=.66
        ridge(x,baseY+21,R(300,1421),h,m,z+R(.1,2))
        x+=R(200,536)
    far('Veils • %d'%n)

group('02 • Far towers')
def silhouette(x,y,w,floors,col,z):
    m=glow('Distant roofline',col)
    for l in range(floors):
        a=w*(1-l*.095)
        top=y-a*.49
        flat([(x-a*.56,y+(0 if l else 360)),(x+a*.56,y+(0 if l else 360)),(x+a*.56,top),(x-a*.56,top)],z,m)
        for j in range(int(a/16)):
            if random.random()<.36:
                u=x-a*.48+j*15.4
                flat([(u,y-4),(u+6,y-4),(u+6,y-11),(u,y-11)],z+.1,shoji)
        flat([(x-a,top-23),(x-a*.81,top-13),(x-a*.33,top-33),(x,top-a*(.72 if l==floors-1 else .39)),(x+a*.33,top-33),(x+a*.81,top-13),(x+a,top-23),(x+a*.76,top+4),(x-a*.76,top+4)],z+.08,m)
        y=top-.21*a
    flat([(x-1,y),(x+1,y),(x,y-a*1.04)],z+.15,m)
for x,y,r,f in [(812,338,86,4),(1089,343,55,3),(2641,389,108,4),(2860,429,78,2),(3140,402,61,4),(3240,404,73,3),(4070,409,122,5),(4740,387,54,3),(5750,527,70,3),(6090,338,87,5)]:
    silhouette(x,y,r,f,(.023,.092,.117),-109)
far('Village through clouds')
group('03 • Ravines')
def cliff(x,y,r,basez,m):
    n=7
    vv=[];ff=[]
    for h,a in [(0,.71),(-r*.53,1),(-r*2.7,.86),(-35,.66)]:
        for j in range(n):
            t=tau*j/n+.14
            rr=R(.84,1.04)*r*a
            vv.append((rr*cos(t),rr*sin(t),h+R(-.15,.15)))
    for j in range(3):
        for i in range(n):
            u,v=j*n+i,j*n+(i+1)%n
            ff.extend([(u,v,u+n),(v,v+n,u+n)])
    add(vv,ff+[tuple(range(n))],m,tr(*P(x,y,basez))@rot(0,R(-.18,.18),R(-.3,.3)))
for u,v in [(-100,415),(1003,1480),(2230,2710),(3090,3800),(3890,4170),(5100,5460),(5880,6160),(6600,6910)]:
    for i in range(8):
        x=R(u,v);y=R(245,492)
        cliff(x,y,R(1.7,6.4),-27,pick([bas,coal,ink]))
done('Cliffs in shadow')
drop=glow('Falling water',(.234,.553,.606))
foam=glow('Sun on spray',(.517,.91,.945))
teal=glow('Blue gullies',(.065,.272,.322))
for center,width,topY in [(1630,270,190),(2000,106,295),(4930,114,165)]:
    for side in [-1,1]:
        for j in range(4):
            cliff(center+side*(width*.5+35+j*25),topY+R(-86,28),R(3.1,5.7),-47,pick([cloud,bas,coal]))
    done('Headwaters')
    for j in range(24):
        x=center+width*(j/24-.5)+R(-4,4); d=width/24
        sy=topY+R(2,36)
        flat([(x,sy),(x+d*1.11,sy),(x+d*1.14,sy+81),(x+d*1.8+R(0,23),1134),(x-14,1134)],-45+R(0,1),pick([drop,teal,drop]))
        flat([(x,sy-2),(x+d,sy),(x+R(0,8),sy+R(74,477))],-43,foam)
    for j in range(58):
        x=center+R(-.5,.5)*width;y=R(topY,970)
        flat([(x,y),(x+R(.7,3.4),y),(x+3,y+R(22,256))],-42.8,foam)
    far('Silk falls')
group('04 • Cedar spans and stepping stones')
forks=[legs['veteran'][4:],legs['supplies'][4:],legs['arrows'][3:],legs['cave'][3:]]
routes=[[[-75,636],*legs['outpost'],*legs['veteran'][1:5]],forks[0],forks[1],[*legs['pass'],*legs['shop'][1:],*legs['arrows'][1:4]],forks[2],forks[3],[*legs['last'],*legs['summit'][1:],[6830,470]]]
def ty(path,x):
    for (u,y),(v,w) in zip(path,path[1:]):
        if u<=x<=v:return y+(w-y)*(x-u)/(v-u)
    return path[-1][1] if x>path[-1][0] else path[0][1]
def stair(path,x,s=0):
    a=point(x,ty(path,x))
    a.y-=s/(px*sin(pitch))
    return a
def block(path,x0,x1,y0,y1,depth,m,drop=0):
    vv=[stair(path,x,y)-V((0,0,zz)) for zz in (drop,drop+depth) for x,y in [(x0,y0),(x1,y0),(x1,y1),(x0,y1)]]
    add(vv,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m)
def move(p,z):return p+V((0,0,z))
def ropes(a,b,r,m,slack=.8):
    last=a
    for j in range(1,10):
        k=j/9;pt=move(a+(b-a)*k,-4*k*(1-k)*slack)
        pole(last,pt,r,m,n=7);last=pt
for idx,path in enumerate(routes):
    lo,hi=path[0][0],path[-1][0]
    bridge=idx in (1,5)
    width=78 if bridge else 95
    if not bridge:
        for (u,_),(v,_) in zip(path,path[1:]):block(path,u,v,-12,55,38,ink,1)
        for x in range(lo+13,hi,52):
            p=stair(path,x,33)
            y=ty(path,x)
            cliff(x,y+48,R(2.41,4.22),p.z-3.35,pick([ink,ink,coal,bas]))
            if (x//52)%2==0:cliff(x+21,y+105,R(1.11,2.41),p.z-2.13,pick([ink,bas,coal]))
        done('Rough walls %d'%idx)
    for (a,_),(b,_) in zip(path,path[1:]):
        span=b-a
        block(path,a,b,-width,width,.84,wood if bridge else coal,.42)
        block(path,a,b,width-10,width+4,.44,cedar if bridge else bas,.41)
        if bridge:
            count=ceil(span/31)
            for j in range(count):
                block(path,a+j*span/count+.85,a+(j+1)*span/count,-width-R(0,6),width+R(0,6),.47,pick(planks))
        else:
            for k in range(3):
                count=max(1,round(span/R(51,124)))
                for j in range(count):
                    block(path,a+j*span/count+.56,a+(j+1)*span/count-.56,-width+2*width*k/3+.7,-width+2*width*(k+1)/3-.7,.48,pick(slabs))
    done('Ridge way %d'%idx,.045)
    if bridge:
        for side in (-1,1):
            count=ceil((hi-lo)/157)
            for j in range(count+1):
                p=stair(path,lo+j*(hi-lo)/count,side*(71 if not(idx==5 and side<0 and (j<=2 or j>=count-2)) else 8))
                h=2.45 if side<0 else .89
                if j in [0,count]:h+=.53
                box(*move(p,(h-3)/2),.48,.48,h+3,wood)
                box(*move(p,h),.53,.53,.22,brass)
                for t in [0,.15,.33]:
                    box(*move(p,h-.46-t),.55,.55,.12,rope)
                if j:
                    ropes(move(previous,lastheight-.53),move(p,h-.53),.093,rope,.75 if side<0 else .46)
                    ropes(move(previous,-1.14),move(p,-1.14),.19,wood,1.28)
                previous=p;lastheight=h
        done('Rope suspension %d'%idx,.024)
    else:
        for j in range(int((hi-lo)/6)):
            x=R(lo,hi);p=stair(path,x,pick([-1,1])*R(83,98))
            chip(*p,R(.09,.53),pick([top,cloud,moss,bas]))
            if j%2==0:
                for i in range(8):
                    v=p+V((R(-.43,.43),R(-.45,.45),0));u=v+V((R(-.62,.62),R(-.77,.77),R(.28,.92)))
                    add([v+V((-.1,0,0)),v+V((.1,0,0)),u],[(0,1,2)],pick([top,moss,cloud]))
        done('Moss on the edge %d'%idx)
group('05 • Path lanterns')
def lamp(p,c=(1.,.274,.046),power=458):
    d=bpy.data.lights.new('Lantern glow',type='POINT')
    d.energy=power;d.shadow_soft_size=1.06;d.color=c
    o=obj('Ember',d);o.location=p
def lantern(p,size=1):
    orb(p,.67*size,ripe,1.338,14)
    orb(p,.682*size,paper,.884,14)
    for j in (-1,1):pole(move(p,j*.68*size),move(p,j*.89*size),.454*size,ink,n=14)
    pole(move(p,-.88*size),move(p,-1.47*size),.046*size,red,.115*size)
    lamp(p+V((0,-.27,-.61)),power=594*size)
def lightpost(p,h=5.2):
    box(*move(p,h*.46),.35,.35,h*1.08,wood)
    box(*move(p,h-.18),.57,.51,.41,cedar)
    box(*move(p+V((.52,0,0)),h),2.56,.31,.31,wood)
    pole(move(p,h-1.38),move(p+V((1.28,0,0)),h),.124,cedar)
    line=p+V((1.49,0,0))
    pole(move(line,h),move(line,h-1.12),.046,brass)
    lantern(move(line,h-1.88),1.18)
    for k in [-1,1]:box(*move(p,h+k*.54-1.03),.42,.42,.25,rope)
for n,x in [(0,485),(0,1215),(1,1505),(1,2116),(2,1650),(2,2260),(3,2515),(3,3195),(3,3790),(4,4185),(4,4928),(5,5015),(6,5520),(6,5950)]:
    p=stair(routes[n],x,-69)
    lightpost(p,R(4.1,6.4))
done('Paper lanterns',.025)
group('06 • Bamboo and maple')
def bamboo(origin,h):
    curve=R(-.25,.25)
    def node(t):return origin+V((t*h*curve,0,t*h))
    n=int(h/2.34)
    w=R(.142,.334)
    t=pick(bamboos)
    for j in range(n):
        p=node(j/n);end=node((j+1)/n)
        pole(p,end,w,t,n=7)
        pole(p,move(p,.103),w*1.16,pick([bamboos[2],top,cloud]),n=7)
        if j/n<.26 or R(0,1)<.55:continue
        direction=pick([-1,1])
        q=p+V((R(1.52,3.51)*direction,R(-1.35,1.12),R(.16,2.36)))
        pole(p,q,.048,t,.01,n=4)
        for k in range(12):
            r=p+(q-p)*R(.34,1.11)
            end=r+V((R(.12,2.3)*direction,R(-.59,.492),R(-1.61,.87)))
            mid=r+(end-r)*.47
            add([r,move(mid,.22),end,move(mid,-.079)],[(0,1,2,3)],pick(bamboos+[top]))
for x,w,n in [(44,200,58),(563,117,19),(1062,188,56),(2270,128,21),(3990,74,19),(5273,158,37),(5902,106,23),(6700,134,31)]:
    for i in range(n):
        bamboo(P(x+R(-w,w),R(385,604),R(-23,-7)),R(13,38))
    done('Grove · %d'%x)
for x in [34,1182,3060,3985,5524,6663]:
    for i in range(13):
        bamboo(P(x+R(-141,141),R(1370,1550),-3),R(21,35))
    done('Near bamboo %d'%x)
def maple(origin,h,s):
    elbow=origin+V((s*h*.17,0,h*.49))
    pole(origin,elbow,h*.097,wood,h*.047,n=7)
    for i in range(11):
        u=i/11
        end=elbow+V((h*(u-.44)*1.52,R(-1.9,1.6),h*R(.19,.68)*(1.37-abs(u-.46))))
        hinge=elbow+(end-elbow)*.49+V((R(-1,1),R(-.5,1),R(-1,1)))
        pole(elbow,hinge,h*.032,wood,h*.019,n=7)
        pole(hinge,end,h*.019,cedar,.04,n=6)
        col=pick(maples[:2])
        orb(end,h*.166,col,.475,8)
        for k in range(24):
            v=V((h*.238*R(-1,1),R(-2,2),R(-1.05,1.16)))
            chip(*(end+v),R(.25,.96),pick([*maples[:3],maples[3] if v.z>0 else col]))
        for k in range(85):
            p=end+V((h*.292*R(-1,1),R(-2.91,1.84),R(-1.62,1.26)))
            a=R(0,3.14)
            add([(0,0,0),(.18,0,.17),(.42,0,0),(.13,0,-.178)],[(0,1,2,3)],pick(maples),tr(*p)@rot(a,.67,a))
for x,y,z,h,s in [(363,537,-6,14,1),(2137,310,-9,12,-1),(3170,450,-15,13,-1),(5171,419,-12,13,1),(5942,413,-3,12,-1),(6684,321,-7,12,-1)]:
    maple(P(x,y,z),h,s)
    done('Scarlet fan %d'%x)
for path in routes:
    for i in range(int((path[-1][0]-path[0][0])*.22)):
        x=R(path[0][0],path[-1][0])
        if all(abs(x-j)>340 for j in [363,2137,3170,5171,5942,6684]):continue
        p=move(stair(path,x,R(-88,88)),.061)
        a=R(-3.14,3.14)
        add([(0,0,0),(.15,.12,0),(.41,0,0),(.15,-.12,0)],[(0,1,2,3)],pick(maples[1:]),tr(*p)@rot(.26,0,a))
done('Fallen leaves')
group('07 • Lantern village')
def roofs(w,d,z,tall):
    # A slightly concave ridge, with the eaves sweeping upward at all four corners.
    def tile(k,v,side):
        y=v*d*side;x=k*w*(.7+.3*v)
        a=z+tall*(1-v)**1.55+.17*tall*abs(k)**4+.94*v**1.7*abs(k)**3
        return V((x,y,a))
    for sign in [-1,1]:
        n=ceil(w*3.5)
        for i in range(n):
            k0,k1=i*2/n-1,(i+1)*2/n-1
            for j in range(6):
                a,b=j/6,(j+1)/6
                pts=[tile(k0,a,sign),tile(k0,b,sign),tile(k1,b,sign),tile(k1,a,sign)]
                add(pts,[(0,1,2,3)],coal)
                pole(pts[0],pts[1],.081,bas if i%2 else ink,n=5)
                if j==5:
                    pole(pts[1],pts[2],.19,ink,n=6)
                    pole(move(pts[1],-.24),move(pts[2],-.24),.115,brass,n=5)
                if i==0:pole(pts[0],pts[1],.131,ink,n=6)
                if i==n-1:pole(pts[2],pts[3],.131,ink,n=6)
    pole((-w*.82,0,z+tall*1.14),(w*.82,0,z+tall*1.14),.31,ink,n=9)
def hall(x,y,depth,h,w,levels=1):
    origin=P(x,y,depth)
    reset(tr(*origin)@rot(0,0,R(-.23,.23)))
    for j in range(levels):
        q=w*.78**j
        box(0,0,h*j+h/2-1,q*1.48,q*.89,h+2,cedar)
        box(0,-q*.459,h*j+h*.59,q*1.36,.23,h*.51,shoji)
        box(0,0,h*(j+1)-.5,q*1.77,q*1.02,.47,lacquer)
        for a in range(-9,10):box(q*.076*a,-q*.477,h*(j+.58),.105,.2,h*.57,wood)
        for a in [-1,0,1]:box(0,-q*.49,h*(j+.59)+a*h*.22,q*1.46,.18,.12,wood)
        roofs(q,q*.72,h*(j+1),h*.493)
    done('Mountain inn %d'%x)
for x,y,d,h,w,f in [(2421,599,-16,6.91,11,2),(2773,490,-27,7.18,9,2),(3098,538,-18,7.2,12,2),(3678,570,-17,7.61,9,1),(5390,536,-14,7.4,10,2)]:
    hall(x,y,d,h,w,f)
# The gateway stands just behind the marked arrival stone.
origin=stair(routes[-1],6344,-73)
reset(tr(*origin)@scale(.907))
for a in (-1,1):
    x=a*9.5
    box(x,0,1.01,3.4,4.4,3.44,coal)
    box(x,0,2.59,3.64,4.6,.46,cloud)
    for b in [-1,1]:
        pole((x,b*1.49,2.7),(x,b*1.49,14.6),.89,red,.76,n=14)
        for z in [3,4,10,12.38,13.44]:
            pole((x,b*1.49,z),(x,b*1.49,z+.23),.967,brass if z in [3,12.38] else ink,n=12)
        box(x+b*.99,0,14.3,1.92,6.1,.57,lacquer)
        box(x+b*.99,0,14.89,1.81,7.46,.59,cedar)
    box(x,-1.38,8.77,2.43,1.19,.56,red)
box(0,0,11.7,25.2,2.68,1.84,lacquer)
box(0,0,12.88,26.5,2.94,.48,brass)
box(0,0,14.73,26.7,5.5,1.61,red)
box(0,-2.8,12.86,3.5,.5,4.48,brass)
box(0,-3.14,12.86,3.14,.31,4.16,ink)
for a in [-1,1]:pole((0,-3.4,14.32),(a*1.12,-3.4,12.85),.13,brass);pole((0,-3.4,11.3),(a*1.12,-3.4,12.85),.13,brass)
roofs(15.42,7.49,16,4.65)
done('Gate of the last bell')
for a in [-1,1]:
    lantern(origin+V((6.38*a,-1.9,7.92)),1.95)
    pole(origin+V((6.99*a,-1.9,8.76)),origin+V((6.38*a,-1.9,12.61)),.068,wood)
done('Lanterns of the gate')
group('08 • The ravine shelter')
for a in [-1,1]:
    center=stair(routes[5],4600+a*180,-74)
    box(*move(center,2.8),.66,.86,6.67,wood)
    pole(move(center,3.2),move(center+V((-a*2.2,0,0)),5.76),.23,wood)
    for h in [1.28,1.51,4.91,5.11]:box(*move(center,h),.78,.93,.16,rope)
center=stair(routes[5],4600,-74)
box(*move(center,6.1),20.86,.92,.74,wood)
box(*move(center,6.61),21.97,2.3,.42,coal)
for a in [-1,1]:
    lantern(move(center+V((a*6.8,0,0)),4.23),1.29)
    pole(move(center+V((a*6.8,0,0)),3.92),move(center+V((a*6.8,0,0)),6.11),.06,wood)
done('Ravine gate',.045)
for idx,path in enumerate(routes):
    if idx in [1,5]:continue
    for j in range(ceil((path[-1][0]-path[0][0])/135)):
        x=R(path[0][0],path[-1][0])
        if idx==4 and abs(x-4600)<330:continue
        for i in range(random.randrange(3,7)):
            a=stair(path,x+R(-61,61),97)
            phase=R(0,3.14)
            for k in range(random.randrange(4,18)):
                b=a+V((sin(.67*k+phase)*.28,-.084,-.449))
                pole(a,b,.035,bamboos[1],n=3)
                leaf=pick([bamboos[0],bamboos[2],top])
                for side in [-1,1]:
                    add([(0,0,0),(.22*side,0,-.31),(.58*side,0,-.32),(.36*side,0,.071)],[(0,1,2,3)],leaf,tr(*b)@rot(.19,R(-.64,.83),.13))
                a=b
    done('Trailing vines %d'%idx)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.overlay.show_overlays=False
        area.spaces.active.shading.color_type='MATERIAL'
prefs=bpy.context.preferences.addons['cycles'].preferences
if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
    prefs.compute_device_type='OPTIX'
    for dev in prefs.devices:dev.use=dev.type=='OPTIX'
    S.cycles.device='GPU'
draft='draft' in sys.argv
S.cycles.samples=3 if draft else 12
S.render.resolution_percentage=34 if draft else 100
S.render.filepath='//MistPass.png'
bpy.context.preferences.filepaths.save_version=0
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(base/'MistPass.blend'),compress=True)
S.render.filepath=str(base/'MistPass.png')
bpy.ops.render.render(write_still=True)
