"""Rebake the original 28 x 14 paving plate without props or their shadows.

Blender 5.3.0, from the project root:
blender -b -t 5 --factory-startup --python-exit-code 1 -P art/forgotten_land/bake_flagstones.py -- --out OUTPUT_DIRECTORY
"""
import argparse
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent


def setup():
    # World generation must run first: it advances the original random stream
    # before walk.py chooses the width, colour and chipped corners of each slab.
    sys.dont_write_bytecode = True
    studio = HERE / "studio.py"
    walk = HERE / "walk.py"
    before_walk, marker, _ = studio.read_text(encoding="utf-8-sig").partition("include('walk')")
    pavement, stop, _ = walk.read_text(encoding="utf-8-sig").partition("# Salt grass in the wind")
    if not marker or not stop:
        raise RuntimeError("Check stage construction boundaries before baking")
    env = {"__file__": str(studio), "__name__": "__main__"}
    exec(compile(before_walk, str(studio), "exec"), env)
    exec(compile(pavement, str(walk), "exec"), env)
    scene = env["S"]

    # Hiding only from camera rays leaves black contact shadows when the
    # 3D reader moves a prop. Exclude all off-surface geometry from this bake.
    keep = ("Promenade", "Broken fascia", "Inlaid waymarks", "Hairline cracks")
    for obj in scene.objects:
        if obj.type == "MESH":
            obj.hide_render = not obj.name.startswith(keep)
        elif obj.type == "LIGHT" and obj.data.type == "SUN":
            obj.rotation_euler = Vector((6, 6.5, -7)).to_track_quat("-Z", "Y").to_euler()
            obj.data.energy = 5.4
    visible = [o.name for o in scene.objects if o.type == "MESH" and not o.hide_render]
    if [sum(n.startswith(k) for n in visible) for k in keep] != [6, 2, 1, 1]:
        raise RuntimeError(f"Unexpected floor components: {visible}")

    # Same camera, world, lights and density as export_court.py's travertine.
    cam = scene.camera
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 28.0
    cam.location = (0, 0, 16)
    cam.rotation_euler = (0, 0, 0)
    scene.cycles.device = "CPU"
    scene.cycles.samples = 12
    scene.cycles.use_auto_tile = True
    scene.cycles.tile_size = 512
    scene.render.resolution_x = 3072
    scene.render.resolution_y = 1536
    scene.render.resolution_percentage = 100
    scene.render.image_settings.color_mode = "RGB"
    print("Floor only:", visible, flush=True)
    return scene


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
    destination = args.out.resolve() / "Flagstones.png"
    if not bpy.app.background:
        raise RuntimeError("Use a new background Blender process")
    if destination.exists() or destination.is_symlink():
        raise FileExistsError(destination)
    scene = setup()
    destination.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory() as work:
        plate = Path(work) / destination.name
        scene.render.filepath = str(plate)
        if "FINISHED" not in bpy.ops.render.render(write_still=True):
            raise RuntimeError("Paving bake failed")
        with plate.open("rb") as src, destination.open("xb") as dst:
            shutil.copyfileobj(src, dst)
    print("BAKED", destination)


if __name__ == "__main__":
    main()
