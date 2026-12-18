"""Model the martial costume as lofted sections in the OfficeTower rig.
Each section supplies a centre, ellipse axes and bone influences. No added joints.
"""
import numpy as np
from math import sin,cos,pi


def tailor(add):
    orange,blue,ink=1,2,3
    def loft(label,sections,colour,N=20):
        pts=[];weights=[];tri=[]
        for i,(center,u,v,row) in enumerate(sections):
            for j in range(N):
                t=2*pi*j/N
                pts.append(center+np.asarray(u)*cos(t)+np.asarray(v)*sin(t))
                weights.append(row)
                if i:
                    x=i*N+j;y=i*N+(j+1)%N
                    tri.extend([[x-N,y-N,x],[x,y-N,y]])
        pts=np.asarray(pts)
        du=np.roll(pts.reshape(-1,N,3),-1,1)-np.roll(pts.reshape(-1,N,3),1,1)
        normal=np.cross(du,np.gradient(pts.reshape(-1,N,3),axis=0))
        if normal[1,0]@sections[1][1]<0:normal=-normal
        normal=normal.reshape(-1,3)
        normal/=np.maximum(1e-9,np.linalg.norm(normal,axis=1,keepdims=True))
        add(label,pts,normal,np.array(tri),weights,colour)

    def ring(label,host,rows,col):
        loft(label,[(np.array([0,y,z]),(rx,0,0),(0,0,rz),{host:1}) for y,rx,rz,z in rows],col)
    # Tunic follows the chest. The short hem and the wrap stay on the waist.
    root='Waist'
    ring('Jacket','Spine1',[(y-.12,x,z,0) for y,x,z in
         [(.07,.145,.125),(.14,.174,.14),(.24,.173,.137),(.36,.222,.152),(.412,.20,.143),(.451,.135,.105),(.466,.072,.064)]],orange)
    ring('Neckband','Spine2',[(.19,.097,.079,0),(.232,.095,.084,0),(.251,.075,.07,0)],blue)
    ring('Collar lining','Spine2',[(.232,.063,.063,0),(.294,.067,.067,.02)],0)
    ring('Hem',root,[(-.078,.202,.155,0),(-.061,.205,.156,0),(.075,.158,.127,0)],orange)
    ring('Hem piping',root,[(-.086,.203,.156,0),(-.068,.207,.157,0)],ink)
    for i in range(3):
        y=.028+i*.033
        ring('Sash'+str(i),root,[(y,.178,.143,0),(y+.011,.193,.155,0),(y+.035,.185,.149,0)],blue)
    # Triangular blue undershirt and overlapping lapels. Front points to +Z.
    def strip(label,rows,col):
        loft(label,[(np.array([x,y-.12,z]),(w,0,0),(0,0,.009),{'Spine1':1}) for x,y,z,w in rows],col,12)
    strip('Undershirt',[(0,.216,.142,.004),(0,.36,.158,.075),(0,.417,.146,.105),(0,.456,.104,.072)],blue)
    for sign in (-1,1):
        strip('Lapel'+str(sign),[(sign*x,y,z,.011) for x,y,z in
            [(-.058 if sign==1 else 0,.137 if sign==1 else .223,.149),(0,.224,.155),(.079,.362,.162),(.108,.412,.141),(.084,.457,.098)]][int(sign==-1):],ink)
    for s,side in [(1,'Right'),(-1,'Left')]:
        shoulder,arm,thigh,leg= [side+suffix for suffix in [' Shoulder',' Arm',' Thigh',' Leg']]
        def tube(tag,key,rows,col):
            ring(side+tag,key,[(y,r,r,0) for y,r in rows],col)
        tube('ShortSleeve',shoulder,[(-.096,.008),(-.065,.083),(0,.113),(.144,.111),(.15,.09)],orange)
        tube('Trim',shoulder,[(.136,.111),(.151,.115),(.162,.104),(.195,.098),(.198,.066)],blue)
        tube('Wrist',arm,[(.15,.064),(.161,.082),(.23,.079),(.236,.063)],blue)
        # Continuous rings across the bend. The bind space here is straight,
        # not the splayed leg of the body mesh.
        rows=[]
        for y,r,q in [(-.064,.063,0),(.035,.119,0),(.19,.114,0),(.272,.102,.05),(.324,.114,.36),(.353,.109,.62),(.411,.103,1),(.462,.094,1),(.475,.097,1),(.49,.077,1)]:
            rows.append((np.array([0,y,0]),(r,0,0),(0,0,r),{thigh:1-q,leg:q}))
        loft(side+'Pants',rows,orange)

        # Existing foot terminals carry the soles. Shafts follow the shins.
        foot='Foot_End_1' if s==1 else 'Foot_End'
        tube('Boot shaft',leg,[(.131,.077),(.15,.09),(.202,.087),(.30,.084),(.34,.078)],blue)
        tube('Boot braid',leg,[(.238,.081),(.242,.086),(.263,.086),(.267,.081)],4)
        ring(side+'Boot',foot,[(-.062,.077,.133,.049),(-.033,.079,.135,.048),
            (-.009,.077,.117,.034),(.022,.074,.083,.007),(.058,.076,.074,0),(.065,.001,.001,0)],blue)
        ring(side+'Sole',foot,[(-.083,.001,.001,.047),(-.083,.079,.134,.047),
            (-.073,.081,.138,.047),(-.056,.081,.138,.047),(-.053,.077,.133,.047)],5)

    # Curved locks in head space, staggered front-to-back.
    ring('Crown','Head',[(.456,.25,.249,0),(.528,.246,.244,0),
        (.612,.196,.192,0),(.675,.115,.119,0),(.7,.002,.002,0)],6)
    def lock(i,start,control,end,r):
        rows=[]
        a,b,c=map(np.array,(start,control,end))
        for t in np.linspace(0,1,10):
            center=(1-t)**2*a+2*(1-t)*t*b+t*t*c
            d=(1-t)*(b-a)+t*(c-b)
            axis=np.array([-d[1],d[0],0])
            radius=r*(1.002-t**1.5)
            rows.append((center,axis/np.linalg.norm(axis)*radius,(0,0,radius*.94),{'Head':1}))
        loft('Lock'+str(i),rows,6,14)
    for i,args in enumerate([
        ((.025,.582,0),(.064,.78,.01),(.314,.893,-.055),.119),
        ((.125,.562,.00),(.28,.746,0),(.519,.669,-.033),.103),
        ((.166,.504,0),(.367,.59,.009),(.508,.455,-.027),.096),
        ((.162,.425,-.06),(.29,.46,-.11),(.407,.352,-.1),.067),
        ((-.105,.537,0),(-.199,.668,0),(-.373,.611,.013),.085),
        ((-.141,.493,0),(-.25,.54,0),(-.361,.472,.02),.064),
        ((-.067,.555,-.114),(-.061,.724,-.21),(.061,.77,-.34),.118),
        ((-.142,.544,.137),(-.176,.504,.2),(-.177,.401,.19),.061),
        ((-.068,.559,.183),(-.074,.516,.247),(-.044,.419,.254),.068),
        ((.031,.569,.177),(.123,.53,.242),(.133,.399,.225),.081),
        ((.144,.529,.128),(.223,.486,.176),(.21,.368,.158),.06)
    ]):lock(i,*args)
    # Raised round insignia with dark piping on the front of the gi.
    loft('Patch',[(np.array([-.084,.161,z]),(r,0,0),(0,r,0),{'Spine1':1})
        for z,r in [(.089,.062),(.158,.062),(.16,.001)]],ink)
    loft('Badge',[(np.array([-.084,.161,z]),(r,0,0),(0,r,0),{'Spine1':1})
        for z,r in [(.16,.052),(.163,.052),(.164,.001)]],7)
    for j,(x,y,w,h) in enumerate([(-2,0,1,8),(-3,1,1,3),(1.5,3,5,1),(1,2,1,2),
            (2,1.5,3,1),(3,1,1,2),(1.5,0,5,1),(0,-2,1,3),(3,-2,1,3),(1.5,-1,4,1),(1.5,-3,4,1)]):
        strip('Mark'+str(j),[(-.084+x*.01,.281+(y+k*h)*.01,.167,w*.005) for k in (-.5,.5)],ink)

