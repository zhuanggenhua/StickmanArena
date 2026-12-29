"""Build the ruined garden and the monuments across the ravine.
blender --background --factory-startup ForgottenLand.blend -P export_shrine.py -- path/to/Sanctum.glb
"""
from pathlib import Path
from math import cos, sin, tau
import json
import random
import struct
import sys
import bpy
import bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
tree_colors = {}
R = random.Random(4619)
points, faces, values = [], [], []
stone = (.32,.35,.36)
edge = (.55,.57,.54)
coal = (.105,.138,.169)
dark = (.17,.204,.235)
gold = (.81,.52,.183)
silk = (1.,.009,.014)
thread = (.31,.004,.013)


def add(verts, polys, color):
    start = len(points)
    points.extend(Vector(v) for v in verts)
    for poly in polys:
        faces.append([start+i for i in poly])
        values.append(color)


def prism(loop, bottom, top, color):
    n = len(loop)
    add([(x,y,h) for h in (bottom,top) for x,y in loop],
        [tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]+[
        (i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],color)


def slab(x,y,w,d,top,h,color,bevel=.025):
    a,b=w*.5,d*.5
    k=min(bevel,a*.44,b*.44)
    prism([(x+u,y+v) for u,v in [(-a+k,-b),(a-k,-b),(a,-b+k),(a,b-k),
        (a-k,b),(-a+k,b),(-a,b-k),(-a,-b+k)]],top-h,top,color)


def original(prefix, src=(0,0,0), dst=(0,0,0), scale=1., angle=0., scale_y=1.):
    obj=next(o for o in bpy.context.scene.objects if o.name.startswith(prefix))
    t=Matrix.Translation(dst) @ Matrix.Rotation(angle,4,'Z') @ Matrix.Diagonal(
        (scale,scale*scale_y,scale,1.)) @ Matrix.Translation(-Vector(src)) @ obj.matrix_world
    start=len(points)
    points.extend(t@v.co for v in obj.data.vertices)
    for f in obj.data.polygons:
        if f.area<1e-8: continue
        m=obj.data.materials[f.material_index]
        color=m.diffuse_color[:3]
        if m.name=='Worn electrum': color=gold
        if m.name=='Cinnabar': color=silk
        if m.name=='Oxblood': color=thread
        if m.name in ['Dry sedge','White straw']: color=(.58,.46,.245)
        faces.append([start+i for i in f.vertices])
        values.append(color)


def champion(role,x,y,z,scale,turn):
    """Relief-cut stone volumes, laid out in the standing pose's 864x768 frame.
    The carved details go in front of the face, never on a billboard."""
    ashlar=(.37,.40,.41)
    unit=.0096*scale
    def pos(u,v,depth=0):
        a=(u-432)*unit
        b=depth*unit
        return Vector((x+cos(turn)*a-sin(turn)*b,y+sin(turn)*a+cos(turn)*b,z-.012+(600-v)*unit))

    def lathe(a,b,rings,col,n=16):
        p,q=pos(*a),pos(*b)
        axis=(q-p).normalized()
        u=axis.orthogonal().normalized()
        v=axis.cross(u)
        rim=[u*cos(tau*i/n)+v*sin(tau*i/n) for i in range(n)]
        last=n*(len(rings)-1)
        verts=[p.lerp(q,t)+e*unit*r for t,r in rings for e in rim]
        add(verts,[tuple(reversed(range(n))),tuple(range(last,last+n))]+
            [(k+i,k+(i+1)%n,k+n+(i+1)%n,k+n+i) for k in range(0,last,n) for i in range(n)],col)

    def rod(a,b,r,col=ashlar,end=None):
        e=r if end is None else end
        lathe(a,b,[(0,r*.9),(.07,r),(.93,e),(1,e*.9)],col,12)

    def bead(p,r,col=ashlar):
        a,b=Vector(pos(*p)),Vector((0,0,unit*r))
        n=24 if r>=35 else 12
        layers=n//2
        verts=[a-b,a+b]
        for j in range(1,layers):
            phi=tau*j/(2*layers)
            verts.extend(a+unit*r*Vector((sin(phi)*cos(tau*i/n),sin(phi)*sin(tau*i/n),-cos(phi))) for i in range(n))
        polys=[]
        base=2+(layers-2)*n
        for i in range(n):
            j=(i+1)%n
            polys.extend([(0,2+j,2+i),(1,base+i,base+j)])
            for k in range(2,base,n):
                polys.append((k+i,k+j,k+j+n,k+i+n))
        add(verts,polys,col)

    def carving(loop,front,back,col):
        n=len(loop)
        add([pos(u,v,d) for d in (front,back) for u,v in loop],
            [tuple(range(n)),tuple(reversed(range(n,n*2)))]+
            [(i,n+i,n+(i+1)%n,(i+1)%n) for i in range(n)],col)

    def arm(shoulder,elbow,hand,r=9,col=ashlar):
        rod(shoulder,elbow,r,col)
        bead(elbow,r,col)
        rod(elbow,hand,r,col,r*.88)
        bead(hand,r+3)

    def leg(hip,knee,foot,side,r,col):
        rod(hip,knee,r,col,r*.84)
        bead(knee,r*.84,col)
        rod(knee,foot,r*.82,col,r*.58)
        p,q=pos(*knee),pos(*foot)
        t=1.-min(39*unit/(p-q).length,.7)
        lathe(knee,foot,[(t,r*.86),(t+.045,r*.87),(1.,r*.68)],ashlar)
        lathe(knee,foot,[(t+.055,r*.95),(t+.15,r*.89)],ashlar)
        u,v,d=foot
        rod((u,590,d),(u+side*26,590,d-9),11,ashlar,10)

    if role=='spartan':
        leg((413,499,0),(349,544,-3),(366,589,-5),-1,10,ashlar)
        leg((424,496,0),(500,535,7),(536,590,8),1,10,ashlar)
        rod((416,507),(436,394),12,ashlar)
        rod((417,493),(419,476),25,ashlar,18)
        carving([(399,492),(438,492),(441,505),(426,508),(415,533),(409,510),(395,505)],-26,16,ashlar)
        arm((429,412,0),(380,424,-6),(373,466,-22))
        arm((434,412,1),(472,447,2),(530,421,-11))
        rod((378,437,-11),(375,456,-18),12,ashlar)
        rod((238,435,-22),(608,516,-22),5.8,ashlar)
        carving([(602,510),(624,511),(673,537),(619,534),(601,522)],-31,-14,ashlar)
        bead((445,369),42,ashlar)
        bead((441,353,12),53,ashlar)
        carving([(387,373),(404,342),(448,327),(489,345),(492,372),(473,355),(452,347),(421,351),(408,368),(415,380),(413,406),(398,398)],-38,8,ashlar)
        carving([(479,352),(490,365),(477,403),(467,411),(470,384)],-36,7,ashlar)
        carving([(389,335),(395,304),(410,280),(437,266),(467,262),(493,271),(510,291),(476,315),(448,309),(421,318),(397,344),(376,368),(352,378),(335,372),(327,352),(344,359),(360,352),(374,320),(385,310)],-17,18,ashlar)
        carving([(387,341),(396,318),(417,302),(446,295),(470,301),(484,311),(477,321),(450,313),(428,315),(409,326)],-24,24,ashlar)
        # Round shield turned out to show the raised lambda and stepped rim.
        lathe((521,421,-7),(549,421,-55),[(0,56),(.2,71),(.5,71),(.64,65),(.94,57),(1,54)],ashlar,32)
        rod((549,392,-55),(524,455,-70),6,ashlar)
        rod((549,392,-55),(574,455,-40),6,ashlar)
        bead((549,392,-55),7,ashlar)
    elif role=='ninja':
        leg((413,450,0),(394,505,3),(336,590,3),-1,19,ashlar)
        leg((422,449,-4),(504,496,-7),(543,590,-6),1,20,ashlar)
        rod((407,469,0),(401,486,1),20,ashlar)
        rod((416,456),(440,338),40,ashlar,34)
        rod((418,441),(416,458),42,ashlar)
        rod((435,383),(443,329),37,ashlar,34)
        rod((426,445,-39),(447,354,-37),3,ashlar)
        arm((416,348,-12),(366,390,-14),(355,434,-27),16,ashlar)
        arm((459,349,10),(482,405,12),(540,446,1),16,ashlar)
        bead((444,287),54,ashlar)
        carving([(388,293),(353,252),(380,249),(358,220),(395,231),(387,201),(420,216),(432,191),(448,215),(482,199),(473,219),(513,214),(498,234),(529,239),(505,260),(518,279),(485,272),(451,257),(405,265)],-30,37,ashlar)
        rod((383,262,-40),(493,272,-43),13,ashlar)
        carving([(454,256),(489,261),(487,277),(451,272)],-59,-45,ashlar)
        carving([(391,255),(360,249),(322,257),(355,261),(371,268),(328,289),(366,283),(395,269)],-42,-31,ashlar)
    else:
        leg((428,470,-3),(351,522,-7),(323,590,-12),-1,18,ashlar)
        leg((436,470,2),(505,522,4),(538,590,5),1,18,ashlar)
        rod((433,472),(432,358),34,ashlar,30)
        arm((406,380,-2),(395,422,-8),(348,433,-17))
        arm((454,380,5),(504,397,0),(511,344,-7))
        rod((409,377,-1),(389,403,-5),18,ashlar)
        rod((458,378,5),(490,393,2),18,ashlar)
        rod((432,436),(432,463),37,ashlar)
        rod((432,445),(432,453),39,ashlar)
        carving([(406,366),(455,366),(430,408)],-33,-10,ashlar)
        rod((456,372,-31),(417,437,-30),3,ashlar)
        rod((448,418,-24),(448,418,-37),11,ashlar)
        rod((358,431,-15),(368,429,-13),11,ashlar)
        rod((509,365,-5),(510,355,-6),11,ashlar)
        bead((432,315),53,ashlar)
        carving([(389,341),(351,333),(379,321),(329,313),(352,298),(382,290),(361,270),(334,264),(371,254),(411,263),(403,240),(381,212),(421,228),(448,257),(471,260),(485,273),(525,272),(492,291),(518,299),(482,304),(464,321),(455,296),(437,316),(430,294),(407,319),(401,306)],-40,34,ashlar)


def escarpment(x,y,z,w,d,lean):
    # Fractured basalt shelves, each tapering into the same cliff face below.
    n=9
    a=R.uniform(0,tau)
    rays=[(cos(a+i*tau/n)*w*R.uniform(.78,1.18),sin(a+i*tau/n)*d*R.uniform(.79,1.1))
          for i in range(n)]
    verts=[(x+dx*s+lean*k,y+dy*s+.31*k,z-h+R.uniform(-.16,.14))
           for s,h,k in [(1.65,20,2),(1.16,2.33,1),(1.,.49,0),(.72,0,0)] for dx,dy in rays]
    add(verts,[tuple(reversed(range(n))),tuple(range(n*3,n*4))]+
        [(j+i,j+(i+1)%n,j+n+(i+1)%n,j+n+i) for j in (0,n,n*2) for i in range(n)],
        R.choice([(.285,.32,.34),(.36,.375,.38),(.22,.265,.30)]))


def memorials():
    # The reliefs are cut into the broken ridge. The former city continues
    # behind and below the carvings, with no freestanding display plinths.
    for role,x,y,z,size,turn,side in [
            ('ninja',.6,27.,-7.9,.90,-.15,-1),
            ('spartan',10.6,40.,-14.72,1.07,-.71,1),
            ('martial',19.7,37.,-12.12,.78,-.93,-1)]:
        champion(role,x,y,z,size,turn)
        start=len(points)
        # The fractured bearing stone bites into both heels and runs back
        # into the cliff. Short rubble fans bury the rectangular joint.
        prism([(-1.6,-.13),(-.97,-.65),(.66,-.54),(1.57,-.21),
               (1.73,.84),(.61,2.65),(-1.9,1.51)],-2.3,.048,stone)
        for i in range(17):
            rubble(R.uniform(-1.32,1.32),R.uniform(-.36,.21),.05,R.uniform(.09,.35))
        escarpment(.1,1.03,-.22,2.92,2.2,side*.37)
        escarpment(-side*1.7,-.16,.14,1.03,1.48,side*.4)
        # A high shoulder on one side and broken courses on the other.
        for i in range(7):
            u=1.38+i*.74
            h=.49+.24*i+R.uniform(-.5,.59)
            if role=='martial': h-=1.46+.21*i
            escarpment(side*u,1.32+R.random(),h,1.39,1.62,-.21*side)
            escarpment(-side*u,1.71+R.random(),-.38-i*.35,1.55,1.35,.28*side)
        for i in range(5):
            u=side*(2.15+i*.73)
            h=R.uniform(.74,1.71)+.35*i
            if role=='martial': h-=2.42
            slab(u,1.36,.71,1.55,h,11.,stone,.067)
            if i in (1,4): slab(u,1.36,.86,1.72,h+.14,.18,edge,.055)
        for i in range(4):
            u=-side*(2.26+i*.85)
            slab(u,1.25,.83,1.32,.22-.27*i,9.,stone,.08)
        for i in range(9):
            u=side*R.uniform(1.85,4.6)
            escarpment(u,-.32,R.uniform(-.88,.87),.61,.64,-.47*side)
        turn_matrix=Matrix.Rotation(turn,3,'Z')
        for i in range(start,len(points)):
            points[i]=turn_matrix@points[i]+Vector((x,y,z))


def bough(a,b,r,t):
    axis=(b-a).normalized()
    u=axis.orthogonal().normalized()
    v=axis.cross(u)
    rim=[u*cos(tau*i/7)+v*sin(tau*i/7) for i in range(7)]
    add([p+s*e for p,s in [(a,r),(b,t)] for e in rim],
        [(6,5,4,3,2,1,0),tuple(range(7,14))]+
        [(i,(i+1)%7,(i+1)%7+7,i+7) for i in range(7)],(.115,.072,.045))


def leaves(p,r,tone):
    # Broad, flattened sprays with broken silhouettes.
    bm=bmesh.new()
    bmesh.ops.create_icosphere(bm,subdivisions=2,radius=1.)
    bm.verts.index_update()
    add([p+Vector((v.co.x,v.co.y*.85,v.co.z*.64))*r*R.uniform(.8,1.18)
         for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces],tone)
    bm.free()


def leaflet(p,axis,w,tone):
    # Narrow lancet with a sharp tip. These are solid-colour polygons,
    # rendered double-sided along with the existing blades of dry grass.
    across=axis.orthogonal().normalized()
    across=Matrix.Rotation(R.uniform(0,tau),3,axis.normalized())@across*w
    mid=p+.43*axis
    add([p,mid+across,p+axis,mid-across],[(0,1,2,3)],tone)


def spray(p,r):
    # A much smaller dark core keeps the branch opaque. Leaves define
    # the outer contour and get lighter towards the tips.
    leaves(p,r*.87,(.134,.231,.147))
    for _ in range(63):
        a=R.uniform(0,tau)
        v=R.uniform(-.92,1.)
        q=(1-v*v)**.5
        ray=Vector((cos(a)*q,sin(a)*q*.85,v*.64))
        stem=p+ray*r*R.uniform(.61,.82)
        length=min(.155,r*.54)
        for j in (-1,0,1):
            direction=ray+Vector((-j*sin(a)*.61,j*cos(a)*.61,R.uniform(-.16,.64)))
            value=max(.0,min(1.,.55+.33*v+.11*sin(a)+R.uniform(-.09,.09)))
            tone=(.052+.193*value,.133+.235*value,.089+.109*value)
            leaflet(stem,direction*length*R.uniform(.64,1.24),length*R.uniform(.16,.32),tone)


def courtyard_trees():
    # Tree numbers match the one-based catalogue. Positions are in Blender
    # coordinates, with a small burial allowance below each paving course.
    from grow_olives import generate
    for form,seed,base,height,yaw in [
        (3,17,(-7.83,5.19,-.077),4.42,.06),
        (7,17,(12.02,1.28,-.093),3.49,-.63),
        (2,17,(12.04,8.24,.424),1.67,-.61),
    ]:
        wood,leaf=generate(form-1,seed)
        scale=height/max(p.z for p in leaf.vertices)
        turn=Matrix.Rotation(yaw,3,'Z')
        # Keep the high canopy out of the central vista tested by formal_ground.
        if base[0]<0:
            assert max(base[0]+(turn@p).x*scale for p in leaf.vertices)<-5.24
        for mesh,tag in [(wood,.25),(leaf,.50)]:
            start=len(points)
            add([Vector(base)+turn@(p*scale) for p in mesh.vertices],
                mesh.faces,(0.,0.,0.,tag))
            for i,rgb in enumerate(mesh.colors):
                tree_colors[start+i]=(*rgb[:3],tag)
        print('Olive',form,seed,base,scale)
    # Keep the old ground cover and masonry random stream unchanged.
    for _ in range(4*23550):
        R.random()


def ivy(x,y,z,w,length):
    # Root each strand at a real coping edge, with open space between vines.
    for i in range(12):
        u=R.uniform(-.5,.5)
        root=Vector((x+w*u,y+.064,z+.013))
        reach=length*R.uniform(.35,1.24)*(1.-abs(u))
        p=root
        for j in range(1+int(reach/.054)):
            tip=Vector((root.x+.046*sin(6.*u+j*.66),y-.04-.024*sin(j*.43),z-.054*j))
            bough(p,tip,.009,.007)
            for hand in (-1,1):
                leaf=Vector((hand*R.uniform(.056,.124),-.035,R.uniform(-.09,.012)))
                leaflet(tip,leaf,.049,R.choice([(.16,.264,.11),(.081,.175,.087),(.23,.325,.145)]))
            p=tip


def wall(x,y,profile,thickness=.63):
    # Broken limestone screen with a stepped plinth and a torn, sloping crest.
    width=profile[-1][0]
    slab(x+width/2,y,width+.21,thickness+.33,.225,.44,edge,.07)
    for (a,h),(b,k) in zip(profile,profile[1:]):
        t=thickness/2
        verts=[(x+u,y+v,z) for v in (-t,t) for u,z in
               [(a,.21),(b-.012,.21),(b-.012,k),(a,h)]]
        add(verts,[(0,1,2,3),(7,6,5,4)]+[(i,i+4,(i+1)%4+4,(i+1)%4) for i in range(4)],
            R.choice([(.59,.55,.47),(.54,.53,.48),edge]))
    for u,h in [profile[0],profile[-1]]:
        slab(x+u,y,.67,thickness+.23,h+.085,h+.28,stone,.067)
        slab(x+u,y,.78,thickness+.39,.45,.5,edge,.068)
        slab(x+u,y,.81,thickness+.41,h+.17,.14,edge,.06)


def arch_gate():
    # The upper garden's arch has lost its crown.
    start=len(points)
    for sign in (-1,1):
        y=sign*1.83
        slab(0,y,1.48,1.52,.36,2.86,dark,.14)
        slab(0,y,1.36,1.35,.48,.16,edge,.09)
        for i in range(3):
            slab(0,y,1.04,1.06,.49+(i+1)*.52,.532,R.choice([stone,stone,dark]),.11)
        slab(0,y,1.18,1.23,2.12,.16,edge,.13)
        slab(0,y,1.29,1.31,2.25,.16,stone,.09)
        for j in [-1,1]:
            slab(-.52,y+.36*j,.18,.16,2.04,1.65,stone,.04)
        slab(-.54,y,.06,.30,1.99,1.54,coal)
        slab(-.583,y,.035,.036,1.81,1.04,gold)
    for j in range(15):
        if 5<=j<=11: continue
        a,b=tau*j/30+.003,tau*(j+1)/30-.003
        # Uneven break planes where the missing keystone pulled out blocks.
        verts=[(x,r*cos(t),2.24+r*sin(t)) for x in (-.52,.52)
               for t,r in [(a,1.32),(a,2.32),(.5*(a+b) if j==4 else b,2.32),
                           (b,1.32)]]
        add(verts,[(0,1,2,3),(7,6,5,4)]+[(k,k+4,(k+1)%4+4,(k+1)%4) for k in range(4)],
            R.choice([stone,edge,stone]))
    turn=Matrix.Rotation(.98,3,'Z')
    for i in range(start,len(points)):
        points[i]=turn@(points[i]*.68)+Vector((10.54,6.12,.47))


def grass(x,y,z,h):
    # Pale, wind-bent tufts only in the gaps around broken masonry.
    for _ in range(13):
        foot=Vector((x+R.uniform(-.19,.19),y+R.uniform(-.14,.14),z-.032))
        k=h*R.uniform(.45,1.18)
        mid=foot+Vector((R.uniform(-.10,.27),R.uniform(-.28,.28),.64))*k
        tip=mid+(mid-foot)*.57+Vector((R.uniform(.11,.39)*k,0,0))
        width=Vector((.034,R.uniform(-.04,.04),0))*k
        add([foot-width,foot+width,mid+width*.8,mid-width*.8,tip],
            [(0,1,2,3),(3,2,4)],R.choice([(.83,.65,.29),(.51,.46,.28),(.78,.74,.53)]))


def rubble(x,y,z,r):
    # Spalls gather at the base of the broken walls.
    n=R.randint(5,7)
    a=R.uniform(0,tau)
    ring=[Vector((cos(a+tau*i/n),sin(a+tau*i/n)*.78,0))*R.uniform(.69,1.24)*r for i in range(n)]
    mid=Vector((x,y,z))
    verts=[mid+v-Vector((0,0,.28*r)) for v in ring]
    verts.extend(mid+.74*v+Vector((0,0,r*.65+v.x*.42)) for v in ring)
    add(verts,[tuple(reversed(range(n))),tuple(range(n,2*n))]+
        [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],R.choice([stone,edge,dark]))


def make():
    # Court5 is flush with the garden. No patterned border or raised platform.
    slab(0,0,26.8,13.5,-.042,6.,stone,.29)
    # Recesses between the old supporting buttresses show on a lower camera.
    for i in range(8):
        x=-9.1+i*2.72
        slab(x,-6.91,.94,1.11,-.13,12.,stone,.16)
        slab(x,-6.91,1.15,1.27,-.062,.49,edge,.14)
        slab(x,-7.41,.42,.24,-.79,9.,dark,.06)
    slab(-3.,6.66,18.8,3.15,-.024,8.,edge,.24)
    wall(-10.3,5.94,[(0,3.84),(1.55,3.48),(2.8,2.16),(3.4,2.45),(4.43,1.44),
                     (5.1,1.22),(6.3,.53),(7.2,.49)])
    wall(-1.96,6.68,[(0,.87),(1.06,1.12),(1.47,1.72),(2.32,.89),(3.65,.51)])
    wall(-11.,-.92,[(0,2.95),(.94,2.37),(1.57,.81)])
    wall(8.36,-2.96,[(0,.61),(1.16,1.29),(1.94,1.57),(2.83,2.32),(4.54,2.64)])
    # The western side is a sunken grove. To the east three shallow steps
    # lead up, past a broken arch, to a second garden above the chasm.
    slab(8.46,8.43,9.1,4.16,.47,11.,edge,.28)
    for i in range(3):
        slab(6.51,5.34+.45*i,5.26,.446,.12+.166*i,.55,edge,.08)
    for j in range(4):
        slab(10.44+j*.041,5.34+.68*j,2.78,.671,.094+.13*j,.82,stone,.1)
    arch_gate()
    # Worn crossing stones turn into the upper cloister. Leave gaps for grass.
    for row in range(4):
        for col in range(5):
            if col==0 and row>1 or row==3 and col<3: continue
            slab(4.63+1.46*col+.23*row,6.88+.97*row,1.44,.948,
                 .494+R.uniform(-.01,.012),.19,R.choice([stone,edge]),R.uniform(.042,.136))
    wall(11.87,4.63,[(0,1.49),(1.45,2.51),(2.88,2.78)])
    for x,y,w,d,h in [(4.53,9.64,1.12,.68,.67),(10.75,3.97,3.15,.83,.53),
                      (9.83,9.78,3.28,.91,1.14),(12.93,1.27,.8,5.55,.54),
                      (-11.43,1.97,.65,6.93,.69),(-9.6,6.98,2.06,1.51,3.46)]:
        slab(x,y,w,d,h,6,stone,.11)
        slab(x,y,w+.14,d+.14,h+.114,.158,edge,.084)
    for i in range(9):
        slab(-9.63+2.36*i,-5.87,2.33,1.48,R.uniform(.012,.065),1.44,
             R.choice([stone,edge]),R.uniform(.045,.16))
    ivy(-3.12,5.414,.66,.56,.68)
    ivy(-1.94,6.156,1.04,.52,.79)
    ivy(9.1,9.251,1.254,1.21,.75)
    ivy(4.56,9.23,.784,.81,.34)
    ivy(10.85,3.485,.644,1.45,.52)
    ivy(8.37,-3.48,.78,.66,.64)
    ivy(5.13,-6.42,.525,1.31,.85)
    ivy(-4.49,-5.67,.375,1.41,.65)
    slab(3.02,5.95,1.54,1.65,.35,.61,edge,.19)
    for part in ('01   A name lost','02   A trace','03   Loose threads'):
        original(part,(2.20,-.12,.02),(3.13,5.96,.34),.55,-.24)
    courtyard_trees()
    for x,y,w,h in [(-8.6,-4.56,2.9,.46),(-5.5,-5.16,3.18,.29),
                    (4.98,-5.91,1.77,.44),(6.28,-5.86,.78,.86),(10.42,4.38,1.26,.48)]:
        slab(x,y,w,.91,h,h+.32,stone,.079)
        slab(x,y,w+.075,1.02,h+.085,.136,edge,.06)
    for x,y,z,r in [(-8.87,3.94,0,1.11),(-6.67,5.,0,.57),(-2.6,6.84,0,.64),
                    (.42,6.05,0,.45),(9.9,-2.13,0,.89),(10.5,3.87,0,.74),
                    (11.43,7.47,.47,.74),(-6.32,-4.97,0,.84),(6.76,-5.88,0,.92)]:
        for _ in range(5):
            spray(Vector((x+R.uniform(-r,r),y+R.uniform(-.31,.31),z+.155*r)),R.uniform(.27,.58)*r)
    # Separate patches at the foot of walls, in the gaps, and at the stair landing.
    for x,y,z,w,d in [(-8.49,2.58,0,.82,2.96),(-5.56,4.82,0,2.67,.83),
            (-.24,5.42,0,3.42,.54),(2.89,4.94,0,1.12,.56),(8.42,4.51,0,2.19,.54),
            (10.08,1.,0,1.45,3.2),(8.48,-3.35,0,1.21,1.63),(5.87,-5.32,0,2.1,.62),
            (-6.,-4.48,0,3.35,.69),(8.27,7.71,.49,2.5,.93),(11.76,1.76,-.044,.65,1.85),(6.72,9.65,.47,2.48,.78)]:
        for i in range(43):
            a,b=x+R.uniform(-w,w),y+R.uniform(-d,d)
            grass(a,b,z,R.uniform(.12,.43))
            if i%5==0: rubble(a,b,z,R.uniform(.055,.26))
    original('Near rocks',(0,-8.44,0),(0,-7.14,.15),.82,0.,.84)
    memorials()
    original('Far arcade',(0,23,-2.6),(2.4,22.4,-10.7),.87)
    original('Lost span',(0,22,-2.6),(2.4,21.53,-10.7),.87)
    original('The broken crossing',(0,34,3.),(8.9,31.,-11.3),.58,-.34)
    original('Ashen citadels',(0,55,0),(8.9,37.,-24.9),.65)
    original('Floating masonry',(0,34,7),(3.,17.,-4.15),.75)


def fit_joints(bm):
    """Seat touching meshes by a few millimetres, keeping each stone rigid.

    The source scene is a kit of disconnected solids. In particular the arcade
    voussoirs, stairs and city spires have coincident end caps at their joints.
    Separate exposed overlays and seat opposing caps just inside the adjoining
    block. Work on the export mesh only, in metres after instance scaling.
    """
    bm.verts.index_update()
    parts = {}
    for root in bm.verts:
        if root in parts:
            continue
        stack, block = [root], []
        while stack:
            v=stack.pop()
            if v in parts:
                continue
            parts[v]=block
            block.append(v)
            stack.extend(e.other_vert(v) for e in v.link_edges)
    bm.faces.ensure_lookup_table()
    bm.faces.index_update()
    bm.normal_update()
    for step in range(24):
        tree=BVHTree.FromBMesh(bm)
        joints={}
        for face in bm.faces:
            n=face.normal
            center=face.calc_center_median()
            block=parts[face.verts[0]]
            samples=[center]+[center.lerp(v.co,.6) for v in face.verts]
            for p in samples:
                for _,_,idx,_ in tree.find_nearest_range(p,.0011):
                    other=bm.faces[idx]
                    dest=parts[other.verts[0]]
                    if block is dest or abs(n.dot(other.normal))<.999:
                        continue
                    # Exclude neighbouring edges that have no common surface.
                    if any((e.link_loop_next.vert.co-e.vert.co).cross(p-e.vert.co).dot(other.normal)<-1e-8
                           for e in other.loops):
                        continue
                    left,right=face,other
                    if (len(block),block[0].index)>(len(dest),dest[0].index):
                        left,right=right,left
                    key=parts[left.verts[0]][0]
                    joint=(key.index,parts[right.verts[0]][0].index,
                           tuple(round(c,2) for c in left.normal))
                    joints[joint]=left,right,key,p
        if not joints:
            return
        shifts={}
        for left,right,key,p in sorted(joints.values(),key=lambda j:-j[2].index):
            n=left.normal
            offset=shifts.setdefault(key,Vector())
            peer=parts[right.verts[0]][0]
            delta=offset-shifts.get(peer,Vector())
            gap=(p-right.verts[0].co).dot(right.normal)*n.dot(right.normal)-(p-left.verts[0].co).dot(n)+delta.dot(n)
            if abs(gap)<.0015:
                # Vary the seat by block and pass to avoid pushing a row of
                # identical neighbours through the same plane on each pass.
                span=.0028+((key.index*7+step*5)%13)*.0003
                offset+=n*((span if gap>=0 or n.dot(right.normal)<0 else -span)-gap)
        print('Fitting',len(joints),'masonry joints')
        for key,offset in shifts.items():
            for v in parts[key]:
                v.co+=offset
    raise ValueError("Unresolved coplanar stonework")


def export(path):
    make()
    src=bpy.data.meshes.new('Shrine')
    src.from_pydata(points,[],faces)
    src.update()
    src.validate()
    assert len(src.polygons)==len(values)
    indices=src.attributes.new('source_vertex','INT','POINT')
    indices.data.foreach_set('value',list(range(len(points))))
    attr=src.attributes.new('paint','INT','FACE')
    attr.data.foreach_set('value',list(range(len(values))))
    bm=bmesh.new()
    bm.from_mesh(src)
    bmesh.ops.triangulate(bm,faces=bm.faces[:])
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_area()<1e-7],context='FACES')
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context="VERTS")
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    fit_joints(bm)
    tree=BVHTree.FromBMesh(bm)
    bm.to_mesh(src)
    bm.free()
    src.update()
    colors=src.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
    ids=src.attributes['paint'].data
    original_ids=src.attributes['source_vertex'].data
    tones=[]
    key=Vector((.53,1.,1.58)).normalized()
    for p in src.polygons:
        color=values[ids[p.index].value]
        if len(color)==4:
            for i in p.vertices:
                tones.extend(tree_colors[original_ids[i].value])
            continue
        normal=p.normal
        pos=p.center+normal*.018
        # Cone visibility in actual level geometry. Preserve the silk palette.
        horizon=[Vector((cos(a)*.85,sin(a)*.85,.55)) for a in (0,1.57,3.14,4.71)]
        hits=sum(tree.ray_cast(pos,v,1.14)[0] is not None for v in horizon if v.dot(normal)>-.02)
        sun=tree.ray_cast(pos,key,14.)[0] is None
        shade=(.57+.43*sun)*(1.-hits*.115)
        for i in p.vertices:
            unlit=color in (silk,thread) or color[1]>max(color[0]*1.08,color[2]*1.26)
            rgb=color[:3] if unlit else tuple(min(1.,ch*shade) for ch in color)
            tones.extend((*rgb,1.))
    colors.data.foreach_set('color',tones)
    src.attributes.remove(src.attributes['source_vertex'])
    src.attributes.remove(src.attributes['paint'])
    mat=bpy.data.materials.new('MemoryStone')
    src.materials.append(mat)
    obj=bpy.data.objects.new('Sanctum',src)
    bpy.context.scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_format='GLB',
        export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=False,
        export_cameras=False,export_lights=False,export_animations=False,export_yup=True)
    with path.open('rb') as f:
        magic,version,size,n,chunk=struct.unpack('<4sIII4s',f.read(20))
        data=json.loads(f.read(n))
    assert len(data['meshes'])==1
    assert 'COLOR_0' in data['meshes'][0]['primitives'][0]['attributes']
    print('SHRINE',len(src.polygons),'triangles',size,'bytes')


if __name__=='__main__':
    path=Path(sys.argv[sys.argv.index('--')+1]).resolve()
    if not bpy.app.background or path.exists() or path.suffix!='.glb':
        raise ValueError('Choose a new .glb output outside the source directory')
    export(path)
