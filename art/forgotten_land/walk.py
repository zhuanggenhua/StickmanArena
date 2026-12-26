group('40  |  Stage • travertine')
def flags(x1,x2,y1,y2,z,h,m,wear=.13):
    r=[]
    corners=[(x1,y1,1,1),(x2,y1,-1,1),(x2,y2,-1,-1),(x1,y2,1,-1)]
    for i,(x,y,a,b) in enumerate(corners):
        s=wear*R(.12,1)
        if i%2:r.extend([(x+s*a,y),(x,y+b*s*R(.4,1.42))])
        else:r.extend([(x,y+s*b),(x+a*s*R(.4,1.42),y)])
        if R(0,1)<.33:
            end=corners[(i+1)%4]
            u=R(.21,.79);xx=end[0]*u+x*(1-u);yy=end[1]*u+y*(1-u)
            k=R(.21,.94)*wear
            dx,dy=[(k,0),(0,k),(-k,0),(0,-k)][i]
            r.extend([(xx-dx,yy-dy),(xx-.35*dy,yy+.35*dx),(xx+.6*dx,yy+.6*dy)])
    prism(r,z-h,z,m)
box(0,0,-1.24,26.55,12.42,1.66,D)
for j in range(6):
    y=-5.97+j*2
    x=-13.5
    while x<13:
        w=R(2.5,4.65);w=13.3-x if x+w>=12.65 else w; y0=y+R(.001,.012)
        flags(x,x+w-.015,y0,y+1.993,R(-.013,.013),.46,pick(tile),.104)
        x+=w
    done('Promenade    %02d'%j,.014)
for j in [-1,1]:
    for i in range(-7,7):
        a=i*2+.025; Y0=6.05 if j==1 else -6.91
        lift=R(-.07,.04)
        flags(a,a+1.985,Y0,Y0+.84,lift,.54,pick([B,B,C]),.18)
        box(a+1,6.92*j,-.62,1.978,.49,.17,E)
        flags(a,a+1.977,-7 if j<0 else 6.11,-6.09 if j<0 else 7.02,-.72,.21,B,.076)
        box(a+.99,6.54*j,-1.53,1.93,.85,1.16,D)
        box(a+.99,6.96*j,-1.09,.044,.043,.29,M)
        if (i+1)%3==0:
            box(a+.99,6.84*j,-1.77,.47,.52,1.65,E)
            box(a+.99,7.12*j,-1.79,.24,.07,1.42,M)
            box(a+.99,7.17*j,-1.26,.23,.06,.22,W, tr(a+.99,0,-1.26)@rot(0,pi/4,0)@tr(-a-.99,0,1.26))
        for k in range(3):
            box(a+.33+k*.666,6.18*j,-4.6,.64,R(1.06,1.85),R(5,8),pick([E,D,B]))
    box(0,j*7.15,-.601,27,.05,.052,M)
    box(0,j*6.8,-2.164,27,.44,.082,B)
    done('Broken fascia    %d'%j,.023)
# inlaid pilgrimage lines and etched tabs
for j in [-1,1]:
    for y,thick in [(5.64,.057),(5.49,.019)]:
        box(0,j*y,.014,28,thick,.006,M)
    for i in range(-8,9):
        X=i*1.54
        for k in range(5):box(X+.083*k,j*5.33,.015,.019,.12 if k else .31,.008,M)
        for k in [-1,1]:box(0,0,0,.174,.174,.009,B if k==-1 else M,tr(X-.24,j*5.55,.02)@rot(0,0,pi/4)@scale(1 if k==-1 else .68))
done('Inlaid waymarks')
# dry fissures in paving
def crack(x,y,a,n,w):
    for j in range(n):
        t=R(.1,.35);a+=R(-.81,.81);u=x+t*cos(a);v=y+t*sin(a)
        z=.019
        add([(x-w*sin(a),y+w*cos(a),z),(x+w*sin(a),y-w*cos(a),z),(u,v,z),(u-.65*w*sin(a),v+.65*w*cos(a),z)],[(0,1,2,3)],D)
        w*=.91;x,y=u,v
        if j==3 and n>6:crack(x,y,a+1.18,5,w)
for x,y,a in [(-6,-4,1.37),(6.6,4,-1.55),(-2.2,4,-2.13),(4,-6,2.21),(-8,2,.55),(8,-3,2.91),(2.22,0,-.32),(2.22,0,2.83)]:
    crack(x,y,a,12,.034)
done('Hairline cracks')
# Salt grass in the wind
dry=stone('White straw',(.72,.631,.439),grain=0)
fern=stone('Dry sedge',(.26,.264,.224),grain=0)
def tuft(x,y,z,H,n=17):
    for i in range(n):
        x1=x+R(-.19,.19)*H;y1=y+R(-.18,.18)*H
        h=H*R(.26,1.2);w=H*R(.012,.042)
        drift=R(-.28,.86)*H; d=R(-.46,.46)*H;lean=R(-.71,.71)
        v=[]
        for u in [0,.42,.82,1]:
            tx=x1+drift*u**1.8+u*.06;ty=y1+d*u
            tw=w*(1-u*u);tz=z+u*h
            v.extend([(tx-tw,ty+tw*lean,tz),(tx+tw,ty-tw*lean,tz)])
        add(v,[(0,1,3,2),(2,3,5,4),(4,5,7,6)],pick([dry,W,fern,dry]))
        if i%9==0:
            pole((tx,ty,tz-.04),(tx+drift*.30,ty+.17*d,tz+.22*h),w*1.11,A,.002,4)
def bed(x,y,spread,n,h=1,z=.026):
    for j in range(n):
        X=x+R(-spread,spread);Y=y+R(-.64,.64)
        w=h*R(.04,.35)
        chip(X,Y,z,w,pick([B,C,D,W]))
        if j%3==0:tuft(X,Y,z-.04,R(.23,.81)*h)
for a in [(-9,4,3.3,43,1.26),(-4.4,5.39,1.45,15,.64),(9.9,3.42,1.37,33,1.33),(1.91,5.64,1.74,28,.56),(-9,-3.5,2.1,35,1.1),(8.29,-4.72,1.4,22,.96),(2.8,.48,.64,20,.74),(-6.8,-6.04,2.3,53,.86),(5.87,-5.97,1.85,34,.95),(-.44,-6.48,.97,10,.49)]:
    bed(*a)
done('Scree and silvergrass')
# perimeter steles
def marker(x,y,z,h,az,lean,w=.86):
    reset(tr(x,y,z)@rot(0,lean,az)@scale(w))
    for a,hh,b,ma in [(1.37,.3,.14,B),(1.15,.15,.36,C),(1.02,.1,.5,E),(.99,.124,.617,W)]:
        box(0,0,b,a,a,hh,ma)
    box(0,0,h/2+.22,.82,.83,h-.44,B)
    for k in range(4):
        tf=rot(0,0,k*pi/2)
        box(0,-.423,h*.59,.34,.023,h*.66,E,tf)
        box(0,-.437,h*.62,.04,.02,h*.47,M,tf)
        box(.359,-.428,h/2+.24,.072,.071,h-.45,C,tf)
        box(0,0,0,.184,.037,.184,M,tf@tr(0,-.442,h*.82)@rot(0,pi/4,0))
    box(0,0,h,.981,.98,.158,C)
    box(0,0,h+.13,.805,.803,.113,D)
    box(0,0,h+.24,.759,.75,.084,M)
    box(0,0,h+.34,.582,.58,.151,B)
    done('Milestone',.023)
marker(-11.38,4.12,0,5.72,.42,-.167,1.18)
marker(-9.46,4.49,0,1.64,.23,-.19)
marker(-8.13,4.43,0,1.25,-.1,-.106,.53)
marker(10.55,4.1,0,2.1,.21,.144)
marker(11.65,4.08,0,4.57,-.31,.093)
# Front edges
group('45  |  Wings • near')
for sign in [-1,1]:
    x=7.4*sign
    box(x,-9.2,-4.98,4.35,3,9.41,D)
    for a in [0,1,2]:
        box(x,-9.2,-.37-.31*a,4.75-.12*a,3.44-.10*a,.154,B if a%2==0 else D)
    for a in range(9):
        box(x+2.17*sign,-10.56+.36*a,-3.3,.33,.285,6.03,D if a%3==2 else B)
    for i in range(42):
        X=R(3.4,9.6)*sign
        chip(X,R(-10,-8),-.83+(abs(X)-4)*.149,R(.12,.91),pick([D,B,E]))
    for j in range(11):
        xx=x+j*.48-2.4
        box(xx,-9.05,-2.39,.46,.48+1.14*(1+sin(j)),4.51+cos(j)*.35,pick([B,D,E]))
    bed(x,-8.8,2.45,92,1.85,-.08)
done('Near rocks')
marker(-7.69,-8.4,-.19,4.37,.41,.064,1.3)
marker(7.5,-8.49,-.09,2.48,-.44,.34,1.1)
include('relics')
include('echo')

