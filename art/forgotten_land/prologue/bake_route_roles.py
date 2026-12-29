"""Run with Blender 4.4 in background, --python bake_route_roles.py [-- Sentry Companion].

Read only the game's 28 Idle, skin, limbs and round head (parts 0..9).
The head, grip and elbow attachments follow their live rig points. The original
Spartan shield, long spear, crest and sandals aren't worn by the pass guards.
The new flat accessories use the same atlas coordinates as bake_prologue.py.
"""
import base64
import json
import math
import struct
import sys
from pathlib import Path

import bpy
from mathutils import Vector

folder = Path(__file__).resolve().parent
source = folder.parents[2] / "assets/rigs/spartan"
rig = json.loads((source / "rig.json").read_text(encoding="utf-8-sig"))
idle = rig["motions"]["Idle"]
bones = list(struct.iter_unpack("<6f", base64.b64decode(idle["frames"])))
assert len(bones) == rig["bones"] * len(idle["orders"])
ink = "110f17"
iron = "293342"
light = "788897"
wine = "741d2d"
crimson = "b72d3d"
gold = "e3a853"
bronze = "b96d30"
linen = "f5e2bb"


def v(x, y):
    return Vector((x, y))


def normal(vec):
    return v(vec.y, -vec.x).normalized()


def bone(k, x=0, y=0):
    a, b, c, d, e, f = pose[k]
    return v(a*x+c*y+e, b*x+d*y+f)


def skin(i):
    return [sum((bone(k, x, y)*w for k, x, y, w in weights), v(0, 0))
            for weights in rig["parts"][i]["weights"]]


def polygon(color, vertices, ids=None, uv=None):
    global depth
    depth += .012
    offset = len(points)
    for p in vertices:
        # Foot contact in 28 Idle is at rig-space y=-4, or 324.24 cell pixels.
        x, y = 192 + .94*p.x, 328 + .94*p.y
        assert 1 < x < 479 and 1 < y < 479, (cell, p)
        points.append((x + 480*(cell % 4), -y - 480*(cell // 4), depth))
    uvs.extend(uv or [(0, 0)]*len(vertices))
    if color not in colors:
        colors.append(color)
    if ids:
        triangles = [tuple(offset+j for j in ids[i:i+3]) for i in range(0, len(ids), 3)]
    else:
        triangles = [tuple(range(offset, offset+len(vertices)))]
    faces.extend(triangles)
    indices.extend([colors.index(color)]*len(triangles))


def dot(p, radius, color):
    polygon(color, [p+radius*v(math.cos(a*math.tau/20), math.sin(a*math.tau/20))
                    for a in range(20)])


def stroke(color, width, vertices, round_ends=True):
    for a, b in zip(vertices, vertices[1:]):
        n = normal(b-a) * (.5*width)
        polygon(color, [a-n, b-n, b+n, a+n])
    if round_ends:
        for a in vertices:
            dot(a, width*.5, color)


def panel(origin, x_axis=v(1, 0), y_axis=v(0, 1)):
    def draw(color, coords, edge=0, edge_color=ink):
        vv = [origin + x_axis*x + y_axis*y for x, y in coords]
        polygon(color, vv)
        if edge:
            stroke(edge_color, edge, vv+vv[:1])
    return draw


def cuff(a, b, start, end, color, radius=7, edge=2.7):
    p, q = a.lerp(b, start), a.lerp(b, end)
    n = normal(b-a) * radius
    polygon(color, [p-n, q-n, q+n, p+n])
    if edge:
        stroke(ink, edge, [p-n, q-n, q+n, p+n, p-n])


def bandage(a, b):
    cuff(a, b, .23, .82, linen, 7.1, 2.7)
    side = normal(b-a)*6.9
    for t in (.35, .51, .68):
        stroke("a8875c", 1.7, [a.lerp(b, t-.07)-side, a.lerp(b, t+.06)+side], False)


def helmet():
    # This socket is the original helmet's centre, not a separate head.
    at = bone(140)
    side = (bone(140, 1)-at).normalized()
    d = panel(at, side, -normal(side))
    # Dark cloth below a strip of the blank, white round head.
    d("30232b", [(-27, -1), (-6, 3), (32, -3), (31, 10), (25, 20), (15, 29),
                 (1, 33), (-18, 26), (-28, 15)], 3.1)
    d("49323c", [(-8, 7), (29, 0), (13, 8), (-6, 13)])
    d("140f19", [(-13, 18), (24, 10), (8, 18), (19, 16), (10, 24), (-5, 26)])
    d(iron, [(-39, 13), (-35, -10), (-32, -24), (-25, -34), (-15, -40),
             (-3, -43), (7, -42), (22, -37), (31, -28), (35, -14), (38, -9),
             (32, -10), (-5, -9), (-10, 10), (-17, 20), (-33, 19)], 3.2)
    d("47556a", [(-32, -16), (-26, -31), (-16, -38), (-7, -40), (9, -40),
                 (20, -35), (26, -29), (14, -32), (7, -32), (-8, -29), (-17, -16)])
    d("8297a8", [(-24, -29), (-14, -37), (-4, -39), (-13, -35), (-20, -28)])
    d("191c29", [(-31, -13), (4, -18), (26, -17), (33, -22), (34, -13),
                 (-13, -6), (-20, 12), (-35, 13)])
    d("526174", [(-6, -44), (5, -44), (14, -38), (23, -23), (24, -15),
                 (16, -13), (10, -29), (1, -39)], 2.2)
    d(light, [(-4, -43), (5, -43), (11, -37), (15, -30), (6, -39)])
    d("3d4b60", [(-36, -16), (28, -21), (37, -19), (42, -11), (26, -12),
                 (25, 6), (21, 11), (17, 6), (16, -9), (-6, -6), (-17, 25),
                 (-34, 19), (-29, -7), (-36, -5)], 2.9)
    d(light, [(-34, -14), (29, -19), (36, -17), (26, -17), (-31, -10)])
    d("8191a0", [(-13, -5), (-9, -6), (-18, 21), (-21, 19)])
    d("1b202b", [(-26, -4), (-19, -5), (-25, 17), (-31, 17)])
    for x in (-23, -4):
        dot(at+side*x+normal(side)*10, 2.3, gold)


def mantle():
    # Two ragged tails behind the rear elbow.
    wave = 6*math.sin(phase)
    d = panel(bone(25))
    d("5c1725", [(3, -1), (20, 15), (-3, 58), (-23, 87), (-21, 67),
                 (-46, 91+wave), (-40, 74), (-69, 85+wave), (-48, 55),
                 (-55, 59), (-34, 27), (-19, 7)], 3.1)
    d(crimson, [(-23, 15), (-45, 47), (-32, 42), (-57, 73+wave), (-29, 55),
                (-12, 36), (-1, 13)])
    d("942232", [(-9, 23), (-22, 54), (-35, 77+wave), (-10, 59), (7, 30)])


def collar():
    d = panel(bone(25))
    d(wine, [(-4, -7), (24, -5), (38, 15), (21, 27), (10, 22), (-11, 25),
             (-31, 17), (-26, 6)], 3.0)
    d(crimson, [(-26, 14), (-18, 5), (6, 0), (19, 13), (-2, 7)])
    d("451424", [(-20, 16), (7, 14), (25, 22), (20, 25), (9, 21), (-7, 22)])
    for c, r in [(ink, 7), (bronze, 5), (gold, 3)]:
        dot(bone(25)+v(9, 16), r, c)


def javelin():
    hand = bone(136)
    up = (bone(136, 1)-hand).normalized()
    d = panel(hand, -normal(up), -up)
    d("64351e", [(-3.8, -87), (3.8, -87), (3.8, 42), (0, 49), (-3.8, 42)], 2.4)
    d("ad7045", [(-2.6, -78), (-.5, -78), (-.5, 40), (-2.6, 40)])
    d("8496a7", [(0, -128), (11, -92), (5, -82), (-5, -82), (-11, -92)], 2.9)
    d("e5eded", [(0, -121), (-1, -85), (-9, -92)])
    d("4d566a", [(0, -118), (3, -90), (9, -92), (4, -84), (0, -84)])
    d(gold, [(-6, -84), (6, -84), (6, -74), (-6, -74)], 2.5)
    d(light, [(-4, 34), (4, 34), (4, 43), (0, 49), (-4, 43)], 2.4)
    d(wine, [(-5, -14), (5, -14), (5, 15), (-5, 15)], 2.1)


def signal_pose(t):
    # Lift the standard, plant on cel 5 and point the free hand at the party.
    # Rotate the original skin palette in model space, keeping the feet and
    # head on the idle track so this one-shot can enter the loop again.
    def pivot(ids, centre, angle):
        c, s = math.cos(angle), math.sin(angle)
        for k in ids:
            a, b, u, w, x, y = pose[k]
            x, y = x-centre.x, y-centre.y
            pose[k] = (c*a-s*b, s*a+c*b, c*u-s*w, s*u+c*w,
                       c*x-s*y+centre.x, s*x+c*y+centre.y)

    lift = (0, .24, .78, 1, .74, 0, 0, 0, 0, 0, 0, 0)[t]
    reach = (0, .15, .34, .52, .78, 1, 1, 1, .84, .51, .18, 0)[t]
    palm = (0, .25, .67, 1, .56, -.25, -.28, -.24, -.18, -.07, .04, 0)[t]
    before = skin(9)[12].lerp(bone(28), .065)
    pivot(range(25, 30), bone(25), .54*lift)
    pivot((28, 29), bone(28), -.41*lift)
    pivot((31, 32, 33, 34, 35, 136), bone(31), -.99*reach)
    pivot((34, 35, 136), bone(34), -1.25*palm)
    after = skin(9)[12].lerp(bone(28), .065)
    return v(after.x-before.x - 4*lift, -16*lift)


def standard():
    grip = skin(9)[12].lerp(bone(28), .065)
    foot = v(-55, -9) + pole_shift
    up = (grip-foot).normalized()
    side = -normal(up)
    top = foot+up*281
    for c, w in [(ink, 10.0), ("8b502d", 5.8)]:
        stroke(c, w, [foot, top])
    stroke("db9259", 1.8, [foot-side*1.8, top-side*1.8])
    tip = panel(top, side, -up)
    tip(bronze, [(-9, 2), (-12, -9), (0, -25), (12, -9), (9, 2)], 3.0)
    tip(gold, [(0, -22), (0, -3), (-9, -9)])
    tip(ink, [(-3, -10), (0, -15), (4, -10), (0, -6)])
    tip(gold, [(-7, 1), (7, 1), (7, 7), (-7, 7)], 2.6)
    # Cloth is only pinned at the pole. Phase lag produces a small travelling wave.
    def flutter(x, y):
        return top-side*x-up*(y+8*(x/100)*math.sin(phase-x*.042+.008*y))
    def flag(c, coords, w=0):
        pts = [flutter(x, y) for x, y in coords]
        polygon(c, pts)
        if w:
            stroke(ink, w, pts+pts[:1])
    flag("b73d24", [(4, 11), (22, 8), (44, 10), (63, 16), (78, 17), (101, 13),
                     (84, 31), (92, 29), (74, 45), (96, 43), (89, 54),
                     (74, 64), (60, 64), (77, 69), (93, 69), (81, 78),
                     (68, 82), (42, 77), (26, 83), (36, 86), (20, 95), (4, 98)], 3)
    flag("762723", [(5, 14), (21, 10), (13, 23), (17, 49), (8, 84), (5, 92)])
    flag("de5f31", [(21, 12), (41, 12), (57, 17), (32, 21), (22, 35)])
    flag("7b2120", [(6, 95), (11, 80), (38, 65), (49, 55), (44, 70),
                    (64, 61), (53, 66), (74, 73), (84, 72), (70, 80), (40, 75)])
    flag("e49a4c", [(6, 15), (26, 11), (43, 13), (66, 20), (88, 18),
                    (78, 23), (62, 23), (36, 16), (24, 15), (6, 19)])
    flag("862c21", [(56, 17), (66, 19), (77, 18), (61, 30), (50, 51), (55, 30)])
    # Broken bronze ring on the banner, deliberately different from the shield.
    arc = [flutter(34+18*math.cos(a*.29), 46+18*math.sin(a*.29)) for a in range(-8, 9)]
    stroke("f6c376", 5, arc)
    flag("fbd287", [(31, 31), (25, 48), (31, 55), (36, 47)])
    flag("f6bf6e", [(5, 84), (30, 74), (54, 73), (31, 78), (5, 90)])
    for y in (12, 88):
        tip("d2a06a", [(-8, y), (5, y), (5, y+9), (-8, y+9)], 2.4)
    # Short wind-torn trailing streamer underneath the missing corner.
    flag("ad3722", [(3, 101), (24, 97), (48, 88), (64, 88), (50, 94),
                    (56, 94), (27, 106), (3, 112)], 2.4)
    cuff(foot, top, .00, .047, bronze, 5.2, 2)


def head_wrap():
    at = bone(140)
    side = (bone(140, 1)-at).normalized()
    d = panel(at, side, -normal(side))
    d(linen, [(-33, -11), (-27, -22), (-19, -27), (29, -17), (34, -7),
              (33, 1), (1, -4), (-28, -7)], 2.7)
    d("c3a276", [(-29, -14), (32, -7), (32, -4), (-1, -9)])
    d("cead83", [(-25, -20), (-18, -25), (22, -16), (0, -17)])
    d("8e3929", [(-19, -19), (-15, -15), (-10, -16), (-8, -11),
                  (-14, -9), (-21, -12)])
    d("c9ab7e", [(-30, -17), (-44, -8), (-49, -1), (-41, -2),
                  (-46, 11), (-36, 5), (-26, -9)], 2.5)
    d(linen, [(-36, -20), (-27, -19), (-25, -10), (-34, -7), (-39, -12)], 2.5)


def pauldron():
    d = panel(bone(25))
    d("743e24", [(-22, 11), (5, 17), (-8, 33), (-19, 28), (-24, 23), (-31, 19)], 2.8)
    d(bronze, [(-28, 16), (-22, 5), (-13, -2), (1, -4), (12, 4),
               (13, 17), (2, 24), (-13, 23)], 3.1)
    d(gold, [(-24, 13), (-17, 4), (-6, 0), (3, 1), (-3, 6), (-14, 9)])
    d("794128", [(-21, 17), (-3, 17), (8, 11), (10, 16), (1, 21), (-11, 21)])
    d("fed48a", [(-23, 15), (-9, 18), (3, 17), (8, 14), (2, 20), (-11, 20)])
    for c, r in [(ink, 5.9), ("397c70", 4.2), ("6fb3a0", 2)]:
        dot(bone(25)+v(1, 10), r, c)


def accessories(is_guard):
    if is_guard:
        mantle()
        javelin()
    else:
        standard()
    for i in idle["orders"][frame]:
        if i > 9:
            continue
        p = rig["parts"][i]
        polygon(p["sheet"], skin(i), p["indices"], p["uv"])
        if i == 2:
            if is_guard:
                cuff(bone(34), bone(136), .25, .76, iron, 7.7)
                cuff(bone(34), bone(136), .56, .76, gold, 7.9, 1.8)
            else:
                bandage(bone(34), bone(136))
        if i == 3:
            if is_guard:
                cuff(bone(44), bone(45), .22, 1.32, iron, 7.2)
                cuff(bone(44), bone(45), .19, .41, light, 7.2, 2)
            else:
                bandage(bone(44), bone(44).lerp(bone(45), 1.42))
        if i == 7:
            cuff(bone(4), bone(30), .03, .19, wine if is_guard else bronze, 12)
            if is_guard:
                collar()
            else:
                pauldron()
        if i == 8:
            helmet() if is_guard else head_wrap()
        if i == 9:
            cuff(bone(28), skin(9)[12], .32, .77, iron if is_guard else bronze, 7.3)
            cuff(bone(28), skin(9)[12], .65, .78, gold, 7.6, 1.9)


def material(c):
    m = bpy.data.materials.new(str(c))
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    em = t.nodes.new("ShaderNodeEmission")
    out = t.nodes.new("ShaderNodeOutputMaterial")
    if isinstance(c, str):
        em.inputs[0].default_value = tuple(((int(c[i:i+2], 16)/255+.055)/1.055)**2.4
                                           for i in (0, 2, 4)) + (1,)
        t.links.new(em.outputs[0], out.inputs[0])
    else:
        tex = t.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(source/f"sheet_{c}.png"))
        uv = t.nodes.new("ShaderNodeTexCoord")
        transparent = t.nodes.new("ShaderNodeBsdfTransparent")
        mix = t.nodes.new("ShaderNodeMixShader")
        for a, b in [(uv.outputs["UV"], tex.inputs[0]), (tex.outputs[0], em.inputs[0]),
                     (tex.outputs[1], mix.inputs[0]), (transparent.outputs[0], mix.inputs[1]),
                     (em.outputs[0], mix.inputs[2]), (mix.outputs[0], out.inputs[0])]:
            t.links.new(a, b)
    return m


def bake(name):
    global points, uvs, faces, colors, indices, pose, phase, frame, cell, depth, pole_shift
    assert name in ("Sentry", "Companion", "Rally")
    points, uvs, faces, colors, indices = [], [], [], [], []
    for cell in range(12):
        depth = 0
        phase = math.tau*cell/12
        frame = cell*5
        pose = bones[frame*rig["bones"]:(frame+1)*rig["bones"]]
        pole_shift = signal_pose(cell) if name == "Rally" else v(0, 0)
        accessories(name == "Sentry")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.samples = 12
    s.cycles.use_denoising = False
    s.cycles.transparent_max_bounces = 24
    s.render.film_transparent = True
    s.view_settings.view_transform = "Standard"
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = 1920, 1440, 100
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.render.image_settings.compression = 80
    dest = folder.parents[2] / "assets/court/forgotten/cast" if name == "Rally" else folder
    s.render.filepath = str(dest/(name+".png"))
    camera = bpy.data.objects.new("Cel", bpy.data.cameras.new("Orthographic"))
    s.collection.objects.link(camera)
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 1920
    camera.location = (960, -720, 90)
    s.camera = camera
    mesh = bpy.data.meshes.new(name + " ink")
    mesh.from_pydata(points, [], faces)
    for color in colors:
        mesh.materials.append(material(color))
    mesh.polygons.foreach_set("material_index", indices)
    layer = mesh.uv_layers.new()
    for loop in mesh.loops:
        x, y = uvs[loop.vertex_index]
        layer.data[loop.index].uv = (x, 1-y)
    s.collection.objects.link(bpy.data.objects.new(name, mesh))
    prefs = bpy.context.preferences.addons["cycles"].preferences
    if any(dev.type == "OPTIX" for dev in prefs.get_devices_for_type("OPTIX")):
        prefs.compute_device_type = "OPTIX"
        for dev in prefs.devices:
            dev.use = dev.type == "OPTIX"
        s.cycles.device = "GPU"
    bpy.ops.render.render(write_still=True)


targets = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
for name in targets or ("Sentry", "Companion"):
    bake(name)
