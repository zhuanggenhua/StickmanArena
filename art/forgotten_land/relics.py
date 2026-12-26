# Breakages, overgrown bridge ends and the thread-bare silk of the high road
group('35  |  Remnants')
random.seed(215)
for j in range(84):
    a=R(-1,1);b=R(-1,1)
    chip(.14+a*2.65,22+b*1.6,-3+R(-3.3,.78),R(.04,.28),pick([B,D,C]))
for j in range(16):
    box(0,0,0,R(.25,1.55),R(.29,.54),R(.56,2.08),pick([B,D,C]),tr(R(-1.4,.36),R(20.55,23.55),R(-4.6,-3.65))@rot(R(-.13,.13),R(-.32,.28),R(-.24,.24)))
for a in (1,2,3):
    box(0,0,0,.95,2.6,.27,C,tr(-1.65+a*1.54,22.19,-2.45+.12*a)@rot(0,-.06*a,-.09))
done('Lost span')
random.seed(54)
for a in [(8,-3.25,1.13,17,.54),(-9.44,4.88,2.13,34,1.34),(-5.87,5.8,1.32,33,.49),(10.95,4.13,1.3,43,1.28),(12,-5.43,.87,19,.68)]:
    bed(*a)
for j in range(48):
    x=R(3,12);y=R(-5.85,-4)
    chip(x,y,.018,R(.035,.12),pick([D,C,W]))
for i in range(182):
    x=R(-10,10);y=pick([-1,1])*R(4.65,6.65)
    chip(x,y,.018,R(.022,.118),pick([D,B,C]))
done('Shingle')
for i in [8,24,40]:
    j= -1
    base=(tr(7.63,5.73,-.02)@rot(0,0,1))@V(((i+.5)*.51,1.54*j,.115*i+.95))
    pole(base,base+V((0,0,1.85)),.031,E,.02,8)
    pole(base+V((0,0,1.85)),base+V((0,0,2.14)),.062,M,.0,6)
    for l in range(5):
        vv=[];ff=[];length=R(1.30,2.16)
        for k in range(22):
            t=k/21
            for b in (0,1):
                v=(b+l)/5-.5
                vv.append(tuple(base+V((t*length,sin(t*6+v)*.18,t**.85*.32*sin(6.4*t+v*.4)-t*.35+v*.65+1.49))))
            if k:ff.append((k*2-2,k*2,k*2+1,k*2-1))
        add(vv,ff,pick([W,W,A]))
done('Wind signs   /   ascent')
# Splinters of the causeway framing the broken pylons
for side in [-1,1]:
    for i in range(54):
        h=R(-5,8);x=side*R(11,18)
        chip(x,R(10,30),h,R(.026,.19),pick([F,B,D]))
done('Fine gravel')
random.seed(181)

