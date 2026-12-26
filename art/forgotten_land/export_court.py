"""Run with Blender 4.4 -b ForgottenLand.blend -P export_court.py. No edits to the master."""
import bpy
from pathlib import Path

scene = bpy.context.scene
scene.frame_set(1)
cam = scene.camera
destination = Path(bpy.data.filepath).parents[2] / "assets/court/forgotten"
destination.mkdir(parents=True, exist_ok=True)
cycles = bpy.context.preferences.addons["cycles"].preferences
if any(d.type == "OPTIX" for d in cycles.get_devices_for_type("OPTIX")):
    cycles.compute_device_type = "OPTIX"
    for d in cycles.devices:
        d.use = d.type == "OPTIX"
    scene.cycles.device = "GPU"
else:
    scene.cycles.device = "CPU"

def render(name, width, height):
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.color_mode = "RGB"
    scene.render.filepath = str(destination / (name + ".png"))
    bpy.ops.render.render(write_still=True)

# Overscan gives the camera room to move during jumps, clone skills and the result.
scene.cycles.samples = 12
cam.data.lens = 43 / 1.65
for col in bpy.data.collections:
    col.hide_render = col.name[:2] in {"40", "45", "50", "51", "60"}
shingle = bpy.data.objects["Shingle"]
shingle.hide_render = True
render("horizon", 2640, 1485)

# Orthographic plate for the walkable surface. Props cast baked shadows but
# keep their silhouettes in 3D for the oblique command camera.
scene.render.use_compositing = False
cam.data.type = "ORTHO"
cam.data.ortho_scale = 28.0
cam.location = (0, 0, 16)
cam.rotation_euler = (0, 0, 0)
shingle.hide_render = False
props = [shingle]
for col in bpy.data.collections:
    if col.name[:2] in {"40", "45"}:
        col.hide_render = False
        for o in col.objects:
            if not o.name.startswith(("Promenade", "Inlaid", "Hairline")):
                props.append(o)
for o in props:
    if not o.name.startswith("Broken fascia"):
        o.visible_camera = False
# Match the rig's existing shadow direction.
for o in scene.objects:
    if o.type == "LIGHT" and o.data.type == "SUN":
        from mathutils import Vector
        o.rotation_euler = Vector((6, 6.5, -7)).to_track_quat("-Z", "Y").to_euler()
        o.data.energy = 5.4
render("travertine", 3072, 1536)

# Only near geometry. Keep the environment free of actor and costume artwork.
bpy.ops.object.select_all(action="DESELECT")
for o in props:
    o.visible_camera = True
    o.select_set(True)
    for modifier in o.modifiers:
        if modifier.type == "BEVEL":
            modifier.segments = 1
    for slot in o.material_slots:
        m = slot.material
        m.use_nodes = False
        m.roughness = .87
        m.metallic = 0
        m.use_backface_culling = False
bpy.ops.export_scene.gltf(filepath=str(destination / "promenade.glb"), use_selection=True,
                          export_format="GLB", export_apply=True, export_animations=False,
                          export_cameras=False, export_lights=False, export_yup=True)
print("EXPORTED", len(props), "prop meshes")
