def sculpt(emit):
    from math import cos,sin,pi,sqrt
    def loft(name,rings,mat=0):
        n=len(rings[0])
        v=[p for ring in rings for p in ring]
        f=[tuple(reversed(range(n)))]
        for i in range(0,len(v)-n,n):
            for j in range(n):
                a,b=i+j,i+(j+1)%n
                f.append((a,b,b+n,a+n))
        f.append(tuple(range(len(v)-n,len(v))))
        emit(name,v,f,mat)
    def angles(n):
        return [2*pi*i/n for i in range(n)]
    def stone(name,rings,mat=0,n=12):
        loft(name,[[(x+rx*cos(a),y+ry*sin(a),z) for a in angles(n)] for z,rx,ry,x,y in rings],mat)
    def beam(name,p,q,sections,mat=0,n=10):
        x,y,z=p
        dx,dy,dz=[b-a for a,b in zip(p,q)]
        length=sqrt(dx*dx+dy*dy+dz*dz)
        h=sqrt(dx*dx+dy*dy)
        ux,uy=(dy/h,-dx/h) if h else (1,0)
        vx,vy,vz=-dz*uy/length,dz*ux/length,(dx*uy-dy*ux)/length
        loft(name,[[(x+t*dx+a*ux*cos(k)+b*vx*sin(k),y+t*dy+a*uy*cos(k)+b*vy*sin(k),z+t*dz+b*vz*sin(k)) for k in angles(n)] for t,a,b in sections],mat)
    def relief(name,path,y,depth,mat):
        area=sum(x0*z1-x1*z0 for (x0,z0),(x1,z1) in zip(path,path[1:]+path[:1]))
        if area<0:path=path[::-1]
        loft(name,[[(x,y-d,z) for x,z in path] for d in [-depth,depth]],mat)
    # Deep folds around back and sides. The shape breaks into staggered blades at the hem.
    profiles=[(0,2.26,1.41,.20,.29),(0.35,2.21,1.38,.20,.27),(1.22,2.08,1.3,.15,.24),
              (2.9,1.88,1.19,.08,.21),(4.85,1.64,1.09,.03,.18),(6.28,1.73,.97,.0,.14),
              (7.36,1.83,.88,.0,.1),(7.97,1.53,.72,.0,.07),(8.46,.65,.47,0,.025)]
    cape=[]
    for z,w,d,x,h in profiles:
        ring=[]
        for j in range(91):
            u=j/90
            a=-1.1+u*(pi+2.2)
            a+=.038*sin(2*z/3+u*6)
            p=2*pi*(17*u+.26*sin(u*14)+.09*z+.23*cos(.49*z+2*a))
            dr=h*(.8*cos(p)-.22*cos(2*p)+.32*sin(5*a+z/4))
            ox=x+(w+dr)*cos(a)
            oy=.27+(d+dr)*sin(a)+max(0,3-z)*.21
            oz=z+max(0,1-z/3)*(.21+.20*cos(13*a+.7))*(.65+.35*cos(7*a))
            ring.append((ox,oy,oz))
        cape.append(ring)
    loft('Mantle | sweep', [r+[(x*.80,y*.81+.025,z) for x,y,z in r[::-1]] for r in cape],1)
    # Chiton, sash and armoured torso
    tunic=[]
    for z,w,d in [(.15,1.34,.89),(.42,1.33,.89),(1.56,1.18,.82),(3,1.06,.72),(4.2,1.04,.71),(5.18,.91,.65),(6.1,.82,.63)]:
        r=[]
        for a in angles(64):
            p=a*13+z*.53+sin(a*4+z*.2)
            dr=.079*cos(p)+.04*sin(5*a-.4*z)
            r.append(((w+dr)*cos(a),(d+dr)*sin(a)-.08,z+(.11+.1*cos(4*a))*max(0,1-z/3)))
        tunic.append(r)
    loft('Chiton',tunic,0)
    stone('Breastplate',[(5.04,.83,.55,0,0),(5.52,.90,.65,0,-.06),(6.32,1.11,.74,0,-.11),(7.4,1.39,.91,0,-.08),(7.88,1.31,.78,0,-.01),(8.39,.61,.58,0,-.13)],2,16)
    stone('Sash',[(4.98,1.01,.76,0,-.05),(5.12,1.08,.78,0,-.05),(5.41,.96,.74,0,-.05),(5.5,.9,.7,0,-.05)],1,18)
    for s in [-1,1]:
        # Greaves peeking below the split skirt
        stone('Sabatons',[(0,.37,.63,s*.75,-.45),(.18,.39,.68,s*.75,-.45),(.38,.33,.55,s*.72,-.42),(.86,.29,.31,s*.71,-.21)],1)
        # Flat layered apron plates
        for k in range(3):
            path=[(.24,5.18),(.96,5.32),(1.16,4.62),(.60,4.16),(.32,4.55)]
            relief('Tassets',[(s*(x+k*.04),z-.41*k) for x,z in path],-.64+.06*k,.115,1 if k==1 else 0)
        shoulder=(1.38*s,-.17,7.47)
        elbow=(1.49*s,-.76,5.97-.08*s)
        wrist=(.43*s,-1.56,6.28+.20*s)
        beam('Sleeve',shoulder,elbow,[(-.12,.44,.45),(.39,.52,.55),(.79,.42,.45),(1,.37,.38),(1.14,.18,.2)],1)
        beam('Vambrace',elbow,wrist,[(-.14,.19,.17),(0,.43,.42),(.28,.44,.47),(.71,.32,.35),(.96,.29,.32),(1.08,.23,.26)],0)
        for k in [0,.18]:
            beam('Cuff',elbow,wrist,[(.78+k,.32,.34),(.81+k,.35,.37),(.9+k,.33,.35)],3)
        for k in range(3):
            stone('Pauldron',[(7.24-.28*k,.64-.05*k,.73-.05*k,s*(1.46+.03*k),-.24-.11*k),
                              (7.39-.28*k,.67-.05*k,.76-.05*k,s*(1.46+.03*k),-.24-.11*k),
                              (7.83-.28*k,.53-.05*k,.61-.05*k,1.42*s,-.13-.12*k),
                              (8.16-.28*k,.18,.25,1.26*s,-.13-.12*k)],0 if k!=1 else 1)
        h=6.28+.20*s
        stone('Gauntlet',[(h-.20,.26,.2,.09*s,-1.65),(h-.04,.49,.31,.08*s,-1.70),(h+.18,.44,.3,.09*s,-1.68),(h+.27,.29,.23,.14*s,-1.61)],0)
        for k in range(4):
            beam('Finger',((.22-k*.136)*s,-1.86,h+.08),((.16-k*.136)*s,-1.98,h-.14),[(0,.087,.08),(.45,.084,.09),(1,.059,.055)],0,6)
    # Cowl layers form sloping, broken chevrons across the chest
    for k in range(4):
        rings=[]
        for t,w,d in [(0,.93,.98),(.19,1.04,1.10),(.51,1.03,1.05),(1,.84,.90)]:
            ring=[]
            for a in angles(36):
                X,Y=cos(a),sin(a)
                dx=.075*sin(5*a+2*k)*cos(t*3.14)
                ring.append((X*(w*(1.88-.26*k)+dx),Y*(d*(1-.022*k)+dx)-.15-.055*k,7.47+.21*k+t*.65-max(0,-Y)**4*(.69-.08*k)+.12*X*(-1)**k))
            rings.append(ring)
        loft('Cowl',rings,1 if k in (0,3) else 0)
    # Hood revolves around the bowed face, with returned interior edge
    hood=[]
    for y,z,w,h,f in [(.59,9,.18,.28,0),(.36,9,.61,.78,0),(-.11,9,.79,.999,0),(-.68,8.99,.88,.96,.25),
                       (-1.15,8.93,.85,.88,.55),(-1.48,8.85,.72,.75,1),(-1.54,8.84,.61,.66,1),(-1.23,8.85,.56,.57,.7)]:
        ring=[]
        for a in angles(28):
            x,v=cos(a),sin(a)
            ring.append((x*w*(1-.18*v),y-f*(.32*v+.12*v**6),z+h*v-.19*f*x*x+.04*x))
        hood.append(ring)
    loft('Hood',hood,0)
    stone('Veiled face',[(8.06,.16,.19,0,-1.17),(8.3,.45,.33,0,-1.24),(8.77,.60,.36,0,-1.3),(9.13,.48,.33,0,-1.36),(9.46,.25,.22,0,-1.41)],2,12)
    # Greatsword with diamond-section blade, angular quillons and ridged fuller
    Y=-1.65
    loft('Blade', [[(-w,Y,z),(0,Y-d,z),(w,Y,z),(0,Y+d,z)] for z,w,d in [(0,.025,.02),(.54,.22,.101),(3.8,.332,.155),(4.11,.43,.19),(4.55,.36,.16)]],3)
    relief('Fuller',[(0,1.06),(.07,3.84),(0,4.23),(-.07,3.84)],Y-.136,.036,1)
    stone('Hilt',[(4.28,.22,.19,0,Y),(4.75,.18,.17,0,Y),(5.63,.16,.15,0,Y),(5.91,.32,.27,0,Y),(6.25,.23,.22,0,Y)],2,10)
    for z in (4.68,4.89,5.46,5.66):
        stone('Grip collar',[(z,.18,.17,0,Y),(z+.06,.2,.19,0,Y),(z+.104,.18,.17,0,Y)],3)
    for s in [-1,1]:
        path=[(0,4.55),(.37,4.58),(1.12,4.26),(1.42,4.32),(1.18,3.88),(.32,4.23),(0,4.17)]
        relief('Guard',[(s*x,z) for x,z in path],Y,.14,0)
    relief('Guard crest',[(0,4.86),(.42,4.39),(0,3.79),(-.42,4.39)],Y,.225,3)
    relief('Guard intaglio',[(0,4.62),(.17,4.39),(0,4.05),(-.17,4.39)],Y-.23,.023,2)

