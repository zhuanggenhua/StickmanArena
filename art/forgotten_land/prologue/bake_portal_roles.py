"""Blender 4.4, --background --factory-startup --python bake_portal_roles.py.
Map-only costumes fitted to the stock 05_03 Idle and Running motions.
The 11_03 pirate and 16_03 police hats in the complete gallery are not
present as isolated sockets in the game's 05/28 export. Keep 05's head,
arms, hands and legs. Attach an original hat to 30 (.44,-.55), garment
to 36/5 and sleeve cuffs to 7/10,16/19. No edits to the classic roster.
"""
from pathlib import Path
import sys

# Use the same projection, UV skinning and transparent renderer as the
# first three costumes. Avoid the legacy script's top-level export loop.
base = Path(__file__).resolve().parent
original = (base/'bake_costumes.py').read_text(encoding='utf-8-sig')
exec(compile(original[:original.index('def seam(')], 'bake_costumes.py', 'exec'))
render = original[original.index('def material('):original.index('targets=sys.argv')]
start = render.index('    src=')
end = render.index('    bone=', start)
exec(compile(render[:start] + """    clip=rig['motions']['Run' if name.endswith('Run') else 'Idle']
    length=len(clip['orders'])
    assert length == 60
""" + render[end:], 'bake_costumes.py', 'exec'))

gold = 'f1ba45'
light = 'ffed9b'
linen = 'fff1c7'
red = 'd94134'
navy = '243652'
teal = '137d83'
shadow = '142035'


def basis(origin, x, y):
    def point(a, b):
        return origin + x*a + y*b
    def poly(c, coords, width=0):
        vertices = [point(a,b) for a,b in coords]
        draw(c, vertices)
        if width:
            outline(vertices + vertices[:1], ink, width)
    return point, poly


def head():
    axis = unit(pos(30,1)-pos(30))
    p, band = basis(pos(30,.44,-.55), axis, -ort(axis))
    if sailor:
        # Turned-up dark brim and a brass compass rose.
        band('264351',[(-43,-16),(-35,-35),(-25,-44),(2,-49),(17,-47),
                       (28,-39),(37,-26),(40,-11)],3.8)
        band(teal,[(-34,-34),(-23,-42),(-7,-44),(-22,-38),(-25,-32)])
        brim=[(-62,-36),(-29,-27),(-12,-29),(11,-45),(25,-44),
              (34,-33),(58,-39),(47,-14),(33,-6),(-2,-9),(-30,-4),(-46,-9)]
        band('18303e',brim,4)
        band('1b4d57',[(-54,-30),(-33,-23),(-10,-25),(-27,-11),(-42,-12)])
        outline([p(a,b) for a,b in [(-57,-31),(-30,-23),(-11,-25),(13,-41),
                                      (24,-40),(33,-29),(53,-35)]],gold,3.6)
        outline([p(-42,-11),p(-27,-8),p(5,-13),p(33,-10)],'ac6a2b',2.6)
        for r,c in ((10.5,ink),(8,gold),(5,shadow)):
            circle(p(16,-23),r,c)
        band(light,[(16,-35),(18,-25),(26,-23),(18,-21),(16,-11),
                    (14,-21),(6,-23),(14,-25)])
    else:
        # A peaked conductor's cap. The gold winged wheel remains on the front.
        band(navy,[(-43,-23),(-41,-39),(-25,-47),(17,-54),(35,-51),
                   (48,-41),(48,-31),(33,-19),(-32,-10)],4)
        band('465e7a',[(-40,-36),(-23,-45),(16,-51),(32,-49),(6,-46),(-29,-35)])
        band(shadow,[(-41,-26),(-10,-27),(34,-34),(46,-35),(31,-21),(-35,-12)])
        band(red,[(-36,-20),(33,-27),(34,-13),(-34,-7)],3)
        band('17192b',[(-7,-12),(35,-17),(52,-12),(42,-7),(28,-5)],3.6)
        outline([p(-27,-11),p(-10,-12),p(32,-17)],gold,2.6)
        for x in [-1,1]:
            band(gold,[(14+x*a,b) for a,b in [(0,-24),(18,-28),(13,-20),(0,-18)]])
        for r,c in ((10,ink),(8,gold),(5,light),(3,navy)):
            circle(p(14,-24),r,c)


def scarf():
    # Only the free ends move independently of the collar.
    wave = math.sin(frame*math.tau/60)*7
    speed = 1 if name.endswith('Run') else 0
    p, band = basis(pos(36),v(1,0),v(0,1))
    low = 28+wave-20*speed
    band('075361',[(-7,-3),(-47,6),(-60,23),(-88,low),(-69,low+7),
                   (-72,low+17),(-44,low+4),(-35,17),(4,10)],3.2)
    upper = wave-16*speed
    band('139e9b',[(6,5),(-35,14),(-57,upper+3),(-78,upper),
                    (-110,upper+8),(-94,upper-5),(-102,upper-16),
                    (-78,upper-14),(-51,upper-9),(-34,-4),(-5,-7)],3.3)
    band('5bd7bf',[(-93,upper-12),(-75,upper-10),(-54,upper-6),(-80,upper-7)])
    line(p(-85,upper-12),p(-88,upper+1),gold,3.2)


def jacket():
    down = (pos(5)-pos(36))/80
    p, coat = basis(pos(36),unit(ort(down)),down)
    if sailor:
        coat(linen,[(-21,6),(-10,0),(16,1),(29,15),(21,62),(27,81),
                    (-23,81),(-26,58),(-30,22)],3.8)
        coat('214657',[(-27,4),(-14,1),(4,30),(0,58),(-2,83),(-28,90),
                        (-22,45),(-31,18)],2.8)
        coat('214657',[(20,2),(31,10),(24,46),(25,83),(17,82),(15,30)],2.4)
        coat(teal,[(-24,-1),(4,3),(29,-1),(24,10),(8,22),(-22,12)],3)
        coat('41bdb0',[(-18,3),(9,8),(24,2),(10,13)])
        coat('673123',[(-24,62),(23,61),(24,74),(-25,76)],2.8)
        coat(gold,[(3,60),(18,60),(18,75),(3,75)],2.5)
        coat('673123',[(7,64),(14,64),(14,71),(7,71)])
        for h in (32,47):
            circle(p(-5,h),2.6,gold)
    else:
        coat(navy,[(-26,12),(-14,0),(17,0),(28,10),(22,54),(29,83),(11,85),
                   (5,76),(-1,85),(-28,84),(-23,50)],3.2)
        coat(shadow,[(-26,12),(-17,8),(-15,64),(-5,82),(-25,81),(-20,43)])
        coat(linen,[(-8,0),(19,0),(10,32)])
        coat(red,[(3,2),(13,2),(11,9),(15,26),(9,33),(4,24),(7,9)])
        coat('3e5670',[(-18,1),(-8,0),(10,34),(-15,18),(-9,15)],2)
        coat('3e5670',[(19,0),(26,9),(21,13),(24,17),(10,34)],2)
        for h in (39,54,69):
            for x in (-1,15):
                circle(p(x,h),2.6,gold)
        # The pocket watch hangs from the vest, not the wrist.
        outline([p(-14,35),p(-11,48),p(3,54),p(18,46)],gold,2.4)
        h = 64 + 1.5*math.sin(frame*math.tau/60)
        for r,c in ((12,ink),(10,gold),(7.4,linen)):
            circle(p(-9,h),r,c)
        outline([p(-9,h-5),p(-9,h),p(-5,h+2)],ink,1.8)


def sleeve_joint(upper, near):
    i = 7 if near else 16
    a,b = (pos(i),pos(i+3)) if upper else (pos(i+3),pos(i+3,2.24))
    tone = (linen if near else 'd8c694') if sailor else (navy if near else shadow)
    if upper:
        for w,c in ((19,ink),(13,tone)):
            outline([a,b],c,w)
        return
    q = a.lerp(b,.69 if sailor else .79)
    line(a,q,ink,18)
    line(a,q,tone,13)
    circle(a,6.5,tone)
    cross = ort(unit(b-a))*7
    for f,c,w in ((.79,teal if sailor else gold,4),(.96,ink,2.5)):
        c0 = a.lerp(q,f)
        line(c0-cross,c0+cross,c,w)


def draw_pose():
    if sailor:
        scarf()
    for i in clip['orders'][frame]:
        if i in (7,12):
            continue
        if i == 8:
            jacket()
            continue
        stock(i)
        if i == 9:
            head()
        if i in (0,10):
            sleeve_joint(True,i==10)
        if i in (6,11):
            sleeve_joint(False,i==11)


choices = ('Navigator','NavigatorRun','Conductor','ConductorRun')
targets = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else choices
for name in targets:
    assert name in choices
    sailor = name.startswith('Navigator')
    build(name)
