# Cloud vault, gradients in world units
m=startmat('Milk sky',(.9,.94,1))
pos=node('ShaderNodeNewGeometry',-1350,395).outputs[0]
s=node('ShaderNodeSeparateXYZ',-1060,660); bind(s.inputs[0],pos)
x,y,z=s.outputs[:]
factor=mapn(z,-8,27,0,1,-780,710)
sca=node('ShaderNodeVectorMath',-1070,60);sca.operation='MULTIPLY';bind(sca.inputs[0],pos);bind(sca.inputs[1],(.38,1,1))
a=noise(sca.outputs[0],.117,7,.61,-845,121)
v=mapn(a,.25,.78,.5,1.34,-570,42)
f=mathn('MULTIPLY',factor,v,-300,490)
f.node.use_clamp=True
c=mix(f,(2.1,2.08,1.77,1),(.074,.185,.274,1),-94,630)
w=mapn(x,-95,40,0,.31,-780,-226)
c=mix(w,c,(.99,.85,.65,1),202,500,'ADD')
# A broad break in the clouds
light=mathn('SUBTRACT',x,39,-285,-135)
light=mathn('ABSOLUTE',light,0,-103,-200)
light=mapn(light,0,74,1,0,78,-290)
light=mathn('POWER',light,2,293,-267)
c=mix(light,c,(3.8,2.54,1.33,1),453,455,'ADD')
em=node('ShaderNodeEmission',770,320);bind(em.inputs[0],c);bind(out.inputs[0],em.outputs[0])
add([(-3500,245,-4500),(3500,245,-4500),(3500,245,4500),(-3500,245,4500)],[(0,1,2,3)],m)
sky=done('Backdrop   /   endless day');sky.visible_shadow=False;sky.visible_diffuse=False
haze=glow('Mist at infinity', (1.52,1.48,1.36))
box(0,0,-17.16,550,550,.28,haze)
ground=done('Sea of mist');ground.visible_diffuse=False;ground.visible_shadow=False;ground.visible_glossy=False

# ash: tall buttressed spines, split into flutes at summits
group('10  |  Beyond the veil')
def spire(x,y,z,w,tilt=0,edge=C):
    global frame
    old=frame; frame=old@tr(x,y,z)@rot(0,tilt,.24)
    box(0,0,-23-w*.4,w,w*.84,46,F)
    for j in range(5):
        ww=w*.2
        zz=R(-1.1,.38)*w
        depth=w*R(.67,.93)
        mat=pick([F,F,D,B])
        box((j-2)*ww,0,zz-2*w,ww*.95,depth,4*w,mat)
        box((j-2)*ww,-depth*.5,zz-w*1.16,ww*.46,.095*w,2.32*w,B)
        box((j-2)*ww,-depth*.53,zz-w*1.16,ww*.26,.095*w,2.16*w,D)
        pole(((j-2)*ww,0,zz-.1*w),((j-2)*ww,0,zz+.28*w),ww*.475,B,ww*.31,4)
        if j%3==0:pole(((j-2)*ww,0,zz),((j-2)*ww,0,zz+.93*w),ww*.166,B,.009,5)
    for j in [-1,1]:
        box(.43*w*j,-w*.435,-w*2.7,.077*w,.13*w,4.6*w,edge)
        box(.525*w*j,0,-w*3,.094*w,w*.78,4.1*w,D)
    for a in (1,1.14,2.8): box(0,0,-w*a,w*1.12,w*1.05,w*.06,C)
    frame=old
# longitudinal arch in the x-z plane, separate voussoirs
def arch(x,y,z,r,b,d,m,ratio=1,n=22):
    for j in range(n):
        v=[]
        for Y in (-d/2,d/2):
            for a,h in [(j+.021,r),(j+.021,r+b),(j+.979,r+b),(j+.979,r)]:
                v.append((x+h*cos(pi*a/n),y+Y,z+h*ratio*sin(pi*a/n)))
        add(v,[(0,1,2,3),(7,6,5,4)]+[(j,j+4,(j+1)%4+4,(j+1)%4) for j in range(4)],m)
def viaduct(x,y,z,pitch,count,az=0,h=1):
    global frame
    old=frame;frame=tr(x,y,z)@rot(0,0,az)
    r=pitch*.433
    for j in range(count+1):
        X=j*pitch
        box(X,0,-16,pitch*.134,pitch*.225,31.96,F)
        box(X,0,-18,pitch*.094,pitch*.30,35.3,B)
        box(X,0,-1.1,pitch*.18,pitch*.292,.47,C)
        box(X,0,-1.43,pitch*.159,pitch*.28,.12,D)
        if j<count:
            arch(X+pitch*.5,0,-.68-r*h,r,.57,pitch*.191,B,h,16)
            box(X+pitch*.5,0,-.3,pitch,.22*pitch,.63,F)
            box(X+pitch*.5,0,.055,pitch,.251*pitch,.13,C)
            for i in range(1,6):
                X1=X+i*pitch/6
                a=acos((X1-X-pitch*.5)/r)
                dep=.46+(1-sin(a))*h*r
                box(X1,0,-dep/2-.37,.25,.1*pitch,dep,B)
    frame=old
for i in range(34):
    x=R(-66,68);x+=16 if -8<x<14 else 0
    spire(x,R(63,89),R(3,15)-6*exp(-.01*x*x),R(1.65,5),R(-.22,.17))
viaduct(-64,56,-1.45,9,10,.06,1.45)
for x,y,z,w,t in [(-28,34,15,5,-.15),(-21,36,7,2,-.14),(-10,54,10,3,.19),(-7.4,56,6,1.6,.2),(10,59,7,1.8,-.29),(24,41,13,3.9,-.31),(27,39,12,2,-.29),(30,45,17,4.4,-.28),(19,40,6,3,-.11)]:
    spire(x,y,z,w,t)
done('Ashen citadels   /   horizon')
# suspended ribbons of architecture + loose stone
viaduct(-42,31,2.18,8,4,.105,1.25)
viaduct(10.5,36,3.94,7.9,5,-.09,1.46)
for x,y,z in [(-10,35,2.18),(10.5,36,3.94)]:
    for i in range(24):chip(x+R(-2.5,2.5),y+R(-2,2),z+R(-7,.5),R(.08,.52),F)
done('The broken crossing')
for xx,yy,zz,sz in [(-8,39,7,1.23),(9,37,9,.81),(14,34,6,.55),(-20,23,10,.65),(1,58,5,.36),(21,35,14,.67),(-4,36,8,.22)]:
    for i in range(16):
        t=R(-1,1)
        box(0,0,0,sz*.75,sz*.63,sz*1.42,pick([B,D,F]),tr(xx+4*t+R(-1.6,1.6),yy+R(-7,7),zz-t*3+R(-1.3,1.3))@rot(R(-.5,.6),R(.1,1.1),R(-.5,.5))@scale(1 if i==0 else R(.028,.35)))
done('Floating masonry')
group('20  |  Heroes • last performance')
def hero(index,x,y,z,k,angle):
    t=tr(x,y,z)@rot(0,0,angle)@scale(k)
    reset(t)
    def emit(name,v,f,matid):
        add(v,f,[W,C,E,A][matid])
    sculpt(emit)
    done('Hero %02d    |    sword and mantle'%index,.013)
    reset(t)
    for w,h,dep,ma in [(4.99,.24,0,W),(4.78,.14,.24,B),(4.89,.11,.38,C),(4.42,.74,.49,B),(4.62,.15,1.23,W),(5.14,.33,1.38,C),(4.61,17,1.71,D)]:
        box(0,0,-dep-h*.5,w,w,h,ma)
    for side in range(4):
        u=rot(0,0,side*pi/2)
        for j in [-1,1]:
            box(1.99*j,-2.26,-6,.41,.6,8.6,B,u)
            box(1.99*j,-2.24,-.87,.32,.16,.77,W,u)
        box(0,-2.22,-.86,3.49,.042,.5,E,u)
        for j in range(-5,6):box(j*.17,-2.25,-.86,.033,.026,.18+.12*(j%2),M,u)
    done('Reliquary %02d'%index,.025)
hero(1,-11.1,16.6,-1.15,1.07,.89)
hero(2,-19.1,29.5,-.81,.58,.83)
hero(3,-6.46,31.4,-2.18,.47,.44)
# Sweeping processional steps and lower-level spans
group('30  |  Crossing paths')
def road(label,x,y,z,ang,w,step,rise,num):
    reset(tr(x,y,z)@rot(0,0,ang))
    for i in range(num):
        X=(i+.5)*step;Z=i*rise
        box(X,0,Z-.16,step-.009,w,.32,pick([C,W,C]),None)
        box(X,0,Z-.62,step,w-.28,.70,B)
        box(X,0,Z-.99,step,w-.04,.13,D)
        box(X,0,Z-1.13,step,w+.08,.14,C)
        for j in [-1,1]:
            box(X,j*(w*.5-.11),Z+.046,step-.01,.26,.105,W)
            if i%8==0 and (i or rise>0):
                box(X,j*(w*.5-.12),Z+.38,.4,.42,.80,B)
                box(X,j*(w*.5-.12),Z+.83,.48,.51,.12,W)
                box(X,j*(w*.5-.12),Z+.98,.34,.38,.19,D)
        if i%16==0:
            box(X,0,Z-13,1.94,w-.28,24,C)
            for j in [-1,1]:
                box(X,j*(w*.5-.21),Z-13,1.0,.68,22.96,B)
                box(X,j*(w*.5-.19),Z-2,1.46,.92,.38,W)
            box(X,0,Z-1.26,2.6,w+.22,.32,W)
            if i+16<=num:
                arch(X+8*step,0,Z-6.81+8*rise,step*8-.82,.72,w*.77,C,5.45/(step*8-.82),16)
        if i%8==0 and (i or rise>0):
            for j in [-1,1]:
                box(X,j*(w*.5-.12),Z+.938,.353,.393,.036,M)
        if 'beyond' in label:
            for j in [-1,1]:
                box(X,j*(w*.5-.46),Z+.011,step-.02,.06,.016,M)
                box(X,j*(w*.5-.57),Z+.011,step-.02,.022,.016,B)
    done(label,.021)
road('Ascent   /   skyward',7.63,5.73,-.02,1.00,3.32,.51,.115,72)
road('Passage   /   beyond',13.08,.76,.042,.255,4.0,.705,.005,72)
road('Descent   /   mist',12.77,-3.68,.043,-.76,3.06,.61,-.084,65)
road('Far arcade',-25,24.5,-2.6,-.09,3.4,.51,.005,49)

