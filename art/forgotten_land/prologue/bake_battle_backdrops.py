"""Render one battle view from its original map with Blender 5.3.0, without saving the map.

blender -b -t 5 --factory-startup --python-exit-code 1 -P art/forgotten_land/prologue/bake_battle_backdrops.py -- mist_pass --out OUTPUT_DIRECTORY
Use passage or courtyard for the other two views. Run each in a fresh Blender process.
"""
import argparse
import ast
from pathlib import Path
import shutil
import sys
from tempfile import TemporaryDirectory


# Source module -> Godot texture stem, left pixel on the 6720 x 1080 map, samples.
VIEWS = {
    "mist_pass": ("MistPass", 3624, 12),
    "passage": ("HotGates", 4770, 12),
    "courtyard": ("Courtyard", 1860, 11),
}
HERE = Path(__file__).resolve().parent


def scene_builder(source, title):
    """Compile through scene setup, excluding the source's .blend and PNG export block."""
    tree = ast.parse(source.read_text(encoding="utf-8-sig"), filename=str(source))
    for index, statement in enumerate(tree.body):
        if isinstance(statement, ast.Assign) and ast.unparse(statement.targets[0]) == "S.render.filepath":
            if ast.literal_eval(statement.value) != f"//{title}.png":
                raise ValueError(f"Unexpected map export in {source}")
            tree.body = tree.body[:index]
            break
    else:
        raise ValueError(f"Missing map export in {source}")
    for node in ast.walk(tree):
        if isinstance(node, ast.Call) and ast.unparse(node.func).startswith(("bpy.ops.wm.save", "bpy.ops.render.")):
            raise ValueError(f"Found an early write in {source} at line {node.lineno}")
    return compile(tree, str(source), "exec")


def bake(stage, out):
    title, left, samples = VIEWS[stage]
    destination = out / f"{title}.png"
    if destination.exists() or destination.is_symlink():
        raise FileExistsError(destination)

    import bpy
    if not bpy.app.background:
        raise RuntimeError("Run this scene builder in a new background Blender process")
    sys.dont_write_bytecode = True
    source = HERE / f"{stage}.py"
    scope = {"__file__": str(source), "__name__": "__main__"}
    exec(scene_builder(source, title), scope)
    scene = scope["S"]
    render = scene.render
    if (render.resolution_x, render.resolution_y, render.resolution_percentage) != (6720, 1080, 100):
        raise ValueError(f"Unexpected map dimensions in {source}")
    if scene.cycles.samples != samples:
        raise ValueError(f"Expected {samples} samples in {source}")

    # Keep the full projection for window-space sky, clouds, water and light shafts.
    # The subpixel bias avoids losing a column to Blender's float-to-int conversion.
    render.use_border = render.use_crop_to_border = True
    render.border_min_x = (left + .005) / 6720
    render.border_max_x = (left + 1920 + .005) / 6720
    render.border_min_y, render.border_max_y = 0.0, 1.0
    render.threads_mode = "FIXED"
    render.threads = 5
    scene.cycles.device = "CPU"
    scene.cycles.use_auto_tile = True
    scene.cycles.tile_size = 512

    out.mkdir(parents=True, exist_ok=True)
    # Publish only a completed render. Exclusive creation also guards concurrent runs.
    with TemporaryDirectory(dir=out) as temp:
        png = Path(temp) / destination.name
        render.filepath = str(png)
        if "FINISHED" not in bpy.ops.render.render(write_still=True):
            raise RuntimeError(f"Render failed for {stage}")
        with png.open("rb") as src, destination.open("xb") as dst:
            shutil.copyfileobj(src, dst)
    print(f"{stage} [{left}, {left+1920}) x [0, 1080), {samples} spp -> {destination}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", choices=VIEWS)
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    bake(args.stage, args.out.resolve())
